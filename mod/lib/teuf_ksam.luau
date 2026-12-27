--!strict
-- Le mur de Ksam Ostranyt : 12 kicks, deux têtes, une enceinte couchée derrière la banderole, le pont, les lyres, les PAR,
-- deux lasers, la déco du haut avec son mapping, et la régie façade. Les formes viennent de modeles/ksam.py et deco.py.
-- Même mode d'emploi que teuf_tekni.

local Models = require("teuf_modeles")
local Plan = require("teuf_plan")
local Regie = require("teuf_regie")
local Rig = require("teuf_rig")
local Site = require("teuf_site")

local Ksam = {}

Ksam.AHEAD = 11 -- mètres entre le joueur et le mur
Ksam.WIDTH = 7.5
-- machines à fumée : droite, avant, haut. Deux devant, deux derrière le mur pour que les faisceaux se voient.
Ksam.MACHINES = { { 2.6, 0.7, 0.1 }, { -2.6, 0.7, 0.1 }, { 1.2, -1.8, 0.1 }, { -1.2, -1.8, 0.1 } }
local BEAM = 2 -- force des faisceaux, 1 à 3
local LASER = 1 -- force des lasers, 1 ou 2
local HEAD_TINTS = { "rouge", "bleu", "blanc" } -- rouge et bleu comme sur la photo
local SOLID = "prop_am_container_02a" -- conteneur invisible, pour ne pas traverser le mur
local SOLID_DEPTH = 2.65
local REGIE = 15 -- mètres entre le mur et la régie
local DECO = { 0, -0.2, 3.75 } -- le milieu de la déco, que vise le vidéoprojecteur
local SLOPE = 2
Ksam.GROUPE = "prefab_am_generator_02a" -- le groupe électrogène, que l'histoire demande de relancer
local EXTRAS = { -- modèle, avant, droite, tour
    { Ksam.GROUPE, -9, 7, 90 }, { "prop_am_barrel_brazier_01a", 11, 9, 0 },
    { "prop_am_camping_tent_l_01b", 28, 6, 15 }, { "prop_am_camping_tent_s_01a", 26, -6, 40 },
}

Ksam.tops = "turbine4" -- « turbine4 » (la photo) ou « double12 » (les têtes d'aujourd'hui)

function Ksam.key(): string
    return if Ksam.tops == "double12" then Models.names.mur_ksam_double12 else Models.names.mur_ksam
end

local function map_names(): { { string } }
    local out = {}
    for _, motif in Models.map_motifs do
        local tints = {}
        for _, tint in Models.map_tints do
            table.insert(tints, Models.names["map_" .. motif .. "_" .. tint])
        end
        table.insert(out, tints)
    end
    return out
end

function Ksam.model_names(): { string }
    local seen, out = {}, {}
    local function add(name: string)
        if not seen[name] then
            seen[name] = true
            table.insert(out, name)
        end
    end
    add(Ksam.key())
    add(Models.names.strobes_ksam)
    add(SOLID)
    for _, tint in HEAD_TINTS do
        add(Models.names["faisceau_" .. tint .. "_" .. BEAM])
    end
    for _, tint in Models.laser_tints do
        add(Models.names["nappe_" .. tint .. "_" .. LASER])
    end
    for _, tint in Models.led_tints do
        add(Models.names["pars_ksam_" .. tint])
    end
    for _, tints in map_names() do
        for _, name in tints do
            add(name)
        end
    end
    for _, name in Regie.model_names(true) do
        add(name)
    end
    for _, e in EXTRAS do
        add(e[1] :: string)
    end
    return out
end

-- Rend les objets à poser, le parc lumière, le nombre d'objets abandonnés à cause du terrain, et les postes de l'équipe.
function Ksam.build(center: Plan.Vec, heading: number, call: Rig.Call,
    ground: (number, number, number) -> number): ({ any }, any, number, { Regie.Poste })
    local rig = Rig.new(call, Models.rgb, Models.led_tints)
    local out: { any } = {}
    local function put(kind: string, name: string, at: Plan.Vec, cap: number, ready: ((h: string) -> ())?)
        table.insert(out, { kind = kind, name = name, at = at, heading = cap, ready = ready })
    end
    put("wall", Ksam.key(), center, heading)
    put("piece", SOLID, Site.world(center, heading, { 0, -SOLID_DEPTH / 2 - 0.05, 0 }), heading + math.pi / 2, function(h)
        call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, false)
    end)
    local heads = Models.heads.mur_ksam
    for n, p in heads do
        local slot = rig:fixture("head", { group = "ksam", n = n, count = #heads, side = math.sign(p[1]) }, heading)
        for i, tint in HEAD_TINTS do
            put("piece", Models.names["faisceau_" .. tint .. "_" .. BEAM], Site.world(center, heading, p), heading, slot(i))
        end
    end
    for n, p in Models.heads.lasers_ksam do
        local slot = rig:fixture("laser", { group = "laser", n = n, count = 1, side = math.sign(p[1]) }, heading, "nappe")
        for i, tint in Models.laser_tints do
            put("piece", Models.names["nappe_" .. tint .. "_" .. LASER], Site.world(center, heading, p), heading, slot(i))
        end
    end
    for i, tint in Models.led_tints do
        put("piece", Models.names["pars_ksam_" .. tint], center, heading, function(h)
            rig.pars[i] = rig:item(h)
        end)
    end
    for _, p in Models.heads.pars_ksam do
        table.insert(rig.fills, Site.world(center, heading, { p[1], p[2], p[3] + 0.25 }))
    end
    for i, tints in map_names() do
        rig.maps[i] = {}
        for j, name in tints do
            put("piece", name, center, heading, function(h)
                rig.maps[i][j] = rig:item(h)
            end)
        end
    end
    put("piece", Models.names.strobes_ksam, center, heading, function(h)
        rig.strobe = rig:item(h)
    end)
    table.insert(rig.washes, Site.world(center, heading, { 0, 4, 3.2 }))
    table.insert(rig.washes, Site.world(center, heading, { 0, 12, 4 }))
    local postes = Regie.place(put, rig, call, center, heading, REGIE, ground, Site.world(center, heading, DECO))
    local skipped, pris = 0, {}
    for _, e in EXTRAS do
        local at = Site.spot(center, heading, e[2] :: number, e[3] :: number, SLOPE, ground, pris)
        if at then
            table.insert(pris, at)
            put("extra", e[1] :: string, at, heading + math.rad(e[4] :: number))
        else
            skipped += 1
        end
    end
    return out, rig, skipped, postes
end

return Ksam
