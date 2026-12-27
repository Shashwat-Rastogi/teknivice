--!strict
-- Les gens : d'où ils arrivent, où ils dansent, et comment ils repartent. Le DJ et le gars des lumières aussi.

local Jeu = require("teuf_jeu")
local Plan = require("teuf_plan")
local Sol = require("teuf_sol")

local Gens = {}

export type Dancer = { h: string, spot: Plan.Vec, state: "walk" | "dance" | "dead", since: number, dance: number, restarts: number, face: number? }
export type Piste = { near: number, spacing: number, width: number }

Gens.MODELES = {
    "a_m_y_aa_raver_nightlife_mixed_mid_00", "a_f_y_aa_raver_nightlife_mixed_mid_00",
    "a_m_y_aa_eccentricraver_nightlife_mixed_mid_00", "a_f_y_aa_eccentricraver_nightlife_mixed_mid_00",
    "a_m_y_aa_hipsterarty_casual_mixed_mid_00", "a_f_y_aa_hipsterarty_casual_mixed_mid_00",
}
-- Danses techno du jeu, valables pour les hommes et les femmes. Absentes exprès : « doux », « mains en l'air doux »
-- et « mains en l'air à fond » (0x431C74E2, 0xBC467459, 0x456735B1), le mod Spider-Man a remplacé une partie de leurs gestes.
local DANCES = {
    0xC3ED327F, 0xE163006E, 0xB99AA242, -- mains en l'air
    0xAF92DD46, 0xB0472C8E, 0xFC243571, 0x7785B0CE, -- fort, fort, à fond, moyen
}
local CREW_DANCE = 0x7785B0CE -- à la régie, on bouge sans lâcher les machines
local ARRIVAL = { near = 24, far = 36, timeout = 45, reach = 1.3, level = 4 }
local MAX_DANCE_RESTARTS = 5

local call = Jeu.call

local function walk_to(h: string, spot: Plan.Vec)
    local nobody = string.rep("\0", 16)
    call("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", h, spot.x, spot.y, spot.z,
        if math.random() < 0.3 then 2.0 else 1.0, nobody, false, 0, -1.0)
end

local function start_dance(center: Plan.Vec, d: Dancer, now: number)
    local at = Jeu.coords(d.h) or d.spot
    call("TASK::CLEAR_PED_TASKS", "h,b,b->", d.h, true, false)
    call("ENTITY::SET_ENTITY_HEADING", "h,f32->", d.h,
        d.face or Plan.heading_to(at.x, at.y, center.x, center.y) + (math.random() - 0.5) * 0.7)
    call("TASK::TASK_START_SCENARIO_IN_PLACE_HASH", "h,u32,i32,b,u32,f32,b->", d.h, d.dance, -1, true, 0, -1.0, false)
    d.state, d.since = "dance", now
end

local function watch_dancer(center: Plan.Vec, d: Dancer, now: number)
    if d.state == "dead" then
        return
    end
    if call("ENTITY::IS_ENTITY_DEAD", "h->b", d.h) then
        d.state = "dead"
    elseif d.state == "walk" then
        local at = Jeu.coords(d.h)
        local close = at and (at.x - d.spot.x) ^ 2 + (at.y - d.spot.y) ^ 2 < ARRIVAL.reach ^ 2
        if close then
            start_dance(center, d, now)
        elseif now - d.since > ARRIVAL.timeout then -- coincé en route
            call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", d.h, d.spot.x, d.spot.y, d.spot.z + 1,
                false, false, false, 0)
            start_dance(center, d, now)
        end
    elseif now - d.since > 8 and d.restarts < MAX_DANCE_RESTARTS
        and not call("PED::IS_PED_USING_ANY_SCENARIO", "h,b->b", d.h, false) then
        d.restarts += 1
        start_dance(center, d, now)
    end
end

function Gens.surveiller(dancers: { Dancer }, center: Plan.Vec, now: number)
    for i = #dancers, 1, -1 do
        local d = dancers[i]
        if Jeu.exists(d.h) then
            watch_dancer(center, d, now)
        else
            table.remove(dancers, i)
        end
    end
end

-- Quelqu'un vient d'apparaître : il marche jusqu'à sa place. `face` : pour la régie, le cap à garder.
function Gens.accueillir(dancers: { Dancer }, h: string, spot: Plan.Vec, face: number?, now: number)
    call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true)
    table.insert(dancers, { h = h, spot = spot, state = "walk", since = now,
        dance = if face then CREW_DANCE else DANCES[math.random(#DANCES)], restarts = 0, face = face })
    walk_to(h, spot)
end

-- La personne rentre à pied, et le jeu s'en occupe.
function Gens.renvoyer(d: Dancer)
    if d.state == "dead" or not Jeu.exists(d.h) then
        return
    end
    call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", d.h, false)
    call("TASK::CLEAR_PED_TASKS", "h,b,b->", d.h, true, false)
    call("TASK::TASK_WANDER_STANDARD", "h,f32,i32->", d.h, 10, 10)
    local b = buffer.create(16)
    buffer.writestring(b, 0, d.h, 16)
    call("ENTITY::SET_PED_AS_NO_LONGER_NEEDED", "buf->", b)
end

local function arrival_point(center: Plan.Vec, heading: number, spot: Plan.Vec): Plan.Vec
    for _ = 1, 8 do
        local x, y = Plan.arrival(center, heading, ARRIVAL.near, ARRIVAL.far, math.random)
        local z, found = Sol.ground(x, y, center.z)
        if found and math.abs(z - center.z) < ARRIVAL.level then
            return { x = x, y = y, z = z }
        end
    end
    return spot -- rien de sûr autour : la personne apparaît à sa place
end

-- Qui faire apparaître, en demandes pour le script principal : d'abord l'équipe de la régie (`postes`), puis `combien` danseurs.
-- Rend deux listes vides si aucun modèle n'a chargé.
function Gens.prevoir(o: { center: Plan.Vec, heading: number, player: Plan.Vec, postes: { any }, combien: number, piste: Piste }): ({ any }, { any })
    local hashes, equipe, foule = {}, {}, {}
    for _, name in Gens.MODELES do
        local hash = vise.mm3_64(name)
        if Jeu.loaded(hash) then
            table.insert(hashes, hash)
        end
    end
    if #hashes == 0 then
        return equipe, foule
    end
    for i, p in o.postes do -- le DJ et le gars des lumières, face au mur
        table.insert(equipe, { kind = "ped", hash = hashes[(i - 1) % #hashes + 1], at = { x = p.x, y = p.y, z = p.z + 1 }, heading = p.heading,
            spot = { x = p.x, y = p.y, z = p.z }, tries = 0, face = p.heading })
    end
    local piste = o.piste
    for i, spot in Plan.crowd(o.center, o.heading, o.combien, piste.near, piste.spacing, piste.width, o.player, math.random) do
        spot.z = (Sol.ground(spot.x, spot.y, o.center.z))
        local at = arrival_point(o.center, o.heading, spot)
        table.insert(foule, { kind = "ped", hash = hashes[(i - 1) % #hashes + 1], at = { x = at.x, y = at.y, z = at.z + 1 },
            heading = Plan.heading_to(at.x, at.y, spot.x, spot.y), spot = spot, tries = 0 })
    end
    return equipe, foule
end

return Gens
