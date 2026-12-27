--!strict
-- Le parc lumière posé dans le jeu : range chaque faisceau, laser et LED, et les fait bouger à chaque image.

local Plan = require("teuf_plan")
local Show = require("teuf_show")

local Rig = {}
Rig.__index = Rig

export type Call = (name: string, sig: string, ...any) -> ...any
type Item = { h: string, shown: boolean }
type Fixture = { head: Show.Head, heading: number, tints: { Item? }, shape: string?, aim: Show.Aim }

local WASH_RANGE, WASH_POWER = 24, 350 -- lumière jetée sur les gens et les murs
local FILL_RANGE, FILL_POWER = 5, 27 -- les PAR au sol : juste le mur, tout le temps
local LAMP = { range = 4, power = 12, 255, 190, 130 } -- la petite lampe de la régie

local function new_aim(): Show.Aim
    return { on = false, pan = 0, tilt = 0, roll = 0, tint = 1 }
end

function Rig.new(call: Call, rgb: { [string]: { number } }, led_tints: { string })
    return setmetatable({
        call = call, rgb = rgb, led_tints = led_tints,
        heads = {} :: { Fixture }, lasers = {} :: { Fixture },
        ring = {} :: { Item? }, rays = {} :: { Item? }, strobe = nil :: Item?,
        maps = {} :: { { Item? } }, -- mapping : par motif, puis par couleur
        projection = {} :: { Item? }, -- la lumière du vidéoprojecteur, par couleur
        pars = {} :: { Item? }, fills = {} :: { Plan.Vec }, -- la face des PAR par couleur, et leur lumière sur le mur
        toujours = {} :: { Item }, lampe = nil :: Plan.Vec?, -- allumé tant qu'il y a du courant
        washes = {} :: { Plan.Vec },
        force = 1, -- le réglage du joueur : force de la lumière jetée sur les gens et le mur
    }, Rig)
end

-- Réserve une lyre ou un laser ; rend la fonction à appeler quand le faisceau d'une couleur est posé.
function Rig:fixture(kind: string, head: Show.Head, heading: number, shape: string?): (tint: number) -> (h: string) -> ()
    local f: Fixture = { head = head, heading = heading, tints = {}, shape = shape, aim = new_aim() }
    table.insert(if kind == "laser" then self.lasers else self.heads, f)
    return function(tint)
        return function(h)
            f.tints[tint] = self:item(h)
        end
    end
end

-- Tout ce qui brille arrive éteint et ne gêne personne.
function Rig:item(h: string): Item
    self.call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", h, false, false, false)
    self.call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, false)
    return { h = h, shown = false }
end

function Rig:show(item: Item?, on: boolean)
    if item and item.shown ~= on then
        item.shown = on
        self.call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", item.h, on)
    end
end

local function point(self: any, f: Fixture)
    for tint, item in f.tints do
        local on = f.aim.on and tint == f.aim.tint
        if on and item then
            self.call("ENTITY::SET_ENTITY_ROTATION", "h,v3,i32,b->", item.h, f.aim.tilt, f.aim.roll,
                f.heading + f.aim.pan, 2, true)
        end
        self:show(item, on)
    end
end

-- Tout éteindre : plus de courant.
function Rig:dark()
    for _, group in { self.heads, self.lasers } do
        for _, f in group do
            f.aim.on = false
            point(self, f)
        end
    end
    for _, group in { self.ring, self.rays, self.pars, self.projection, self.toujours, { self.strobe }, table.unpack(self.maps) } do
        for _, item in group do
            self:show(item, false)
        end
    end
end

function Rig:light(at: Plan.Vec, c: { number }, range: number, power: number)
    self.call("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", at.x, at.y, at.z, c[1], c[2], c[3], range, power)
end

-- Ce qui reste allumé du début à la fin : les PAR sur le mur, les écrans et la lampe de la régie.
function Rig:steady(m: Show.Moment)
    local tint = Show.par(m, #self.led_tints)
    for i, item in self.pars do
        self:show(item, i == tint)
    end
    for _, at in self.fills do
        self:light(at, self.rgb[self.led_tints[tint]], FILL_RANGE, FILL_POWER * self.force * (0.7 + 0.3 * m.kick))
    end
    for _, item in self.toujours do
        self:show(item, true)
    end
    if self.lampe then
        self:light(self.lampe, LAMP, LAMP.range, LAMP.power)
    end
end

-- `flashs` : false, rien ne clignote. `energy` : 0 à 1, l'intensité du moment de la soirée. Calage : les lyres à moitié. Plein feu : tout.
function Rig:tick(song: Show.Song, ms: number, flashs: boolean, energy: number?)
    local e = energy or 1
    local m = Show.moment(song, ms)
    m = if flashs then m else Show.sans_flash(m)
    self:steady(m)
    for i, f in self.heads do
        Show.head(m, f.head, math.max(1, #f.tints), f.aim)
        f.aim.on = f.aim.on and (e >= 0.4 or i % 2 == 1)
        point(self, f)
    end
    for _, f in self.lasers do
        Show.laser(m, f.shape or "nappe", f.head.n, f.head.side, math.max(1, #f.tints), f.aim)
        f.aim.on = f.aim.on and e >= 0.7
        point(self, f)
    end
    local motif, map_tint, map_on = Show.mapping(m, math.max(1, #self.maps), math.max(1, #(self.maps[1] or {})))
    for i, tints in self.maps do
        for j, item in tints do
            self:show(item, map_on and e >= 0.5 and i == motif and j == map_tint)
        end
    end
    for j, item in self.projection do -- le projecteur reste allumé entre deux images
        self:show(item, e >= 0.5 and j == map_tint)
    end
    local tint, ring, rays = Show.ring(m, #self.led_tints)
    for i = 1, #self.led_tints do
        self:show(self.ring[i], ring and i == tint)
        self:show(self.rays[i], rays and i == tint)
    end
    self:show(self.strobe, e >= 0.9 and Show.strobe(m))
    local c = self.rgb[self.led_tints[tint]]
    local power = WASH_POWER * self.force * (if m.calm then 0.25 else 0.15 + 0.85 * m.kick) * math.clamp(e, 0.3, 1)
    for _, at in self.washes do
        self:light(at, c, WASH_RANGE, power)
    end
end

return Rig
