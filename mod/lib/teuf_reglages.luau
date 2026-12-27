--!strict
-- Les réglages du menu, gardés d'une partie à l'autre : flashs, lumières, volume, monde, vibrations, langue.

local Textes = require("teuf_textes")
local Touches = require("teuf_touches")
local T = Textes.t

local Reglages = {}
Reglages.__index = Reglages

type Choix = { nom: string, valeur: any }
local CHOIX: { [string]: { defaut: number, choix: { Choix } } } = {
    -- sans flash : ni stroboscopes, ni lumières qui battent ou qui sautent
    flashs = { defaut = 1, choix = { { nom = "Flashs : oui", valeur = true }, { nom = "Flashs : non, tout en douceur", valeur = false } } },
    lumieres = { defaut = 2, choix = { -- force de la lumière jetée sur les gens et le mur
        { nom = "Lumières : douces", valeur = 0.5 }, { nom = "Lumières : normales", valeur = 1 }, { nom = "Lumières : fortes", valeur = 1.6 } } },
    volume = { defaut = 3, choix = { -- de combien éloigner le son : part de la portée du mur
        { nom = "Volume : bas", valeur = 0.35 }, { nom = "Volume : moyen", valeur = 0.12 }, { nom = "Volume : fort", valeur = 0 } } },
    monde = { defaut = 2, choix = { -- à la teuf suivante
        { nom = "Monde : peu, pour un petit PC", valeur = 0.5 }, { nom = "Monde : normal", valeur = 1 }, { nom = "Monde : beaucoup", valeur = 1.5 } } },
    vibrations = { defaut = 1, choix = { { nom = "Vibrations : oui", valeur = true }, { nom = "Vibrations : non", valeur = false } } },
    langue = { defaut = 1, choix = {
        { nom = "Langue : français", valeur = "fr" }, { nom = "Language: English", valeur = "en" },
        { nom = "Lingua: italiano", valeur = "it" },
        { nom = "Idioma: español", valeur = "es" },
        { nom = "Sprache: Deutsch", valeur = "de" },
        { nom = "Taal: Nederlands", valeur = "nl" },
        { nom = "Língua: português", valeur = "pt" },
        { nom = "Język: polski", valeur = "pl" },
        { nom = "Jazyk: čeština", valeur = "cs" },
    } },
}
local ORDRE = { "flashs", "lumieres", "volume", "monde", "vibrations", "langue" }

function Reglages.new(): any
    local lu = vise.storage.get("reglages")
    local rangs = {}
    for cle, r in CHOIX do
        local n = if type(lu) == "table" then lu[cle] else nil
        rangs[cle] = if type(n) == "number" and r.choix[n] then n else r.defaut
    end
    local self = setmetatable({ rangs = rangs }, Reglages)
    self:appliquer()
    return self
end

function Reglages:appliquer()
    Textes.choisir(self:valeur("langue"))
    Touches.vibrations = self:valeur("vibrations")
end

function Reglages:valeur(cle: string): any
    return CHOIX[cle].choix[self.rangs[cle]].valeur
end

-- Passe au choix suivant, et le retient.
function Reglages:changer(cle: string)
    self.rangs = table.clone(self.rangs)
    self.rangs[cle] = self.rangs[cle] % #CHOIX[cle].choix + 1
    vise.storage.set("reglages", self.rangs)
    self:appliquer()
end

-- Les lignes du menu : le texte, et l'action à rendre quand on la choisit.
function Reglages:lignes(): { { string } }
    local out = {}
    for _, cle in ORDRE do
        table.insert(out, { T(CHOIX[cle].choix[self.rangs[cle]].nom), "regle_" .. cle })
    end
    return out
end

return Reglages
