--!strict
-- Les règles du mode partie : argent, notoriété, public, ambiance, plaintes, police, bilan.
-- Aucune fonction du jeu ici, aucun hasard, et l'état est un simple tableau enregistrable : la même suite
-- d'actions donne toujours le même résultat. C'est ce qui permettra de partager une partie entre joueurs :
-- une seule machine fait tourner `pas`, les autres lui envoient des actions et reçoivent l'état.
-- Chaque fonction rend un nouvel état, sans toucher à celui qu'on lui donne.

local Deroule = require("teuf_deroule")
local T = require("teuf_textes").t

local Partie = {}

Partie.HEURE = 60 -- secondes réelles pour une heure de teuf

export type Spot = { x: number, y: number }
export type Carriere = {
    version: number, galettes: number, noto: number, chaleur: number, mur: number,
    teufs: number, record: number, spots: { Spot },
}
export type Soiree = {
    temps: number, mur: number, route: number?, grille: boolean, force: number,
    public: number, sommet: number, ambiance: number, dons: number, alerte: boolean, ultimatum: number?,
    suivi: Deroule.Suivi, frais: number,
}
export type Etat = { carriere: Carriere, soiree: Soiree? }
export type Bilan = {
    fin: string, heures: number, sommet: number, ambiance: number,
    dons: number, essence: number, frais: number, amende: number, gain: number, noto: number,
}
-- `par` : le joueur qui agit. En solo c'est toujours « moi ».
export type Action = { par: string, genre: "force" | "acheter" | "regler", valeur: number? }
-- `quoi` : le genre du souci, ou le nom du moment.
export type Evenement = { genre: "alerte" | "ultimatum" | "calme" | "saisie" | "moment" | "souci" | "rate", quoi: string? }

-- `caissons` : un petit mur fait avec les enceintes du jeu. `tekni` : le teknival, plus ou moins complet (voir teuf_site).
-- Le mur de Ksam Ostranyt n'est pas à vendre : c'est celui de Ksam, on le croise dans l'histoire.
export type Mur = { nom: string, prix: number, noto: number, attire: number, essence: number, caissons: number?, tekni: number? }
Partie.MURS = {
    { nom = "Deux vieux caissons", prix = 0, noto = 0, attire = 0.5, essence = 1, caissons = 2 },
    { nom = "Huit caissons", prix = 120, noto = 3, attire = 0.7, essence = 2, caissons = 8 },
    { nom = "Vingt-quatre caissons", prix = 250, noto = 5, attire = 1, essence = 3, caissons = 24 },
    { nom = "Mur MHB et MT", prix = 400, noto = 8, attire = 2, essence = 12, tekni = 2 },
    { nom = "Void et Funktion-One", prix = 1500, noto = 25, attire = 3, essence = 30, tekni = 3 },
    { nom = "Teknival complet", prix = 4000, noto = 50, attire = 4.5, essence = 60, tekni = 4 },
} :: { Mur }

export type Force = { nom: string, attire: number, bruit: number, ambiance: number }
Partie.FORCES = {
    { nom = "Son bas", attire = 0.6, bruit = 0.25, ambiance = 45 },
    { nom = "Son normal", attire = 1, bruit = 1, ambiance = 65 },
    { nom = "Son à fond", attire = 1.3, bruit = 2, ambiance = 80 },
} :: { Force }

-- Plus la route est proche, plus les gens viennent, et plus les voisins se plaignent.
local ACCES = {
    { route = 40, acces = 1, voisins = 1 }, { route = 80, acces = 1, voisins = 0.7 },
    { route = 160, acces = 0.9, voisins = 0.4 }, { route = 300, acces = 0.75, voisins = 0.2 },
}
local PERDU = { acces = 0.5, voisins = 0.08 } -- aucune route à 300 m

