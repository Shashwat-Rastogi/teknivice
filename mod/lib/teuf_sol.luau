--!strict
-- Le terrain : hauteur du sol, pente sous le mur, routes autour.

local Plan = require("teuf_plan")
local WorldNav = require("world_nav")

local Sol = {}

type Call = (name: string, sig: string, ...any) -> ...any

Sol.SLOPE = 1.5 -- écart de sol accepté sous le mur

function Sol.ground(x: number, y: number, near_z: number): (number, boolean)
    return WorldNav.resolve_ground_z(x, y, near_z, near_z)
end

-- Sol sous le mur : nil si c'est trop en pente.
function Sol.under_wall(x: number, y: number, heading: number, near_z: number, width: number): number?
    local low, high = math.huge, -math.huge
    for side = -1, 1 do
        local gx, gy = Plan.offset(x, y, heading, 0, side * width / 2)
        local z = Sol.ground(gx, gy, near_z)
        low, high = math.min(low, z), math.max(high, z)
    end
    return if high - low > Sol.SLOPE then nil else low
end

-- Vrai si le mur ou la piste tombe sur la route. Un seul point ne compte pas : un chemin de terre passe souvent par là.
function Sol.on_road(call: Call, wall: Plan.Vec, facing: number): boolean
    local hits = 0
    for _, p in { { 0, 0 }, { 0, 7 }, { 0, -7 }, { -10, 0 }, { -20, 0 } } do
        local x, y = Plan.offset(wall.x, wall.y, facing, p[1], p[2])
        hits += if call("PATH::IS_POINT_ON_ROAD", "v3->b", x, y, wall.z) == true then 1 else 0
    end
    return hits >= 2
end

-- Distance approximative de la route la plus proche, ou nil au-delà de 300 m.
function Sol.road_distance(call: Call, at: Plan.Vec): number?
    for _, radius in { 40, 80, 160, 300 } do
        for i = 1, 16 do
            local x, y = Plan.offset(at.x, at.y, i / 16 * 2 * math.pi, radius, 0)
            if call("PATH::IS_POINT_ON_ROAD", "v3->b", x, y, (Sol.ground(x, y, at.z))) == true then
                return radius
            end
        end
    end
    return nil
end

return Sol
