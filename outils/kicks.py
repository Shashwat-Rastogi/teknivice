"""Cherche les kicks d'un morceau : le mod s'en sert pour caler les lumières et enchaîner les morceaux.

Pour chaque morceau : l'heure de chaque kick (en ms) et, à chaque kick, la force des basses et celle du haut du spectre (0 à 9).
Recoupe aussi le fichier : une courte intro, 250 secondes au plus. Appelé par outils/musique.py.
"""
import os
import wave

import numpy as np

PAS = 441                       # une mesure d'énergie toutes les 10 ms
FENETRE = 1024
BPM_MIN, BPM_MAX = 125.0, 215.0
AVANT = 16                      # temps gardés avant l'arrivée des basses
GARDE, FONDU = 250, 6           # secondes gardées : le DJ enchaîne bien avant la fin
ECART_ZERO = 35                 # le caractère d'un écart nul (évite le guillemet)
RIGUEUR = 400.0                 # à quel point les battements doivent rester réguliers


def energies(x, taux):
    n = (len(x) - FENETRE) // PAS
    fen = np.hanning(FENETRE).astype('float32')
    f = np.fft.rfftfreq(FENETRE, 1 / taux)
    bas, haut = (f >= 30) & (f < 130), (f >= 2500) & (f < 12000)
    b, h = np.zeros(n), np.zeros(n)
    for i in range(0, n, 4096):
        idx = np.arange(i, min(n, i + 4096))[:, None] * PAS + np.arange(FENETRE)
        s = np.abs(np.fft.rfft(x[idx] * fen, axis=1))
        b[i:i + len(idx)], h[i:i + len(idx)] = s[:, bas].sum(1), s[:, haut].sum(1)
    return b, h


def tempo(attaque):
    a = attaque - attaque.mean()
    c = np.fft.irfft(np.abs(np.fft.rfft(a, 2 * len(a))) ** 2)[:len(a)]
    meilleurs = []
    for bpm in np.arange(BPM_MIN, BPM_MAX, 0.05):
        p = 6000.0 / bpm        # pas de 10 ms par battement
        k = np.arange(1, 33) * p
        meilleurs.append((np.interp(k, np.arange(len(c)), c).sum(), bpm))
    return max(meilleurs)[1]


def battements(attaque, bpm):
    """Suivi des battements par programmation dynamique (méthode de D. Ellis)."""
    p = 6000.0 / bpm
    a = attaque / (attaque.std() + 1e-9)
    n = len(a)
    score, avant = a.copy(), np.full(n, -1)
    recul = np.arange(-int(round(1.6 * p)), -int(round(0.6 * p)) + 1)
    cout = -RIGUEUR * np.log(-recul / p) ** 2
    for i in range(-recul[0], n):
        v = score[i + recul] + cout
        j = int(v.argmax())
        score[i] = a[i] + v[j]
        avant[i] = i + recul[j]
    i = n - 1 - int(p) + int(score[n - 1 - int(p):].argmax())
    out = []
    while i >= 0:
        out.append(i)
        i = avant[i]
    return np.array(out[::-1])


def niveau(v):
    top = np.percentile(v, 95) or 1.0
    return ''.join(str(int(min(9, 9.99 * x / top))) for x in v)


def lire(chemin):
    with wave.open(chemin) as w:
        return w.getframerate(), np.frombuffer(w.readframes(w.getnframes()), '<i2').copy()


def recouper(chemin, taux, brut, t, niveaux):
    """Pose le point de départ du DJ, AVANT temps avant l'arrivée des basses, et garde GARDE secondes. Vrai si le fichier a changé."""
    fort = [int(c) for c in niveaux]
    entree = next((i for i in range(len(fort) - AVANT) if sum(fort[i:i + AVANT]) >= 5 * AVANT), 0)
    depart = max(0, entree - AVANT)
    debut = max(0, int(t[depart] * PAS) - taux // 50) if depart >= 8 else 0
    fin = min(len(brut), debut + GARDE * taux)
    if debut == 0 and fin == len(brut):
        return False
    bout = brut[debut:fin].astype('float32')
    if fin < len(brut):
        n = FONDU * taux
        bout[-n:] *= np.linspace(1, 0, n)
    tmp = chemin + '.tmp'
    with wave.open(tmp, 'wb') as w:
        w.setparams((1, 2, taux, len(bout), 'NONE', ''))
        w.writeframes(bout.astype('<i2').tobytes())
    os.replace(tmp, chemin)
    return True


def analyser(chemin):
    """Rend la ligne Luau du morceau et une ligne de compte rendu."""
    taux, brut = lire(chemin)
    x = brut.astype('float32') / 32768
    b, h = energies(x, taux)
    att = np.maximum(0, np.diff(np.log1p(20 * b), prepend=np.log1p(20 * b[0])))
    att = np.convolve(att, np.hanning(5) / 2, 'same')
    bpm = tempo(att)
    t = battements(att, bpm)
    ecarts = np.diff(t)
    fin = np.append(t[1:], min(len(b), t[-1] + int(6000 / bpm)))
    bas = np.array([b[i:max(i + 1, i + (j - i) // 2)].mean() for i, j in zip(t, fin)])
    hau = np.array([h[i:max(i + 1, j)].mean() for i, j in zip(t, fin)])
    if recouper(chemin, taux, brut, t, niveau(bas)):
        return analyser(chemin)
    # la fenêtre de 23 ms voit l'attaque un peu avant : on recale sur son milieu
    debut = int(t[0] * 10 + 1000 * FENETRE / 2 / taux)
    nom = os.path.basename(chemin)
    gaps = ''.join(chr(ECART_ZERO + int(e)) for e in ecarts).replace('\\', '\\\\')
    ligne = (f'\t["{nom}"] = {{ bpm = {bpm:.2f}, first = {debut}, duree = {round(len(x) / taux * 1000)},\n\t\tlow = "{niveau(bas)}",\n\t\thigh = "{niveau(hau)}",\n'
             f'\t\tgaps = "{gaps}" }},')
    contraste = att[t].mean() / att.mean()
    irreguliers = (np.abs(ecarts - np.median(ecarts)) > 2.5).mean() * 100
    return ligne, (f'{nom} {len(x) / taux:5.0f} s  {bpm:6.1f} bpm  {len(t)} kicks, {irreguliers:.0f} % irréguliers, netteté {contraste:.1f}')