local VERSION = 2
local DECALAGE = { [1] = 2 } -- la version 1 n'avait pas les deux petits murs du début
local DEPART = 100 -- galettes
local PUBLIC_BASE = 40
local ARRIVEE = 150 -- secondes pour que le gros du public arrive
local AMBIANCE_DEBUT, AMBIANCE_VITESSE = 30, 15 -- points, points par heure
local DUREE_BONUS, DUREE_MAX = 3, 15 -- ambiance gagnée par heure de son, et son plafond
local ALERTE, CALME, ULTIMATUM = 50, 40, 75 -- chaleur
local APRES_ULTIMATUM = 60 -- chaleur quand on a baissé le son à temps
Partie.DELAI = 45 -- secondes pour baisser le son
local STRESS = 15 -- ambiance perdue quand la police tourne autour
local REFROIDIT, REPOS = 2, 10 -- chaleur perdue par heure, pendant une teuf et entre deux
local DON = 1.2 -- galettes par personne et par heure, à 100 % d'ambiance
local TROP_COURT = 2 -- heures : en dessous, pas de notoriété
local GRILLE_RAYON, SPOTS_RETENUS = 500, 3
local GRILLE = { attire = 0.6, voisins = 1.5 }
local SAISIE = 0.35 -- part des dons perdue, et du portefeuille en amende
local LIMITE = 1e9

local function avec(t: any, change: any): any
    local out = table.clone(t)
    for k, v in change do
        out[k] = v
    end
    return out
end

local function nombre(v: any, defaut: number, min: number, max: number): number
    return if type(v) == "number" and v == v then math.clamp(v, min, max) else defaut
end

function Partie.nouvelle(): Etat
    return { carriere = { version = VERSION, galettes = DEPART, noto = 0, chaleur = 0, mur = 1, teufs = 0, record = 0, spots = {} } }
end

