--!strict
-- Le teknival : tous les murs, les structures et le parc lumière, en une liste d'objets à poser.
-- Les modèles viennent de modeles/fabriquer.py ; s'ils ne sont pas dans le jeu, le mod pose le petit mur.

local Models = require("teuf_modeles")
local Plan = require("teuf_plan")
local Regie = require("teuf_regie")
local Rig = require("teuf_rig")
local Site = require("teuf_site")

local Tekni = {}

export type Piece = { kind: "wall" | "piece" | "extra", name: string, at: Plan.Vec, heading: number, ready: ((h: string) -> ())? }

Tekni.AHEAD = 22 -- mètres entre le joueur et le mur principal
Tekni.WIDTH = 16 -- largeur du portique
Tekni.MACHINES = { { 7, 1.5, 0.1 }, { -7, 1.5, 0.1 }, { 4, -2, 0.1 }, { -4, -2, 0.1 } } -- machines à fumée : droite, avant, haut
local REGIE = 26.5 -- mètres entre le mur principal et la régie
-- Force des lumières, au choix : faisceau 1 (doux) à 3 (fort), nappe et tunnel 1 (doux) ou 2 (fort). Pas besoin de relancer le jeu.
local LEVELS = { faisceau = 3, nappe = 2, tunnel = 1 }
local SLOPE = 3 -- un mur dont le sol est plus haut ou plus bas que ça n'est pas posé

-- Conteneurs du jeu, invisibles, pour qu'on ne traverse pas les murs. Leur longueur est sur leur axe y.
local SOLIDS = { long = "prop_am_container_01a", court = "prop_am_container_02a" }
local SOLID_DEPTH = 2.65

local HEAD_TINTS = {
    portique = { "rouge", "bleu", "blanc" },
    griffe = { "violet", "ambre" },
    mur_neant = { "rouge", "blanc" }, mur_fonk = { "violet", "vert" },
    mur_gamma = { "bleu", "blanc" }, mur_rouge = { "rouge", "ambre" },
}
local PORTIQUE_LASERS = { { -7.6, 1.5, 8.85 }, { 7.6, 1.5, 8.85 } }

-- Autour : les groupes électrogènes derrière les murs, le campement et les braseros au fond.
local EXTRAS = {
    { "prefab_am_generator_03a", -6.5, 5, 90 }, { "prefab_am_generator_02a", -6.5, -5, 90 },
    { "prop_am_barrel_brazier_01a", 30, 7, 0 }, { "prop_am_barrel_brazier_01a", 33, -8, 0 },
    { "prop_am_camping_tent_l_01b", 56, 2, 15 }, { "prop_am_camping_tent_s_01a", 53, 7, -30 },
    { "prop_am_camping_tent_s_01a", 54, -5, 40 }, { "prop_am_camping_tent_s_01a", 58, -10, 100 },
    { "prop_am_gazebo_02a", 51, -1, 10 },
}

local function lit(shape: string, tint: string): string
    return Models.names[shape .. "_" .. tint .. "_" .. LEVELS[shape]]
end

-- Le modèle existe en plusieurs forces et ce n'est pas celle qu'on a choisie.
local function unused(name: string): boolean
    local shape, level = string.match(name, "^(%a+)_%a+_(%d)$")
    return shape ~= nil and LEVELS[shape] ~= tonumber(level)
end

function Tekni.key(): string
    return Models.names.mur_mt
end

function Tekni.model_names(): { string }
    local seen, out = {}, {}
    local function add(name: string)
        if not seen[name] then
            seen[name] = true
            table.insert(out, name)
        end
    end
    for key, name in Models.names do
        local ailleurs = string.find(key, "ksam", 1, true) or string.find(key, "^map_") or string.find(key, "^proj")
        if not ailleurs and not unused(key) then
            add(name)
        end
    end
    for _, name in SOLIDS do
        add(name)
    end
    for _, name in Regie.model_names(false) do
        add(name)
    end
    for _, e in EXTRAS do
        add(e[1] :: string)
    end
    return out
end

