--!strict
-- Tenir la régie lumière. La musique va par phrases de 32 temps : juste avant la fin d'une phrase la lumière tombe,
-- et il faut tout envoyer pile quand la suivante commence. Aucune fonction du jeu ici.

local Regisseur = {}

local PHRASE = 32 -- temps
local CREUX = 4 -- temps de noir avant la phrase, pendant lesquels on compte
local AVANCE, RETARD = 1.5, 4 -- temps : trop tôt au-delà, trop tard au-delà
local TIENT = 16 -- temps de plein feu après un bon envoi
local FORT, CALME, BAS = 1, 0.55, 0.15 -- intensités
Regisseur.BUT = 3 -- bons envois pour réussir

export type Etat = { bons: number, envoi: number?, phrase: number? }

function Regisseur.nouveau(): Etat
    return { bons = 0, envoi = nil, phrase = nil }
end

-- `pos` : le temps musical, en temps depuis le début du morceau. Il repart en arrière quand le DJ change de morceau.
-- Rend le nouvel état et le verdict : « bien », « tot » (il fallait attendre) ou « deja » (cette phrase est faite).
function Regisseur.envoyer(etat: Etat, pos: number): (Etat, string)
    local dans = pos % PHRASE
    local phrase = pos // PHRASE
    if dans >= PHRASE - AVANCE then
        phrase += 1
    elseif dans > RETARD then
        return etat, "tot"
    end
    if etat.phrase == phrase and etat.envoi and pos >= etat.envoi then
        return etat, "deja"
    end
    return { bons = etat.bons + 1, envoi = pos, phrase = phrase }, "bien"
end

-- L'intensité des lumières, de 0 à 1.
function Regisseur.energie(etat: Etat, pos: number): number
    if etat.envoi and pos >= etat.envoi and pos - etat.envoi < TIENT then
        return FORT
    end
    return if pos % PHRASE >= PHRASE - CREUX then BAS else CALME
end

-- Le compte à rebours avant la phrase : 4, 3, 2, 1, ou nil le reste du temps.
function Regisseur.decompte(pos: number): number?
    local reste = PHRASE - pos % PHRASE
    return if reste <= CREUX then math.ceil(reste) else nil
end

-- Ce que dit le bouton : attendre, le compte à rebours, ou envoyer.
function Regisseur.consigne(etat: Etat, pos: number): string
    local _, verdict = Regisseur.envoyer(etat, pos)
    if verdict == "bien" then
        return "Envoie !"
    end
    local compte = Regisseur.decompte(pos)
    return if compte then tostring(compte) else "Attends la fin de la phrase"
end

return Regisseur
