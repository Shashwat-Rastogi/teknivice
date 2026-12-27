--!strict
-- Les morceaux du joueur, préparés par « python teuf.py musique » dans teuf_morceaux.luau, qui n'est jamais publié.
-- Sans ce fichier, la liste est vide et le mur passe la radio du jeu (teuf_radio).

local Show = require("teuf_show")
local Son = require("teuf_son")

export type Sons = { tracks: { Son.Track }, beats: { [string]: Show.Beats } }

local trouve, morceaux = pcall(function()
    return (require :: any)("teuf_morceaux")
end)
if trouve and type(morceaux) == "table" and type(morceaux.tracks) == "table" and type(morceaux.beats) == "table" then
    return morceaux :: Sons
end
return { tracks = {}, beats = {} } :: Sons
