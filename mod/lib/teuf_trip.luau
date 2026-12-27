--!strict
-- « Arriver à la teuf » : va sur un grand terrain, cherche autour le rond le plus plat, met la nuit,
-- attend que le mod ait tout monté, puis dépose le joueur au loin, face au mur.

local Plan = require("teuf_plan")

local Trip = {}
Trip.__index = Trip

export type Vec = { x: number, y: number, z: number }
type Call = (name: string, sig: string, ...any) -> ...any

Trip.PLACE = { x = -4257, y = 5549.9 } -- l'aérodrome des outils de test de VISE
local HOVER = 40 -- hauteur d'attente du joueur, figé, pendant que le décor charge
local TOP = 500 -- on cherche le sol depuis le haut : un toit se voit comme une bosse
local LOAD_MIN, LOAD_MAX = 4, 25 -- secondes
local BUILD_MAX = 100 -- secondes : on arrive même si le montage traîne
local SETTLE = 4 -- secondes sur place avant de lever le noir
local WALK, WAYS = 75, 12 -- mètres à pied jusqu'à la piste ; directions essayées
local WALK_BUMP = 4
local STEP, REACH = 20, 4 -- grille de recherche : de -80 à +80 m
local RINGS, SPOKES = { 11, 22, 32 }, 12
local FLAT_ENOUGH, TOO_BUMPY = 0.5, 3 -- mètres de dénivelé
local SEA = 0.3
local HOUR, MINUTE = 23, 30

function Trip.new(call: Call, ped: string, from: Vec, now: number): any
    local self = setmetatable({
        call = call, ped = ped, from = from, since = now, state = "loading",
        spots = {}, best = nil, bump = math.huge, heading = 0, arrival = nil,
    }, Trip)
    for i = -REACH, REACH do
        for j = -REACH, REACH do
            table.insert(self.spots, { x = Trip.PLACE.x + i * STEP, y = Trip.PLACE.y + j * STEP })
        end
    end
    local function far(s: any): number
        return (s.x - Trip.PLACE.x) ^ 2 + (s.y - Trip.PLACE.y) ^ 2
    end
    table.sort(self.spots, function(a, b) return far(a) > far(b) end) -- le plus proche est pris en premier, à la fin
    self:hold(true)
    self:move(Trip.PLACE.x, Trip.PLACE.y, HOVER)
    return self
end

function Trip:hold(on: boolean)
    self.call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", self.ped, on)
end

function Trip:move(x: number, y: number, z: number)
    self.call("STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", x, y, z)
    self.call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", self.ped, x, y, z, false, false, false, 0)
end

function Trip:floor(x: number, y: number): number?
    local out, normal = buffer.create(4), buffer.create(16)
    if self.call("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD", "v3,buf,buf->b", x, y, TOP, out, normal) ~= true then
        return nil
    end
    local z = buffer.readf32(out, 0)
    return if z == z and z > SEA then z else nil
end

-- Dénivelé dans un rond de 32 m, et la hauteur du centre. nil : trou, eau, ou décor pas chargé.
function Trip:measure(x: number, y: number): (number?, number)
    local z = self:floor(x, y)
    if not z then
        return nil, 0
    end
    local low, high = z, z
    for _, r in RINGS do
        for i = 1, SPOKES do
            local a = i / SPOKES * 2 * math.pi
            local g = self:floor(x + r * math.cos(a), y + r * math.sin(a))
            if not g then
                return nil, 0
            end
            low, high = math.min(low, g), math.max(high, g)
            if high - low > TOO_BUMPY then
                return nil, 0
            end
        end
    end
    return high - low, z
end

-- Le point d'arrivée : la direction où le chemin jusqu'à la piste est le plus plat.
function Trip:choose_way()
    local best, bump = self.best, math.huge
    self.heading, self.arrival = 0, { x = best.x, y = best.y, z = best.z }
    for i = 1, WAYS do
        local heading = i / WAYS * 2 * math.pi
        local rough, last = 0, nil :: Vec?
        for d = 35, WALK, 10 do
            local x, y = Plan.offset(best.x, best.y, heading, -d, 0)
            local z = self:floor(x, y)
            rough = if z then math.max(rough, math.abs(z - best.z)) else math.huge
            last = if z then { x = x, y = y, z = z } else nil
        end
        if last and rough < bump and rough < WALK_BUMP then
            self.heading, self.arrival, bump = heading, last, rough
        end
    end
end

function Trip:found(now: number)
    self:choose_way()
    self:move(self.best.x, self.best.y, self.best.z + HOVER)
    self.call("CLOCK::SET_CLOCK_TIME", "i32,i32,i32,b->", HOUR, MINUTE, 0, false)
    self.state, self.since = "building", now
end

-- Tout est monté : le joueur est posé au loin, encore figé le temps que l'image se charge.
function Trip:built(now: number)
    self:move(self.arrival.x, self.arrival.y, self.arrival.z + 1)
    self.call("ENTITY::SET_ENTITY_HEADING", "h,f32->", self.ped, self.heading)
    self.state, self.since = "settling", now
end

-- Annule et ramène le joueur d'où il vient.
function Trip:cancel()
    self:move(self.from.x, self.from.y, self.from.z)
    self:hold(false)
    self.state = "done"
end

-- À chaque image. Rend "wait", "found" (monter la teuf en `best`, face à `heading`), "arrived" ou "failed".
function Trip:tick(now: number): string
    local waited = now - self.since
    if self.state == "loading" then
        if waited < LOAD_MIN then
            return "wait"
        elseif self:floor(Trip.PLACE.x, Trip.PLACE.y) then
            self.state = "searching"
        elseif waited > LOAD_MAX then
            self:cancel()
            return "failed"
        end
    elseif self.state == "searching" then
        return self:search(now)
    elseif self.state == "building" and waited > BUILD_MAX then
        self:built(now)
    elseif self.state == "settling" and waited > SETTLE then
        self:hold(false)
        self.state = "done"
        return "arrived"
    end
    return "wait"
end

-- Un endroit par image.
function Trip:search(now: number): string
    local s = table.remove(self.spots)
    if s then
        local bump, z = self:measure(s.x, s.y)
        if bump and bump < self.bump then
            self.best, self.bump = { x = s.x, y = s.y, z = z }, bump
        end
    end
    if self.best and (self.bump < FLAT_ENOUGH or #self.spots == 0) then
        self:found(now)
        return "found"
    elseif #self.spots == 0 then
        self:cancel()
        return "failed"
    end
    return "wait"
end

return Trip
