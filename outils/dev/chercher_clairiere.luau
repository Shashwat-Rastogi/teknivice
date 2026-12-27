--!nonstrict
-- Recherche ponctuelle d'une clairière plate en forêt, puis dépôt du joueur. Se lance au chargement.
local CENTERS = {
    { -3400, 5900 }, { -3300, 6400 }, { -3700, 5700 }, { -2500, 5600 }, { -3000, 5400 }, { -2600, 6600 },
    { -3700, 6300 }, { -4300, 6200 }, { -4700, 5700 }, { -5000, 5000 }, { -4000, 4900 }, { -5366, 3482 },
}
local SKY, TOP = 220, 500
local LOAD_MIN, LOAD_MAX, SETTLE = 4, 12, 4
local STEP, REACH = 18, 5
local RINGS, SPOKES = { 4, 8, 12 }, 10
local FLAT, CLEAR, FAR = 1.1, 15, 60
local RAYS, WANTED = 24, 13
local ROAD = 60

local clock, state, since = 0, "start", 0
local ped, from
local index, spots, best, tried, flat, top_trees = 0, {}, nil, 0, 0, 0
local dark = 0

local function log(t) vise.log("foret: " .. t) end
local told = {}
local function call(name, sig, ...)
    local r = table.pack(pcall(vise.native.call, name, sig, ...))
    if not r[1] then
        if not told[name] then told[name] = true; log(name .. " : " .. tostring(r[2])) end
        return nil
    end
    return table.unpack(r, 2, r.n)
end
local function move(x, y, z)
    call("STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", x, y, z)
    call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", ped, x, y, z, false, false, false, 0)
end
local function hold(on) call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", ped, on) end
local bz, bn = buffer.create(4), buffer.create(16)
local function floor(x, y)
    if call("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD", "v3,buf,buf->b", x, y, TOP, bz, bn) ~= true then return nil end
    local z = buffer.readf32(bz, 0)
    return if z == z and z > 0.8 then z else nil
end
local function measure(x, y)
    local z = floor(x, y)
    if not z then return nil end
    local low, high = z, z
    for _, r in RINGS do
        for i = 1, SPOKES do
            local a = i / SPOKES * 2 * math.pi
            local g = floor(x + r * math.cos(a), y + r * math.sin(a))
            if not g then return nil end
            low, high = math.min(low, g), math.max(high, g)
            if high - low > FLAT then return nil end
        end
    end
    return high - low, z
end
local bHit, bPos, bNor, bEnt = buffer.create(8), buffer.create(16), buffer.create(16), buffer.create(16)
local function ray(x, y, z, a, flags)
    local id = call("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32",
        x, y, z, x + FAR * math.cos(a), y + FAR * math.sin(a), z + 3, flags, ped, 4)
    if not id then return nil end
    buffer.fill(bHit, 0, 0)
    call("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,i32->i32", id, bHit, bPos, bNor, bEnt, 0)
    if buffer.readu8(bHit, 0) == 0 then return nil end
    return math.sqrt((buffer.readf32(bPos, 0) - x) ^ 2 + (buffer.readf32(bPos, 4) - y) ^ 2)
end
-- Arbres touchés tout autour, et le plus proche obstacle de tout genre.
local function look(x, y, z)
    local trees, near = 0, FAR
    for i = 1, RAYS do
        local a = i / RAYS * 2 * math.pi
        local d = ray(x, y, z + 1.5, a, 256)
        if d then trees += 1; near = math.min(near, d) end
        local w = ray(x, y, z + 1.5, a, 1 + 16)
        if w then near = math.min(near, w) end
    end
    return trees, near
end
local function road(x, y, z)
    for _, r in { 0, 20, 40, ROAD } do
        for i = 1, 12 do
            local a = i / 12 * 2 * math.pi
            if call("PATH::IS_POINT_ON_ROAD", "v3->b", x + r * math.cos(a), y + r * math.sin(a), z) == true then return true end
        end
    end
    return false
end

local function down(x, y, z, flags)
    local id = call("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", x, y, z + 60, x, y, z - 2, flags, ped, 4)
    if not id then return nil end
    buffer.fill(bHit, 0, 0)
    call("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,i32->i32", id, bHit, bPos, bNor, bEnt, 0)
    return if buffer.readu8(bHit, 0) ~= 0 then buffer.readf32(bPos, 8) else nil
end