-- Relit une sauvegarde sans lui faire confiance. nil : pas de partie, ou une version inconnue.
function Partie.lire(brut: any): Etat?
    if type(brut) ~= "table" or (brut.version ~= VERSION and not DECALAGE[brut.version]) then
        return nil
    end
    local decalage = DECALAGE[brut.version] or 0
    local spots: { Spot } = {}
    for _, s in if type(brut.spots) == "table" then brut.spots else {} do
        if type(s) == "table" and type(s.x) == "number" and type(s.y) == "number" and #spots < SPOTS_RETENUS then
            table.insert(spots, { x = s.x, y = s.y })
        end
    end
    return { carriere = {
        version = VERSION, spots = spots,
        galettes = nombre(brut.galettes, DEPART, 0, LIMITE), noto = nombre(brut.noto, 0, 0, LIMITE),
        chaleur = nombre(brut.chaleur, 0, 0, 100), mur = math.min(#Partie.MURS, math.floor(nombre(brut.mur, 1, 1, #Partie.MURS)) + decalage),
        teufs = math.floor(nombre(brut.teufs, 0, 0, LIMITE)), record = math.floor(nombre(brut.record, 0, 0, LIMITE)),
    } }
end

local function acces(route: number?): (number, number)
    if route then
        for _, a in ACCES do
            if route <= a.route then
                return a.acces, a.voisins
            end
        end
    end
    return PERDU.acces, PERDU.voisins
end

local function deja_grille(c: Carriere, x: number, y: number): boolean
    for _, s in c.spots do
        if (s.x - x) ^ 2 + (s.y - y) ^ 2 < GRILLE_RAYON ^ 2 then
            return true
        end
    end
    return false
end

-- Ce qu'on devine d'un terrain avant d'y poser : une phrase pour le monde et les voisins, une autre s'il a déjà servi.
function Partie.reperer(c: Carriere, x: number, y: number, route: number?): (string, string?)
    local _, voisins = acces(route)
    local avis = if voisins >= 0.7 then T("La route est tout près : du monde facile, des voisins aussi")
        elseif voisins >= 0.2 then T("Bon coin : on y vient sans mal, et ça dérange peu")
        else T("Loin de tout : tranquille, mais peu de gens trouveront")
    return avis, if deja_grille(c, x, y) then T("T'as déjà posé par ici, les voisins s'en souviennent") else nil
end

-- `route` : distance de la route la plus proche en mètres, ou nil s'il n'y en a pas.
-- `graine` : décide des soucis de la soirée ; sans elle, il n'y en a pas.
function Partie.poser(etat: Etat, x: number, y: number, route: number?, graine: number?): Etat
    local c = etat.carriere
    local spots: { Spot } = { { x = x, y = y } }
    for i = 1, math.min(#c.spots, SPOTS_RETENUS - 1) do
        table.insert(spots, c.spots[i])
    end
    return {
        carriere = avec(c, { spots = spots }),
        soiree = {
            temps = 0, mur = c.mur, route = route, grille = deja_grille(c, x, y), force = 2,
            public = 0, sommet = 0, ambiance = AMBIANCE_DEBUT, dons = 0, alerte = false, ultimatum = nil, frais = 0,
            suivi = if graine then Deroule.nouveau(graine) else { graine = 1, prochain = math.huge, genre = nil, reste = 0 },
        },
    }
end

-- Le public que la soirée peut attirer en ce moment.
function Partie.potentiel(c: Carriere, s: Soiree): number
    local venir = acces(s.route)
    local souci = Deroule.souci(s.suivi.genre)
    local moment = Deroule.moment(s.temps / Partie.HEURE)
    if souci and souci.coupe then
        return 0
    end
    return moment.attire * (if souci then souci.attire or 1 else 1) * PUBLIC_BASE * Partie.MURS[s.mur].attire * Partie.FORCES[s.force].attire * venir
        * (1 + c.noto / 25) * (0.5 + s.ambiance / 100) * (if s.grille then GRILLE.attire else 1)
end

-- Ce que les voisins ajoutent à la chaleur, par heure.
function Partie.plaintes(s: Soiree): number
    local _, voisins = acces(s.route)
    local souci = Deroule.souci(s.suivi.genre)
    if souci and souci.coupe then
        return 0 -- plus de courant, plus de bruit
    end
    return voisins * Partie.FORCES[s.force].bruit * (4 + 1.2 * math.sqrt(s.public)) * (if s.grille then GRILLE.voisins else 1)
end

local function vers(valeur: number, but: number, pas_max: number): number
    return valeur + math.clamp(but - valeur, -pas_max, pas_max)
end

-- La police : alerte, puis un délai pour baisser le son, puis la saisie.
local function police(s: Soiree, chaleur: number, dt: number): (Soiree, number, { Evenement })
    if s.ultimatum then
        if s.force == 1 then
            local tranquille = table.clone(s)
            tranquille.ultimatum = nil
            return tranquille, APRES_ULTIMATUM, { { genre = "calme" } }
        end
        local reste = s.ultimatum - dt
        return avec(s, { ultimatum = math.max(0, reste) }), chaleur, if reste <= 0 then { { genre = "saisie" } } else {}
    elseif chaleur >= ULTIMATUM and s.force > 1 then
        return avec(s, { ultimatum = Partie.DELAI, alerte = true }), chaleur, { { genre = "ultimatum" } }
    elseif chaleur >= ALERTE and not s.alerte then
        return avec(s, { alerte = true }), chaleur, { { genre = "alerte" } }
    elseif chaleur < CALME and s.alerte then
        return avec(s, { alerte = false }), chaleur, { { genre = "calme" } }
    end
    return s, chaleur, {}
end

-- Les moments qui changent et les soucis. Rend la soirée, ce que la police remarque, et ce qui s'est passé.
local function vie(s: Soiree, avant: number, dt: number): (Soiree, number, { Evenement })
    local evenements: { Evenement } = {}
    local moment, rang = Deroule.moment(s.temps / Partie.HEURE)
    local _, rang_avant = Deroule.moment(avant / Partie.HEURE)
    if rang ~= rang_avant or avant == 0 then
        table.insert(evenements, { genre = "moment", quoi = moment.nom })
    end
    local suivi, fait = Deroule.pas(s.suivi, s.temps / Partie.HEURE, dt)
    local suite: Soiree = avec(s, { suivi = suivi })
    if fait == "souci" then
        table.insert(evenements, { genre = "souci", quoi = suivi.genre })
    elseif fait == "rate" then
        local rate = Deroule.souci(s.suivi.genre) :: Deroule.Souci
        table.insert(evenements, { genre = "rate", quoi = rate.genre })
        return avec(suite, {
            public = s.public * (1 - rate.fuite), ambiance = math.max(0, s.ambiance - rate.morosite), frais = s.frais + rate.frais,
        }), rate.chaleur, evenements
    end
    return suite, 0, evenements
end

-- Avance de `dt` secondes. Après « saisie », c'est à l'appelant de finir la soirée.
function Partie.pas(etat: Etat, dt: number): (Etat, { Evenement })
    local c, s = etat.carriere, etat.soiree
    local heures = dt / Partie.HEURE
    if not s then
        return { carriere = avec(c, { chaleur = math.max(0, c.chaleur - REPOS * heures) }) }, {}
    end
    local temps = s.temps + dt
    local but = Partie.FORCES[s.force].ambiance + math.min(DUREE_MAX, temps / Partie.HEURE * DUREE_BONUS)
        - (if s.alerte then STRESS else 0)
    local public = s.public + (Partie.potentiel(c, s) - s.public) * math.min(1, dt / ARRIVEE)
    local avance: Soiree = avec(s, {
        temps = temps, public = public, sommet = math.max(s.sommet, public),
        ambiance = vers(s.ambiance, math.clamp(but, 0, 100), AMBIANCE_VITESSE * heures),
        dons = s.dons + public * DON * s.ambiance / 100 * heures,
    })
    local vecue, remarque, evenements = vie(avance, s.temps, dt)
    local chaleur = math.clamp(c.chaleur + (Partie.plaintes(s) - REFROIDIT) * heures + remarque, 0, 100)
    local apres, chaude, controles = police(vecue, chaleur, dt)
    table.move(controles, 1, #controles, #evenements + 1, evenements)
    return { carriere = avec(c, { chaleur = chaude }), soiree = apres }, evenements
end

function Partie.prochain_mur(c: Carriere): (Mur?, string?)
    local mur = Partie.MURS[c.mur + 1]
    if not mur then
        return nil, T("T'as déjà tout le matos")
    elseif c.noto < mur.noto then
        return mur, string.format(T("%s : il faut %d de notoriété"), T(mur.nom), mur.noto)
    elseif c.galettes < mur.prix then
        return mur, string.format(T("%s : il faut %d galettes"), T(mur.nom), mur.prix)
    end
    return mur, nil
end

-- Rend le nouvel état, ou l'ancien et la raison du refus.
function Partie.agir(etat: Etat, action: Action): (Etat, string?)
    local c, s = etat.carriere, etat.soiree
    if action.genre == "force" then
        local force = action.valeur
        if not s then
            return etat, T("Le son n'est pas posé")
        elseif type(force) ~= "number" or not Partie.FORCES[force] then
            return etat, T("Réglage inconnu")
        end
        return { carriere = c, soiree = avec(s, { force = force }) }, nil
    elseif action.genre == "regler" then
        if not s or not s.suivi.genre then
            return etat, T("Rien à régler")
        end
        return { carriere = c, soiree = avec(s, { suivi = Deroule.regler(s.suivi, s.temps / Partie.HEURE) }) }, nil
    elseif action.genre == "acheter" then
        if s then
            return etat, T("Remballe d'abord")
        end
        local mur, refus = Partie.prochain_mur(c)
        if refus or not mur then
            return etat, refus
        end
        return { carriere = avec(c, { mur = c.mur + 1, galettes = c.galettes - mur.prix }) }, nil
    end
    return etat, T("Action inconnue")
end

-- `fin` : « remballe », « saisie » ou « abandon » (parti trop loin, les dons restent sur place).
function Partie.finir(etat: Etat, fin: string): (Etat, Bilan?)
    local c, s = etat.carriere, etat.soiree
    if not s then
        return etat, nil
    end
    local heures = s.temps / Partie.HEURE
    local garde = if fin == "saisie" then 1 - SAISIE elseif fin == "abandon" then 0 else 1
    local dons = math.floor(s.dons * garde)
    local essence = math.ceil(Partie.MURS[s.mur].essence * heures)
    local amende = if fin == "saisie" then math.floor(c.galettes * SAISIE) else 0
    local noto = 0
    if heures >= TROP_COURT then
        noto = 8 * math.sqrt(s.sommet / PUBLIC_BASE) * s.ambiance / 100 * math.min(1, heures / 5) * (if fin == "remballe" then 1 else 0.5)
        noto = math.floor(noto * 10 + 0.5) / 10
    end
    local sommet = math.floor(s.sommet)
    local suite = avec(c, {
        galettes = math.max(0, c.galettes + dons - essence - s.frais - amende), noto = c.noto + noto,
        teufs = c.teufs + 1, record = math.max(c.record, sommet),
    })
    return { carriere = suite }, {
        fin = fin, heures = heures, sommet = sommet, ambiance = math.floor(s.ambiance),
        dons = dons, essence = essence, frais = s.frais, amende = amende, gain = suite.galettes - c.galettes, noto = noto,
    }
end

return Partie