local function lights_of(out: { Piece }, rig: any, place: Site.Place, at: Plan.Vec, heading: number, claw: number)
    local heads = Models.heads[place.name]
    if not heads then
        return
    end
    local tints = HEAD_TINTS[place.name]
    for n, p in heads do
        local head = { group = place.name, n = n + claw, count = #heads, side = math.sign(p[1]) }
        local slot = rig:fixture("head", head, heading)
        local spot = Site.world(at, heading, p)
        for i, tint in tints do
            table.insert(out, { kind = "piece", name = lit("faisceau", tint), at = spot, heading = heading, ready = slot(i) })
        end
    end
end

local function laser(out: { Piece }, rig: any, shape: string, n: number, spot: Plan.Vec, heading: number, side: number, tints: { string })
    local slot = rig:fixture("laser", { group = "laser", n = n, count = 1, side = side }, heading, shape)
    for i, tint in tints do
        table.insert(out, { kind = "piece", name = lit(shape, tint), at = spot, heading = heading, ready = slot(i) })
    end
end

local function stage_lights(out: { Piece }, rig: any, at: Plan.Vec, heading: number)
    for i, tint in Models.led_tints do
        table.insert(out, { kind = "piece", name = Models.names["anneau_" .. tint], at = at, heading = heading,
            ready = function(h) rig.ring[i] = rig:item(h) end })
        table.insert(out, { kind = "piece", name = Models.names["rayons_" .. tint], at = at, heading = heading,
            ready = function(h) rig.rays[i] = rig:item(h) end })
    end
    table.insert(out, { kind = "piece", name = Models.names.strobes, at = at, heading = heading,
        ready = function(h) rig.strobe = rig:item(h) end })
    table.insert(out, { kind = "piece", name = Models.names.enseigne, at = Site.world(at, heading, { 0, -0.1, Models.sizes.mur_mt[2] + 0.04 }),
        heading = heading })
    laser(out, rig, "tunnel", 0, Site.world(at, heading, Models.ring), heading, 1, Models.laser_tints)
    for n, p in PORTIQUE_LASERS do
        laser(out, rig, "nappe", n, Site.world(at, heading, p), heading, math.sign(p[1]), Models.laser_tints)
    end
end

-- Le sol le plus bas sous un mur, ou nil si le terrain ne va pas.
local function footing(at: Plan.Vec, x: number, y: number, heading: number, width: number, ground: (number, number, number) -> number): number?
    local low = math.huge
    for side = -1, 1 do
        local gx, gy = Plan.offset(x, y, heading, 0, side * width / 2)
        local z = ground(gx, gy, at.z)
        if math.abs(z - at.z) > SLOPE then
            return nil
        end
        low = math.min(low, z)
    end
    return low
end

function Tekni.build(center: Plan.Vec, heading: number, call: Rig.Call, ground: (number, number, number) -> number,
    niveau: number?): ({ Piece }, any, number, { Regie.Poste })
    local out: { Piece } = {}
    local lights: { Piece } = {}
    local rig = Rig.new(call, Models.rgb, Models.led_tints)
    local skipped, claws, side_lasers = 0, 0, 2
    for _, place in Site.places(niveau) do
        local x, y = Plan.offset(center.x, center.y, heading, place.ahead, place.side)
        local turned = heading + place.turn
        local main = place.name == "mur_mt" or place.name == "portique"
        local z = if main then center.z else footing(center, x, y, turned, place.width, ground)
        if not z then
            skipped += 1
            continue
        end
        local at = { x = x, y = y, z = z }
        table.insert(out, { kind = if place.name == "mur_mt" then "wall" else "piece", name = Models.names[place.name], at = at, heading = turned })
        if place.solid then
            table.insert(out, { kind = "piece", name = SOLIDS[place.solid], heading = turned + math.pi / 2,
                at = Site.world(at, turned, { 0, -SOLID_DEPTH / 2 - 0.03, 0 }),
                ready = function(h) call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, false) end })
            table.insert(rig.washes, Site.world(at, turned, { 0, 4.5, 3.4 }))
        end
        lights_of(lights, rig, place, at, turned, if place.name == "griffe" then claws else 0)
        if place.name == "griffe" then
            claws += 1
        elseif place.name == "portique" then
            stage_lights(lights, rig, at, turned)
        elseif place.name == "mur_neant" or place.name == "mur_fonk" then
            side_lasers += 1
            laser(lights, rig, "nappe", side_lasers, Site.world(at, turned, { 0, 0.8, Models.sizes[place.name][2] + 1.75 }), turned,
                math.sign(place.side), { "vert", "bleu" })
        end
    end
    table.insert(rig.washes, Site.world(center, heading, { 0, 20, 5 }))
    for _, piece in lights do
        table.insert(out, piece)
    end
    local postes = Regie.place(function(kind, name, at, cap, ready)
        table.insert(out, { kind = kind :: any, name = name, at = at, heading = cap, ready = ready })
    end, rig, call, center, heading, REGIE, ground)
    for _, e in EXTRAS do
        local ahead, side, turn = e[2] :: number, e[3] :: number, math.rad(e[4] :: number)
        local x, y = Plan.offset(center.x, center.y, heading, ahead, side)
        local z = ground(x, y, center.z)
        if math.abs(z - center.z) <= SLOPE then
            table.insert(out, { kind = "extra", name = e[1] :: string, at = { x = x, y = y, z = z }, heading = heading + turn })
        end
    end
    return out, rig, skipped, postes
end

return Tekni
