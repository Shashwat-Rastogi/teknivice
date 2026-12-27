--!strict
-- Le déroulé d'une teuf : ses moments, du calage au petit matin, et ce qui peut mal tourner.
-- Aucune fonction du jeu ici. Le « hasard » vient d'une graine rangée dans l'état : même graine, même soirée.

local Deroule = {}

-- `debut` en heures de teuf (une minute réelle). `energie` : 0 à 1, l'intensité des lumières.
-- `genres` : ce que joue le DJ. `libre` : hors partie, vitesse du temps pendant ce moment (0,25 = quatre fois plus long).
-- `heure` : l'heure du jeu au début du moment, si elle change. `jour` : le jour a le droit de se lever.
export type Moment = {
    nom: string, debut: number, attire: number, energie: number, fumee: boolean, retenue: number,
    genres: { string }, heure: number?, jour: boolean?, libre: number?, message: string,
}
Deroule.MOMENTS = {
    { nom = "Calage", debut = 0, attire = 0.4, energie = 0.2, fumee = false, retenue = 0.3, genres = { "tribe" }, message = "On cale le son, doucement" },
    { nom = "Ouverture", debut = 0.5, attire = 0.8, energie = 0.5, fumee = false, retenue = 0.1, genres = { "tribe" }, message = "Premier DJ, les gens arrivent" },
    { nom = "Ça monte", debut = 2, attire = 1, energie = 0.8, fumee = true, retenue = 0, genres = { "tekno" }, message = "La piste se remplit, les lasers partent" },
    { nom = "Plein feu", debut = 4, attire = 1.2, energie = 1, fumee = true, retenue = 0, genres = { "acid" }, libre = 0.25, message = "Plein feu, tout est allumé" },
    { nom = "Petit matin", debut = 7, attire = 0.8, energie = 0.6, fumee = true, retenue = 0, genres = { "melo", "acid", "tekno" }, heure = 6, jour = true, message = "Le jour se lève, les plus motivés restent" },
} :: { Moment }

-- `delai` : secondes pour réagir. Si on ne fait rien : `fuite` (part du public), `morosite` (ambiance), `tension` (voisins et police), `frais` (dollars).
export type Souci = {
    genre: string, alerte: string, choix: string, regle: string, rate: string, delai: number,
    coupe: boolean?, attire: number?, meteo: string?, fuite: number, morosite: number, tension: number, frais: number,
}
Deroule.SOUCIS = {
    { genre = "groupe", alerte = "Le groupe a calé, plus de courant !", choix = "Relancer le groupe", regle = "Le groupe repart, le son aussi",
        rate = "Trop long sans son, la moitié des gens est partie", delai = 45, coupe = true, fuite = 0.5, morosite = 30, tension = 0, frais = 0 },
    { genre = "ampli", alerte = "Un ampli est en protection, il manque des basses", choix = "Changer l'ampli", regle = "Les basses sont revenues",
        rate = "L'ampli a grillé, il faudra le remplacer", delai = 75, attire = 0.7, fuite = 0.15, morosite = 15, tension = 0, frais = 600 },
    { genre = "pluie", alerte = "Il pleut, le matos prend l'eau", choix = "Bâcher le matos", regle = "Tout est bâché, ça continue sous la pluie",
        rate = "Le matos a pris l'eau", delai = 60, attire = 0.8, meteo = "rain", fuite = 0.2, morosite = 10, tension = 0, frais = 800 },
    { genre = "malaise", alerte = "Quelqu'un ne se sent pas bien près du mur", choix = "S'occuper de la personne", regle = "La personne va mieux, l'équipe reste avec elle",
        rate = "Personne n'a réagi, les secours sont venus", delai = 40, fuite = 0.1, morosite = 25, tension = 20, frais = 0 },
} :: { Souci }

export type Suivi = { graine: number, prochain: number, genre: string?, reste: number }

local PREMIER, ENTRE = { 1.5, 1.5 }, { 1.8, 1.7 } -- heures : attente au moins, plus une part au hasard

local function tirer(graine: number): (number, number) -- nouvelle graine, et un nombre entre 0 et 1
    local g = graine * 16807 % 2147483647
    return g, g / 2147483647
end

function Deroule.moment(heures: number): (Moment, number)
    local rang = 1
    for i, m in Deroule.MOMENTS do
        if heures >= m.debut then
            rang = i
        end
    end
    return Deroule.MOMENTS[rang], rang
end

function Deroule.souci(genre: string?): Souci?
    for _, s in Deroule.SOUCIS do
        if s.genre == genre then
            return s
        end
    end
    return nil
end

function Deroule.nouveau(graine: number): Suivi
    -- une graine nulle resterait bloquée à zéro
    local g, part = tirer(math.max(1, math.floor(graine) % 2147483647))
    return { graine = g, prochain = PREMIER[1] + PREMIER[2] * part, genre = nil, reste = 0 }
end

-- Avance de `dt` secondes. Rend « souci » quand il arrive, « rate » quand le délai est passé.
function Deroule.pas(suivi: Suivi, heures: number, dt: number): (Suivi, string?)
    if suivi.genre then
        local reste = suivi.reste - dt
        if reste > 0 then
            return { graine = suivi.graine, prochain = suivi.prochain, genre = suivi.genre, reste = reste }, nil
        end
        return Deroule.regler(suivi, heures), "rate"
    elseif heures < suivi.prochain then
        return suivi, nil
    end
    local graine, part = tirer(suivi.graine)
    local souci = Deroule.SOUCIS[math.min(#Deroule.SOUCIS, math.floor(part * #Deroule.SOUCIS) + 1)]
    return { graine = graine, prochain = suivi.prochain, genre = souci.genre, reste = souci.delai }, "souci"
end

-- Le souci est fini ; tire le moment du suivant.
function Deroule.regler(suivi: Suivi, heures: number): Suivi
    local graine, part = tirer(suivi.graine)
    return { graine = graine, prochain = heures + ENTRE[1] + ENTRE[2] * part, genre = nil, reste = 0 }
end

return Deroule
