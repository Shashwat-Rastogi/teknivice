--!strict
-- Les langues. Les textes sont écrits en français dans le code ; chaque autre langue a son fichier, teuf_langue_xx.luau,
-- où la phrase française mène à sa traduction. Une phrase absente reste en français.
-- Pour ajouter une langue : copier teuf_langue_en.luau, traduire, et l'ajouter à LANGUES.

local Textes = {}

local LANGUES: { [string]: { [string]: string } } = { fr = {}, en = require("teuf_langue_en") }

local langue = LANGUES.fr

function Textes.choisir(code: string)
    langue = LANGUES[code] or LANGUES.fr
end

function Textes.t(francais: string): string
    return langue[francais] or francais
end

return Textes
