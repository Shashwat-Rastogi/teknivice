--!strict
-- Pose ta teuf, dans GTA VI : le mur de Ksam Ostranyt, ou un teknival.
-- F5 = monter les murs, les structures et les lumières devant soi, le son part et les gens viennent danser. Fin (END) = tout remballer.
-- Début (HOME) = écran noir, la teuf se monte sur un grand terrain, de nuit, et on arrive à pied.
-- Suppr (DELETE) = le menu : commencer une partie (argent, public, police), acheter du matos, régler le son.
-- Sans les modèles du mod (dossier mods/stream), F5 pose un petit mur avec les enceintes du jeu.
-- Sans musique à soi (dossier musique), le mur passe la radio du jeu.

local Fumee = require("teuf_fumee")
local Ksam = require("teuf_ksam")
local Mode = require("teuf_mode")
local Plan = require("teuf_plan")
local Radio = require("teuf_radio")
local Site = require("teuf_site")
local Sol = require("teuf_sol")
local Son = require("teuf_son")
local Sons = require("teuf_sons")
local Tekni = require("teuf_tekni")
local Trip = require("teuf_trip")

local KEY_START, KEY_STOP, KEY_TRIP, KEY_MENU = "F5", "END", "HOME", "DELETE"

-- ---- réglages ----
local BIG = { ksam = Ksam, tekni = Tekni } :: { [string]: any } -- les installations faites de nos modèles 3D
local PEOPLE = { small = 20, ksam = 30, tekni = 40 }
local NIGHT = { from = 5, to = 20, hour = 23, minute = 30 } -- le teknival se vit de nuit : entre 5 h et 20 h, l'heure passe à 23 h 30
local TRAFFIC = 0.15 -- circulation autour de la teuf (1 = normale)
local STROBES = true -- false : pas de stroboscopes
local WALL = {
    -- le premier que le jeu charge ; tailles mesurées en jeu : 0,75 x 2,14 m, 0,81 x 1,32 m, 0,69 x 1,35 m
    models = { "prop_am_speaker_07a", "prop_am_racing_speaker_01a", "prop_am_speaker_05a" },
    turn = math.pi, -- 0 si les enceintes tournent le dos aux danseurs
    width = 8, height = 4, max = 24, -- mètres, mètres, caissons
    ahead = 9, -- mètres entre le joueur et le mur
}
local EXTRAS = { -- autour du mur, facultatif
    { model = "prop_am_worklight_02a", ahead = 0.5, side = 6 },
    { model = "prop_am_worklight_02a", ahead = 0.5, side = -6 },
    { model = "prop_am_generator_01a", ahead = -4, side = 5 },
}
local FLOOR = {
    small = { near = 3.5, spacing = 1.9, width = 11 },
    ksam = { near = 3, spacing = 1.7, width = 10 },
    tekni = { near = 5, spacing = 2.1, width = 19 },
}
local ARRIVAL = { near = 24, far = 36, timeout = 45, reach = 1.3, level = 4 }
local SOUND = {
    small = { volume = 1.6, near = 9, far = 170 }, ksam = { volume = 1.8, near = 12, far = 230 }, tekni = { volume = 2, near = 16, far = 300 },
    lead = 0, -- millisecondes : plus grand si les lumières sont en retard sur le son
}
local CURTAIN = { close = 0.6, open = 3 } -- secondes, écran noir du voyage
local LEAVE_DISTANCE = 400 -- trop loin : tout est rangé
local PED_MODELS = {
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

local QUIET_ROADS = {
    "VEHICLE::SET_VEHICLE_DENSITY_MULTIPLIER_THIS_FRAME", "VEHICLE::_SET_VEHICLE_DENSITY_MULTIPLIER_ON_ROADS_THIS_FRAME",
    "VEHICLE::SET_RANDOM_VEHICLE_DENSITY_MULTIPLIER_THIS_FRAME", "VEHICLE::SET_PARKED_VEHICLE_DENSITY_MULTIPLIER_THIS_FRAME",
}
local LOAD_TIMEOUT, CREATE_TIMEOUT = 25, 30
local MAX_IN_FLIGHT, CREATE_EVERY, WATCH_EVERY = 6, 0.12, 0.5
local MAX_DANCE_RESTARTS = 5

type Taille = "small" | "ksam" | "tekni"
type Job = {
    kind: "wall" | "piece" | "extra" | "ped", hash: string, at: Plan.Vec, heading: number, spot: Plan.Vec?, tries: number,
    ready: ((h: string) -> ())?,
    face: number?, -- pour la régie : le cap à garder
}
type Flight = { req: number, job: Job, since: number }
type Dancer = { h: string, spot: Plan.Vec, state: "walk" | "dance" | "dead", since: number, dance: number, restarts: number, face: number? }
type Teuf = {
    phase: "loading" | "on", mode: Taille, models: { string },
    since: number,
    center: Plan.Vec, heading: number, player: Plan.Vec,
    wall_hash: string?,
    jobs: { Job }, flights: { Flight }, objects: { string }, dancers: { Dancer },
    walls: number, walls_left: number, people_told: boolean,
    next_create: number, next_watch: number,
    son: any, -- le DJ (teuf_son), ou la radio du jeu (teuf_radio)
    source: Plan.Vec, -- d'où sort le son
    rig: any, smoke: any,
    crew: { any }, -- les postes de la régie : le DJ, les lumières
    waiting: { Job }?, -- en partie : les gens pas encore venus, ils arrivent quand le public monte
}

local clock = 0
local teuf: Teuf? = nil
local trip: any = nil -- voyage en cours vers le terrain
local dark = 0 -- écran noir du voyage, de 0 à 1
local mode: any = nil -- la partie en cours, créée plus bas
local orphans: { Flight } = {} -- demandes encore en route quand la teuf a été remballée

local function log(text: string)
    vise.log("teuf: " .. text)
end

local failed: { [string]: boolean } = {}
local function call(name: string, sig: string, ...: any): ...any
    local r = table.pack(pcall(vise.native.call, name, sig, ...))
    if not r[1] then
        if not failed[name] then
            failed[name] = true
            log(name .. " a échoué : " .. tostring(r[2]))
        end
        return nil
    end
    return table.unpack(r, 2, r.n)
end

local function say(title: string, body: string)
    log(title .. " - " .. body)
    if vise.gameui and vise.gameui.available() then
        pcall(vise.gameui.notice, "toast", title, body, nil, 5)
    end
end

local function exists(h: string): boolean
    return call("ENTITY::DOES_ENTITY_EXIST", "h->b", h) == true
end

local function coords(h: string): Plan.Vec?
    local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
    return if type(x) == "number" then { x = x, y = y, z = z } else nil
end

local function delete_entity(h: string)
    if exists(h) then
        call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
        local b = buffer.create(16)
        buffer.writestring(b, 0, h, 16)
        call("ENTITY::DELETE_ENTITY", "buf->", b)
    end
end

local function loaded(hash: string): boolean
    return call("STREAMING::HAS_MODEL_LOADED", "u64->b", hash) == true
end

local function valid(hash: string): boolean
    return call("STREAMING::IS_MODEL_VALID", "u64->b", hash) == true
end

local function models_of(mode: Taille): { string }
    local names = table.clone(PED_MODELS)
    if BIG[mode] then
        table.move(BIG[mode].model_names(), 1, 200, #names + 1, names)
    else
        table.move(WALL.models, 1, #WALL.models, #names + 1, names)
        for _, extra in EXTRAS do
            table.insert(names, extra.model)
        end
    end
    if #Sons.tracks == 0 then
        table.insert(names, Radio.POSTE)
    end
    local out = {}
    for _, name in names do
        table.insert(out, vise.mm3_64(name))
    end
    return out
end

local function request_models(t: Teuf)
    for _, hash in t.models do
        if valid(hash) and not loaded(hash) then
            call("STREAMING::REQUEST_MODEL", "u64,i32->", hash, 0)
        end
    end
end

local function release_models(t: Teuf)
    for _, hash in t.models do
        call("STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED", "u64->", hash)
    end
end

local function model_dims(hash: string): Plan.Dims
    local lo, hi = buffer.create(32), buffer.create(32)
    call("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", hash, lo, hi)
    local function vec(b: buffer): Plan.Vec
        return { x = buffer.readf32(b, 0), y = buffer.readf32(b, 4), z = buffer.readf32(b, 8) }
    end
    local dims = Plan.dims(vec(lo), vec(hi))
    if dims then
        log(string.format("caisson de %.2f x %.2f x %.2f m, bas à %.2f", dims.w, dims.d, dims.h, dims.bottom))
        return dims
    end
    log("taille du caisson inconnue, valeurs par défaut")
    return { w = 1.2, d = 0.9, h = 1.2, bottom = 0, cx = 0 }
end

local ground = Sol.ground

-- ---- son ----
local function sound_tick(t: Teuf)
    if t.walls == 0 or t.walls_left > 0 then
        return
    end
    local x, y, z = call("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
    local _, _, yaw = call("CAMERA::GET_FINAL_RENDERED_CAM_ROT", "i32->v3", 2)
    if type(x) == "number" and type(yaw) == "number" then
        vise.audio.listener(x, y, z, yaw)
    end
    t.son:tick(t.source, mode:recul(SOUND[t.mode].far), mode:moment().genres)
end

-- ---- les gens ----
local function walk_to(h: string, spot: Plan.Vec)
    local nobody = string.rep("\0", 16)
    call("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", h, spot.x, spot.y, spot.z,
        if math.random() < 0.3 then 2.0 else 1.0, nobody, false, 0, -1.0)
end

local function start_dance(t: Teuf, d: Dancer)
    local at = coords(d.h) or d.spot
    call("TASK::CLEAR_PED_TASKS", "h,b,b->", d.h, true, false)
    call("ENTITY::SET_ENTITY_HEADING", "h,f32->", d.h,
        d.face or Plan.heading_to(at.x, at.y, t.center.x, t.center.y) + (math.random() - 0.5) * 0.7)
    call("TASK::TASK_START_SCENARIO_IN_PLACE_HASH", "h,u32,i32,b,u32,f32,b->", d.h, d.dance, -1, true, 0, -1.0, false)
    d.state, d.since = "dance", clock
end

local function watch_dancer(t: Teuf, d: Dancer)
    if d.state == "dead" then
        return
    end
    if call("ENTITY::IS_ENTITY_DEAD", "h->b", d.h) then
        d.state = "dead"
    elseif d.state == "walk" then
        local at = coords(d.h)
        local close = at and (at.x - d.spot.x) ^ 2 + (at.y - d.spot.y) ^ 2 < ARRIVAL.reach ^ 2
        if close then
            start_dance(t, d)
        elseif clock - d.since > ARRIVAL.timeout then -- coincé en route
            call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", d.h, d.spot.x, d.spot.y, d.spot.z + 1,
                false, false, false, 0)
            start_dance(t, d)
        end
    elseif clock - d.since > 8 and d.restarts < MAX_DANCE_RESTARTS
        and not call("PED::IS_PED_USING_ANY_SCENARIO", "h,b->b", d.h, false) then
        d.restarts += 1
        start_dance(t, d)
    end
end

local function watch_crowd(t: Teuf)
    for i = #t.dancers, 1, -1 do
        local d = t.dancers[i]
        if exists(d.h) then
            watch_dancer(t, d)
        else
            table.remove(t.dancers, i)
        end
    end
end

-- ---- création des objets et des gens, quelques-uns à la fois ----
local function arrived(t: Teuf, job: Job, h: string)
    call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
    call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, true)
    if job.kind == "ped" then
        local spot = job.spot :: Plan.Vec
        call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true)
        table.insert(t.dancers, { h = h, spot = spot, state = "walk", since = clock,
            dance = if job.face then CREW_DANCE else DANCES[math.random(#DANCES)], restarts = 0, face = job.face })
        walk_to(h, spot)
        return
    end
    call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", h, job.at.x, job.at.y, job.at.z, false, false, false, 0)
    call("ENTITY::SET_ENTITY_HEADING", "h,f32->", h, job.heading)
    if job.kind == "extra" then
        call("OBJECT::PLACE_OBJECT_ON_GROUND_PROPERLY", "h,b,b->b", h, true, false)
    end
    call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h, true)
    table.insert(t.objects, h)
    if job.ready then
        job.ready(h)
    end
end

local function settle(t: Teuf, job: Job, ok: boolean)
    if job.kind == "wall" then
        t.walls_left -= 1
        t.walls += if ok then 1 else 0
        if t.walls_left == 0 and t.walls == 0 then
            say("Pose ta teuf", "Le mur n'a pas pu être posé")
        end
    end
end

local function create(job: Job): number
    local at = job.at
    if job.kind == "ped" then
        return call("VISE::_CREATE_PED_TRACKED", "u64,v3,f32->u32", job.hash, at.x, at.y, at.z, job.heading) or 0
    end
    return call("VISE::_CREATE_OBJECT_TRACKED", "u64,v3,b->u32", job.hash, at.x, at.y, at.z, false) or 0
end

-- État d'une demande : "wait", "ready" avec l'objet, ou "failed".
local function poll(f: Flight): (string, string?)
    local state, h = call("VISE::_CREATE_RESULT", "u32->i32,h", f.req)
    if state == 1 and clock - f.since < CREATE_TIMEOUT then
        return "wait", nil
    end
    call("VISE::_CREATE_RELEASE", "u32->", f.req)
    if state == 2 and h then
        return "ready", h
    end
    return "failed", nil
end

local function spawn_tick(t: Teuf)
    for i = #t.flights, 1, -1 do
        local f = t.flights[i]
        local state, h = poll(f)
        if state ~= "wait" then
            table.remove(t.flights, i)
            if state == "ready" then
                arrived(t, f.job, h :: string)
                settle(t, f.job, true)
            elseif f.job.tries < 2 then
                table.insert(t.jobs, f.job)
            else
                settle(t, f.job, false)
            end
        end
    end
    if #t.jobs > 0 and #t.flights < MAX_IN_FLIGHT and clock >= t.next_create then
        t.next_create = clock + CREATE_EVERY
        local job = table.remove(t.jobs, 1) :: Job
        job.tries += 1
        local req = create(job)
        if req ~= 0 then
            table.insert(t.flights, { req = req, job = job, since = clock })
        elseif job.tries < 2 then
            table.insert(t.jobs, job)
        else
            settle(t, job, false)
        end
    end
    if #t.jobs == 0 and #t.flights == 0 and not t.people_told then
        t.people_told = true
        log(string.format("%d %s, %d objets en tout, %d personnes", t.walls, if t.mode == "small" then "caissons" else "grand mur",
            #t.objects, #t.dancers))
        if not t.waiting then -- en partie, des gens arrivent encore
            release_models(t)
        end
    end
end

local function orphans_tick()
    for i = #orphans, 1, -1 do
        local state, h = poll(orphans[i])
        if state ~= "wait" then
            table.remove(orphans, i)
            if h then
                delete_entity(h)
            end
        end
    end
end

-- ---- début et fin ----
local function plan_wall(t: Teuf, hash: string)
    local dims = model_dims(hash)
    local cols, rows = Plan.grid(dims, WALL.width, WALL.height, WALL.max)
    for _, at in Plan.wall(t.center, t.heading, WALL.turn, dims, cols, rows) do
        table.insert(t.jobs, { kind = "wall", hash = hash, at = at, heading = t.heading + WALL.turn, tries = 0 })
        t.walls_left += 1
    end
    for _, extra in EXTRAS do
        local extra_hash = vise.mm3_64(extra.model)
        if loaded(extra_hash) then
            local x, y = Plan.offset(t.center.x, t.center.y, t.heading, extra.ahead, extra.side)
            table.insert(t.jobs, { kind = "extra", hash = extra_hash,
                at = { x = x, y = y, z = (ground(x, y, t.center.z)) }, heading = t.heading + WALL.turn, tries = 0 })
        end
    end
end

local function plan_big(t: Teuf)
    local big = BIG[t.mode]
    local pieces, rig, skipped, crew = big.build(t.center, t.heading, call, function(x, y, z)
        return (ground(x, y, z))
    end, mode:niveau())
    t.rig, t.crew = rig, crew
    for _, p in pieces do
        local hash = vise.mm3_64(p.name)
        if loaded(hash) then
            table.insert(t.jobs, { kind = p.kind, hash = hash, at = p.at, heading = p.heading, tries = 0, ready = p.ready })
            t.walls_left += if p.kind == "wall" then 1 else 0
        else
            log("modèle pas chargé : " .. p.name)
        end
    end
    local spots = {}
    for _, p in big.MACHINES or {} do
        table.insert(spots, Site.world(t.center, t.heading, p))
    end
    t.smoke = if #spots > 0 then Fumee.new(call, spots) else nil
    log(string.format("teknival : %d objets à poser, %d murs ou accessoires laissés de côté à cause du terrain", #t.jobs, skipped))
end

local function plan_radio(t: Teuf)
    if t.son.brancher then
        table.insert(t.jobs, { kind = "piece", hash = vise.mm3_64(Radio.POSTE), at = t.source, heading = t.heading, tries = 0, ready = function(h)
            call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, false)
            t.son:brancher(h)
        end })
    end
end

local function arrival_point(t: Teuf, spot: Plan.Vec): Plan.Vec
    for _ = 1, 8 do
        local x, y = Plan.arrival(t.center, t.heading, ARRIVAL.near, ARRIVAL.far, math.random)
        local z, found = ground(x, y, t.center.z)
        if found and math.abs(z - t.center.z) < ARRIVAL.level then
            return { x = x, y = y, z = z }
        end
    end
    return spot -- rien de sûr autour : la personne apparaît à sa place
end

local function plan_people(t: Teuf)
    local hashes = {}
    for _, name in PED_MODELS do
        local hash = vise.mm3_64(name)
        if loaded(hash) then
            table.insert(hashes, hash)
        end
    end
    if #hashes == 0 then
        say("Pose ta teuf", "Personne n'est venu : aucun modèle chargé")
        return
    end
    for i, p in t.crew do -- le DJ et le gars des lumières, face au mur
        table.insert(t.jobs, { kind = "ped", hash = hashes[(i - 1) % #hashes + 1], at = { x = p.x, y = p.y, z = p.z + 1 }, heading = p.heading,
            spot = { x = p.x, y = p.y, z = p.z }, tries = 0, face = p.heading })
    end
    local floor = FLOOR[t.mode]
    for i, spot in Plan.crowd(t.center, t.heading, PEOPLE[t.mode], floor.near, floor.spacing, floor.width, t.player, math.random) do
        spot.z = (ground(spot.x, spot.y, t.center.z))
        local at = arrival_point(t, spot)
        table.insert(t.waiting or t.jobs, { kind = "ped", hash = hashes[(i - 1) % #hashes + 1], at = { x = at.x, y = at.y, z = at.z + 1 },
            heading = Plan.heading_to(at.x, at.y, spot.x, spot.y), spot = spot, tries = 0 })
    end
end

-- En partie, la foule visible suit le public. Les gens ne repartent qu'à la fin.
local function people_tick(t: Teuf)
    local waiting = t.waiting
    if not waiting or t.walls == 0 or t.walls_left > 0 then
        return
    end
    local here = PEOPLE[t.mode] - #waiting
    for _ = here + 1, math.min(PEOPLE[t.mode], mode:public()) do
        local job = table.remove(waiting, 1)
        if not job then
            break
        end
        table.insert(t.jobs, job)
    end
end

local function all_loaded(t: Teuf): boolean
    for _, hash in t.models do
        if valid(hash) and not loaded(hash) then
            return false
        end
    end
    return true
end

-- Le modèle du mur : le nôtre, ou la première enceinte du jeu qui a chargé.
local function wall_model(t: Teuf): string?
    for _, name in if BIG[t.mode] then { BIG[t.mode].key() } else WALL.models do
        if loaded(vise.mm3_64(name)) then
            return name
        end
    end
    return nil
end

local function loading_tick(t: Teuf)
    if clock < t.next_watch then
        return
    end
    t.next_watch = clock + 0.25
    if not all_loaded(t) and clock - t.since < LOAD_TIMEOUT then
        request_models(t)
        return
    end
    local name = wall_model(t)
    if not name then
        teuf = nil
        mode:finir("annule")
        release_models(t)
        say("Pose ta teuf", "Les enceintes n'ont pas chargé, réessaie")
        return
    end
    log("mur en " .. name)
    t.phase = "on"
    if BIG[t.mode] then
        plan_big(t)
    else
        plan_wall(t, vise.mm3_64(name))
    end
    plan_radio(t)
    plan_people(t)
end

-- Le joueur et sa position, s'il peut poser le son maintenant.
local function ready_player(): (string?, Plan.Vec?)
    if teuf then
        say("Pose ta teuf", "Le mur est déjà posé. " .. "Fin pour remballer")
        return nil, nil
    end
    local ped = call("PLAYER::PLAYER_PED_ID", "->h")
    local at = ped and vise.native.handle_valid(ped) and coords(ped)
    if not at then
        return nil, nil
    end
    if call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, false, false, false) then
        say("Pose ta teuf", "Descends de la voiture d'abord")
        return nil, nil
    end
    return ped, at
end

-- La nuit ne finit pas tant que ça tape.
local function keep_night()
    local moment = mode:moment()
    if moment.jour then
        return
    end
    local hour = call("CLOCK::GET_CLOCK_HOURS", "->i32")
    if type(hour) == "number" and hour >= NIGHT.from and hour < NIGHT.to then
        call("CLOCK::SET_CLOCK_TIME", "i32,i32,i32,b->", NIGHT.hour, NIGHT.minute, 0, false)
    end
end

-- Qui fait la musique : le DJ avec les morceaux du joueur, sinon la radio du jeu.
local function new_sound(size: Taille): any
    if #Sons.tracks == 0 then
        return Radio.new({ call = call, heure = vise.time.clock, reach = SOUND[size], station = mode:station() })
    end
    return Son.new({
        audio = vise.audio, heure = vise.time.clock, tracks = Sons.tracks, beats = Sons.beats, reach = SOUND[size],
        recents = mode:recents(), random = math.random, dire = function(titre)
            say("Pose ta teuf", titre)
        end,
    })
end

-- `at` : le joueur, ou le centre de la piste quand il arrive plus tard. `chosen` : terrain déjà choisi, pas de question de route.
local function launch(at: Plan.Vec, facing: number, chosen: boolean)
    local feet = at.z - 1
    local wanted = mode:installation()
    local big = BIG[wanted]
    local size: Taille = if valid(vise.mm3_64(big.key())) then wanted else "small"
    local x, y = Plan.offset(at.x, at.y, facing, if size ~= "small" then big.AHEAD else WALL.ahead, 0)
    local z = Sol.under_wall(x, y, facing, feet, if size ~= "small" then big.WIDTH else WALL.width)
    if not z or math.abs(z - feet) > Sol.SLOPE * 2 then
        say("Pose ta teuf", "Trop en pente ici, trouve un coin plus plat")
        return
    end
    if (size ~= "small" or mode:active()) and not chosen and Sol.on_road(call, { x = x, y = y, z = z }, facing) then
        say("Pose ta teuf", "T'es sur la route. Va te poser dans un champ")
        return
    end
    if size ~= "small" then
        keep_night()
    end
    local waiting = if mode:active() then {} else nil
    teuf = {
        phase = "loading", mode = size, models = models_of(size), since = clock, center = { x = x, y = y, z = z }, heading = facing + math.pi, player = at,
        jobs = {}, flights = {}, objects = {}, dancers = {}, walls = 0, walls_left = 0, people_told = false,
        next_create = 0, next_watch = 0, waiting = waiting, rig = nil, smoke = nil, crew = {},
        source = { x = x, y = y, z = z + WALL.height / 2 }, son = new_sound(size),
    }
    request_models(teuf :: Teuf)
    mode:poser(x, y, if waiting then Sol.road_distance(call, { x = x, y = y, z = z }) else nil)
    say("Pose ta teuf", if size ~= "small" then "On monte le son, recule un peu" else "On monte le mur")
end

local function start()
    local ped, at = ready_player()
    if ped and at then
        launch(at, call("ENTITY::GET_ENTITY_HEADING", "h->f32", ped) or 0, false)
    end
end

-- `walk_home` : les gens repartent à pied et le jeu s'en occupe, sinon ils disparaissent avec le reste.
local function stop(walk_home: boolean, fin: string)
    local t = teuf
    if not t then
        return
    end
    teuf = nil
    mode:finir(fin)
    t.son:stop()
    mode:retenir(t.son)
    if t.smoke then
        t.smoke:stop(true)
    end
    for _, h in t.objects do
        delete_entity(h)
    end
    for _, d in t.dancers do
        if walk_home and d.state ~= "dead" and exists(d.h) then
            call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", d.h, false)
            call("TASK::CLEAR_PED_TASKS", "h,b,b->", d.h, true, false)
            call("TASK::TASK_WANDER_STANDARD", "h,f32,i32->", d.h, 10, 10)
            local b = buffer.create(16)
            buffer.writestring(b, 0, d.h, 16)
            call("ENTITY::SET_PED_AS_NO_LONGER_NEEDED", "buf->", b)
        else
            delete_entity(d.h)
        end
    end
    for _, f in t.flights do
        table.insert(orphans, f)
    end
    if not t.people_told or t.waiting then
        release_models(t)
    end
    log("remballé")
end

local function go()
    local ped, at = ready_player()
    if ped and at then
        say("Pose ta teuf", "On file au teknival")
        trip = Trip.new(call, ped, at, clock)
    end
end

-- Rend vrai tant que la teuf n'existe pas encore.
local function trip_tick(): boolean
    local state = trip:tick(clock)
    if state == "found" then
        log(string.format("terrain à %.0f, %.0f, %.1f, dénivelé %.1f m", trip.best.x, trip.best.y, trip.best.z, trip.bump))
        launch({ x = trip.best.x, y = trip.best.y, z = trip.best.z + 1 }, trip.heading, true)
    elseif state == "arrived" then
        trip = nil
        say("Pose ta teuf", "Suis le son")
        return false
    elseif state == "failed" then
        trip = nil
        say("Pose ta teuf", "Pas de terrain plat là-bas, retour au départ")
        return true
    end
    if trip.state == "building" then
        if not teuf then -- modèles pas chargés, ou remballé en route
            trip:cancel()
            trip = nil
            say("Pose ta teuf", "La teuf n'a pas pu se monter, retour au départ")
        elseif teuf.people_told then
            trip:built(clock)
        end
    end
    return teuf == nil
end

local function pack_up()
    if teuf then
        stop(true, "remballe")
        say("Pose ta teuf", "Tout est remballé")
    end
end

local function menu_tick(dt: number)
    if vise.input.just_pressed(KEY_MENU) and not trip then
        mode:menu(teuf ~= nil, teuf ~= nil and teuf.son.suivante ~= nil)
    end
    local choice = mode:tick(dt, teuf ~= nil and teuf.walls > 0 and teuf.walls_left == 0)
    if choice == "poser" then
        start()
    elseif choice == "voyage" then
        go()
    elseif choice == "station" and teuf then
        teuf.son:suivante()
    elseif choice == "remballer" then
        pack_up()
    elseif choice == "saisie" then
        stop(true, "saisie")
    end
end

local function too_far(t: Teuf): boolean
    local ped = call("PLAYER::PLAYER_PED_ID", "->h")
    local at = ped and vise.native.handle_valid(ped) and coords(ped)
    return at ~= nil and at ~= false and (at.x - t.center.x) ^ 2 + (at.y - t.center.y) ^ 2 > LEAVE_DISTANCE ^ 2
end

mode = Mode.new(say, function(hour)
    call("CLOCK::SET_CLOCK_TIME", "i32,i32,i32,b->", hour, 0, 0, false)
end)

vise.ui.on_hud(function()
    if not trip then
        mode:draw(teuf ~= nil)
    end
    if dark > 0 then
        vise.ui.draw_rect(0, 0, 8000, 8000, 0, 0, 0, dark, 0)
        vise.ui.draw_text(120, 120, "Tu te gares, tu coupes les phares. Ça tape au loin...", 1, 1, 1, dark)
    end
end)

vise.on_tick(function(dt: number)
    clock += dt
    dark = math.clamp(dark + (if trip then dt / CURTAIN.close else -dt / CURTAIN.open), 0, 1)
    if trip and trip_tick() then
        return
    end
    if vise.input.just_pressed(KEY_START) then
        start()
    elseif vise.input.just_pressed(KEY_TRIP) then
        go()
    elseif vise.input.just_pressed(KEY_STOP) then
        pack_up()
    end
    menu_tick(dt)
    orphans_tick()
    local t = teuf
    if not t then
        return
    end
    if t.phase == "loading" then
        loading_tick(t)
        return
    end
    if t.mode ~= "small" then
        for _, name in QUIET_ROADS do
            call(name, "f32->", TRAFFIC)
        end
    end
    people_tick(t)
    spawn_tick(t)
    sound_tick(t)
    if t.rig and t.walls > 0 then -- même si le son ne sort pas
        if mode:coupure() then
            t.rig:dark()
        else
            local song, ms = t.son:ecoute()
            t.rig:tick(song, ms + SOUND.lead, STROBES, mode:moment().energie)
        end
    end
    if t.smoke then
        t.smoke:tick(clock, mode:moment().fumee and not mode:coupure())
    end
    if clock >= t.next_watch then
        t.next_watch = clock + WATCH_EVERY
        watch_crowd(t)
        if t.mode ~= "small" then
            keep_night()
        end
        if not trip and too_far(t) then
            stop(false, "abandon")
            say("Pose ta teuf", "Trop loin du mur, tout est rangé")
        end
    end
end)

vise.on_unload(function(reason)
    if reason ~= "shutdown" then
        if trip then
            trip:cancel()
        end
        stop(false, "annule")
        orphans_tick()
    end
end)

log("prêt : " .. KEY_START .. " pose le mur, " .. "Fin remballe, " .. "Début emmène au teknival, Suppr ouvre le menu")
