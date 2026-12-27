--!strict
-- La régie façade : face au mur, derrière la piste. Le DJ, le gars des lumières, le vidéoprojecteur, la rubalise autour.
-- Aucune fonction du jeu ici. Les formes viennent de modeles/regie.py, la table du DJ et le barnum sont ceux du jeu.

local Models = require("teuf_modeles")
local Plan = require("teuf_plan")
local Rig = require("teuf_rig")
local Site = require("teuf_site")

local Regie = {}

export type Poste = { x: number, y: number, z: number, heading: number }
type Put = (kind: string, name: string, at: Plan.Vec, heading: number, ready: ((h: string) -> ())?) -> ()

-- Dans le repère de la régie : +x à droite, +y vers le mur.
local LUMIERES, PROJECTEUR = { -1.2, 0, 0 }, { 0, 1.35, 0 }
local TABLE_DJ, BARNUM = "prop_am_dj_desk_01a", "prop_am_gazebo_03a"
local OBJETS = { { TABLE_DJ, 1.2, 0 }, { BARNUM, 0, -0.4 } }
local POSTES = { { 1.2, -0.85, 0 }, { -1.3, -0.72, 0 } } -- le DJ, puis les lumières
local LAMPE = { 0, -0.5, 1.7 }
local RECULS = { 0, 1.5, -1, 3 } -- si le terrain penche trop, on cherche un peu plus loin ou plus près
local PLAT = 0.6

function Regie.model_names(projecteur: boolean): { string }
    local out = { TABLE_DJ, BARNUM, Models.names.regie, Models.names.regie_lueurs, Models.names.enclos }
    if projecteur then
        table.insert(out, Models.names.projecteur)
        for _, tint in Models.map_tints do
            table.insert(out, Models.names["projection_" .. tint])
        end
    end
    return out
end

-- `ahead` : distance du mur. `cible` : ce que vise le vidéoprojecteur, ou nil s'il n'y en a pas. Rend les postes de l'équipe.
function Regie.place(put: Put, rig: any, call: Rig.Call, center: Plan.Vec, heading: number, ahead: number,
    ground: (number, number, number) -> number, cible: Plan.Vec?): { Poste }
    local cap = heading + math.pi
    local at, ecart = center, math.huge
    for _, recul in RECULS do
        local x, y = Plan.offset(center.x, center.y, heading, ahead + recul, 0)
        local z = ground(x, y, center.z)
        if math.abs(z - center.z) < ecart then
            at, ecart = { x = x, y = y, z = z }, math.abs(z - center.z)
        end
        if ecart <= PLAT then
            break
        end
    end
    local function sol(p: { number }): Plan.Vec
        local v = Site.world(at, cap, p)
        return { x = v.x, y = v.y, z = ground(v.x, v.y, at.z) + p[3] }
    end
    for _, o in OBJETS do
        put("extra", o[1] :: string, sol({ o[2] :: number, o[3] :: number, 0 }), cap)
    end
    local lumieres = sol(LUMIERES)
    put("piece", Models.names.regie, lumieres, cap)
    -- notre table n'arrête personne : celle du jeu, invisible, s'en charge
    put("piece", TABLE_DJ, lumieres, cap, function(h)
        call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, false)
    end)
    put("piece", Models.names.regie_lueurs, lumieres, cap, function(h)
        table.insert(rig.toujours, rig:item(h))
    end)
    put("piece", Models.names.enclos, at, cap)
    rig.lampe = sol(LAMPE)
    if cible then
        local pied = sol(PROJECTEUR)
        put("piece", Models.names.projecteur, pied, cap)
        local objectif = Site.world(pied, cap, Models.heads.projecteur[1])
        local loin = math.sqrt((cible.x - objectif.x) ^ 2 + (cible.y - objectif.y) ^ 2)
        local leve, vers = math.atan2(cible.z - objectif.z, loin), Plan.heading_to(objectif.x, objectif.y, cible.x, cible.y)
        for i, tint in Models.map_tints do
            put("piece", Models.names["projection_" .. tint], objectif, vers, function(h)
                call("ENTITY::SET_ENTITY_ROTATION", "h,v3,i32,b->", h, leve, 0, vers, 2, true)
                rig.projection[i] = rig:item(h)
            end)
        end
    end
    local out = {}
    for _, p in POSTES do
        local v = sol(p)
        table.insert(out, { x = v.x, y = v.y, z = v.z, heading = cap })
    end
    return out
end

return Regie
