--!strict
-- Les machines à fumée : une fumée du jeu à chaque machine, par bouffées, quand le moment de la soirée le demande.

local Plan = require("teuf_plan")

local Fumee = {}
Fumee.__index = Fumee

type Call = (name: string, sig: string, ...any) -> ...any

local ASSET, EFFECT = vise.joaat("core"), vise.joaat("ent_amb_steam_vent")
local SCALE = 3
local ON, OFF = 14, 5 -- secondes de fumée, secondes de pause

function Fumee.new(call: Call, spots: { Plan.Vec }): any
    return setmetatable({ call = call, spots = spots, live = {} :: { number }, on = false, since = 0 }, Fumee)
end

function Fumee:start(now: number)
    if self.call("STREAMING::HAS_NAMED_PTFX_ASSET_LOADED", "u32->b", ASSET) ~= true then
        self.call("STREAMING::REQUEST_NAMED_PTFX_ASSET", "u32->", ASSET)
        return
    end
    for _, at in self.spots do
        self.call("GRAPHICS::USE_PARTICLE_FX_ASSET", "u32->", ASSET)
        local id = self.call("GRAPHICS::_START_PTFX_LOOPED_AT_COORD", "u32,v3,v3,f32,b,b,b,b,i32->i32", EFFECT,
            at.x, at.y, at.z, 0, 0, 0, SCALE, false, false, false, false, 0)
        if type(id) == "number" and id > 0 then
            table.insert(self.live, id)
        end
    end
    self.on, self.since = true, now
end

-- La fumée déjà dans l'air se dissipe toute seule ; avec `at_once`, elle disparaît d'un coup.
function Fumee:stop(at_once: boolean?)
    for _, id in self.live do
        self.call("GRAPHICS::STOP_PARTICLE_FX_LOOPED", "i32,b->", id, false)
        if at_once then
            self.call("GRAPHICS::REMOVE_PARTICLE_FX", "i32,b->", id, false)
        end
    end
    table.clear(self.live)
    self.on = false
end

function Fumee:tick(now: number, wanted: boolean)
    if self.on and (not wanted or now - self.since > ON) then
        self:stop()
        self.since = now
    elseif not self.on and wanted and now - self.since > OFF then
        self:start(now)
    end
end

return Fumee
