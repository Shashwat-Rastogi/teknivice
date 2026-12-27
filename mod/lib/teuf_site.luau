--!strict
-- Le plan du teknival : quel modèle va où, autour de la piste. Aucune fonction du jeu ici.
-- Repère : `ahead` = du mur principal vers les danseurs, `side` = vers la droite, `turn` = cap par rapport au mur principal.

local Plan = require("teuf_plan")

local Site = {}

export type Place = { name: string, ahead: number, side: number, turn: number, solid: string?, width: number }

local RADIUS = 24 -- la piste : tous les murs regardent son centre
local SIDES = { { "mur_void", 60 }, { "mur_fonk", -60 }, { "mur_lambda", 116 }, { "mur_clear", -116 } }
local CLAWS = { 35, -35, 88, -88, 143, -143 }

function Site.around(degrees: number): (number, number, number)
    local a = math.rad(degrees)
    return RADIUS * (1 - math.cos(a)), RADIUS * math.sin(a), a
end

-- `niveau` : 2 = le mur principal, 3 = avec Void et Funktion-One, 4 (ou rien) = tout.
function Site.places(niveau: number?): { Place }
    local complet = niveau == nil or niveau >= 4
    local out: { Place } = {
        { name = "mur_mt", ahead = 0, side = 0, turn = 0, solid = "long", width = 12 },
        { name = "portique", ahead = 0, side = 0, turn = 0, width = 16 },
    }
    for i, s in SIDES do
        if not complet and (niveau == 2 or i > 2) then
            break
        end
        local ahead, side, turn = Site.around(s[2] :: number)
        table.insert(out, { name = s[1] :: string, ahead = ahead, side = side, turn = turn, solid = "court", width = 7 })
    end
    for i, degrees in CLAWS do
        if not complet and (niveau == 2 or i > 2) then
            break
        end
        local ahead, side, turn = Site.around(degrees)
        table.insert(out, { name = "griffe", ahead = ahead, side = side, turn = turn, width = 1 })
    end
    return out
end

-- Un coin assez plat pour un accessoire : la place voulue, son miroir de l'autre côté du mur, ou un peu plus près ou plus loin.
-- `pris` : les places déjà prises. Rend nil si tout est à plus de `slope` mètres du niveau du mur.
local ESSAIS = { { 1, 1 }, { 1, -1 }, { 0.8, 1 }, { 1.2, 1 }, { 0.8, -1 }, { 1.2, -1 }, { 0.6, 1.3 }, { 0.6, -1.3 } }
local TOUR = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
local PENCHE, LIBRE = 0.3, 4 -- mètres : dénivelé accepté sur deux mètres, écart entre deux accessoires

function Site.spot(center: Plan.Vec, heading: number, ahead: number, side: number, slope: number,
    ground: (number, number, number) -> number, pris: { Plan.Vec }): Plan.Vec?
    local best, best_tilt = nil :: Plan.Vec?, math.huge
    for _, e in ESSAIS do
        local x, y = Plan.offset(center.x, center.y, heading, ahead * e[1], side * e[2])
        local z = ground(x, y, center.z)
        local libre = math.abs(z - center.z) <= slope
        for _, p in pris do
            libre = libre and (p.x - x) ^ 2 + (p.y - y) ^ 2 > LIBRE ^ 2
        end
        if not libre then
            continue
        end
        local low, high = z, z
        for _, d in TOUR do
            local h = ground(x + d[1], y + d[2], z)
            low, high = math.min(low, h), math.max(high, h)
        end
        if high - low < best_tilt then
            best, best_tilt = { x = x, y = y, z = z }, high - low
        end
        if best_tilt <= PENCHE then
            break
        end
    end
    return best
end

-- Un point donné dans le repère d'un modèle (x à droite, y devant, z en haut), dans le monde.
function Site.world(at: Plan.Vec, heading: number, p: { number }): Plan.Vec
    local x, y = Plan.offset(at.x, at.y, heading, p[2], p[1])
    return { x = x, y = y, z = at.z + p[3] }
end

return Site
