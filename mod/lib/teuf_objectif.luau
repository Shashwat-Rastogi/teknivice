--!strict
-- L'objectif en cours : la phrase du jeu, un point sur la carte, et une lumière dorée posée sur l'endroit,
-- pour trouver sans lire.

local Plan = require("teuf_plan")
local T = require("teuf_textes").t
local Touches = require("teuf_touches")
local WorldNav = require("world_nav")

local Objectif = {}
Objectif.__index = Objectif

type Call = (name: string, sig: string, ...any) -> ...any

local MONTRER, CACHER = "VISE::_SHOW_OBJECTIVE", "VISE::_CLEAR_OBJECTIVE"
local ITINERAIRE = 0 -- l'emplacement du tracé GPS
local OR = { 255, 180, 60 }
local LUEUR = { hauteur = 1.8, portee = 5, force = 60, periode = 3 } -- mètres, mètres, puissance, secondes

function Objectif.new(call: Call): any
    return setmetatable({ call = call, id = 0, carte = WorldNav.BlipTracker.new(), but = nil :: Plan.Vec?, loin = false,
        phrase = nil :: string?, texte = nil :: string? }, Objectif)
end

-- `at` : l'endroit, s'il y en a un. `gps` : c'est loin, le jeu trace la route et on n'éclaire rien.
function Objectif:montrer(texte: string, at: Plan.Vec?, gps: boolean?)
    self:effacer()
    self.phrase, self.but, self.loin = texte, at, gps == true
    self:ecrire()
    if at then
        self.carte:add_coord_blip(at.x, at.y, at.z, { color = WorldNav.COLORS.YELLOW,
            gps_slot = if gps then ITINERAIRE else nil, gps_color = WorldNav.COLORS.OBJECTIVE })
    end
end

function Objectif:ecrire()
    self:retirer_phrase()
    self.texte = Touches.remplir(T(self.phrase))
    if vise.native.resolve(MONTRER) ~= nil then
        local b = buffer.create(#self.texte + 1)
        buffer.writestring(b, 0, self.texte)
        self.id = self.call(MONTRER, "buf,i32->u32", b, 0) or 0
    end
end

function Objectif:retirer_phrase()
    if self.id ~= 0 then
        self.call(CACHER, "u32->b", self.id)
        self.id = 0
    end
end

function Objectif:effacer()
    self:retirer_phrase()
    self.carte:cleanup()
    self.phrase, self.texte, self.but = nil, nil, nil
end

-- À chaque image. `fixe` : sans flash, la lumière ne respire pas.
function Objectif:tick(now: number, fixe: boolean)
    self.carte:tick()
    if self.phrase and Touches.remplir(T(self.phrase)) ~= self.texte then
        self:ecrire() -- le joueur est passé du clavier à la manette, ou a changé de langue
    end
    local at = self.but
    if at and not self.loin then
        local souffle = if fixe then 0.7 else 0.65 + 0.35 * math.sin(2 * math.pi * now / LUEUR.periode)
        self.call("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", at.x, at.y, at.z + LUEUR.hauteur,
            OR[1], OR[2], OR[3], LUEUR.portee, LUEUR.force * souffle)
    end
end

-- La phrase à écrire nous-mêmes quand le jeu ne sait pas l'afficher, sinon nil.
function Objectif:a_ecrire(): string?
    return if self.id == 0 then self.texte else nil
end

return Objectif