local AT = { -5090, 4910 }
local SCAN, SIDE = 6, 14 -- pas et étendue de la recherche fine
local TO_WALL, TO_PLAYER = 6, 5
local arrival, heading
local function start()
    ped = call("PLAYER::PLAYER_PED_ID", "->h")
    if not ped or not vise.native.handle_valid(ped) or call("ANIMSCENE::_IS_CUTSCENE_PLAYING", "->b") == true then return end
    local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    if type(x) ~= "number" then return end
    from = { x = x, y = y, z = z }
    hold(true)
    move(AT[1], AT[2], SKY)
    for i = -SIDE, SIDE do for j = -SIDE, SIDE do table.insert(spots, { AT[1] + i * SCAN, AT[2] + j * SCAN }) end end
    state, since = "loading", clock
end
local function score(x, y)
    local bump, z = measure(x, y)
    if not bump then return end
    flat += 1
    local trees, near = look(x, y, z)
    local cover = 0
    for i = -2, 2 do for j = -2, 2 do
        local h = down(x + i * 4, y + j * 4, z, 256)
        if h and h > z + 2 then cover += 1 end
    end end
    local on_road = call("PATH::IS_POINT_ON_ROAD", "v3->b", x, y, z) == true
    local note = math.min(near, 18) + trees * 0.4 - cover * 1.2 - bump * 2 - (if on_road then 20 else 0)
    if trees >= 8 and (not best or note > best.note) then
        best = { x = x, y = y, z = z, bump = bump, trees = trees, near = near, cover = cover, note = note, road = on_road }
    end
end
-- Le côté du mur : celui où la forêt est la plus fournie derrière.
local function choose()
    local b, top = best, -1
    for i = 1, 16 do
        local a = i / 16 * 2 * math.pi
        local fx, fy = -math.sin(a), math.cos(a)
        local n = 0
        for k = -4, 4 do
            if ray(b.x, b.y, b.z + 1.5, math.atan2(fy, fx) + k * 0.13, 256) then n += 1 end
        end
        if n > top then
            top, heading = n, a
            local px, py = b.x - fx * TO_PLAYER, b.y - fy * TO_PLAYER
            arrival = { x = px, y = py, z = floor(px, py) or b.z }
        end
    end
    log(string.format("clairière %.1f, %.1f, %.1f : dénivelé %.2f, arbres %d/24, le plus proche à %.0f m, branches %d/25, route %s, derrière le mur %d/9",
        b.x, b.y, b.z, b.bump, b.trees, b.near, b.cover, tostring(b.road), top))
end
vise.on_tick(function(dt)
    clock += dt
    dark = math.clamp(dark + (if state ~= "start" and state ~= "done" then dt / 0.4 else -dt / 1.5), 0, 1)
    if state == "start" then
        start()
    elseif state == "loading" then
        local z = floor(AT[1], AT[2])
        if clock - since > LOAD_MIN and z then move(AT[1], AT[2], z + 1.5); state, since = "near", clock
        elseif clock - since > 20 then move(from.x, from.y, from.z); state, since = "settling", clock; log("pas de sol, retour") end
    elseif state == "near" and clock - since > 5 then
        state = "searching"
    elseif state == "searching" then
        for _ = 1, 3 do local p = table.remove(spots); if p then score(p[1], p[2]) end end
        if #spots == 0 then
            log("endroits plats : " .. flat)
            if best then
                choose()
                move(arrival.x, arrival.y, arrival.z + 1)
                call("ENTITY::SET_ENTITY_HEADING", "h,f32->", ped, heading)
                call("CLOCK::SET_CLOCK_TIME", "i32,i32,i32,b->", 18, 30, 0, false)
            else
                move(from.x, from.y, from.z); log("rien, retour")
            end
            state, since = "settling", clock
        end
    elseif state == "settling" and clock - since > SETTLE then
        hold(false); state = "done"
        local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
        local w = call("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", ped)
        log(string.format("arrivé à %.1f, %.1f, %.1f, cap %.2f, police %s", x or 0, y or 0, z or 0, call("ENTITY::GET_ENTITY_HEADING", "h->f32", ped) or 0, tostring(w)))
    end
end)
vise.ui.on_hud(function()
    if dark > 0 then
        vise.ui.draw_rect(0, 0, 8000, 8000, 0, 0, 0, dark, 0)
        vise.ui.draw_text(120, 120, "Tu te gares au bout du chemin, dans la foret...", 1, 1, 1, dark)
    end
end)
vise.on_unload(function(reason)
    if reason ~= "shutdown" and from and state ~= "done" and state ~= "start" then move(from.x, from.y, from.z); hold(false) end
end)
