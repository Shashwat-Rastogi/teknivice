--!strict
-- Calculs de placement de la teuf : aucune fonction du jeu ici, donc testable à part.
-- Repère du jeu : cap en radians, 0 = +Y, pi/2 = -X.

local Plan = {}

export type Vec = { x: number, y: number, z: number }
export type Dims = { w: number, d: number, h: number, bottom: number, cx: number }

function Plan.forward(heading: number): (number, number)
    return -math.sin(heading), math.cos(heading)
end

-- Point à `ahead` mètres devant et `side` mètres à droite de (x, y).
function Plan.offset(x: number, y: number, heading: number, ahead: number, side: number): (number, number)
    local fx, fy = Plan.forward(heading)
    return x + fx * ahead + fy * side, y + fy * ahead - fx * side
end

function Plan.heading_to(ax: number, ay: number, bx: number, by: number): number
    return math.atan2(-(bx - ax), by - ay)
end

-- Taille d'un modèle à partir de ses deux coins, ou nil si le jeu répond n'importe quoi.
function Plan.dims(lo: Vec, hi: Vec): Dims?
    local w, d, h = hi.x - lo.x, hi.y - lo.y, hi.z - lo.z
    for _, size in { w, d, h } do
        if size ~= size or size < 0.1 or size > 20 then
            return nil
        end
    end
    return { w = w, d = d, h = h, bottom = lo.z, cx = (lo.x + hi.x) / 2 }
end

-- Combien de colonnes et d'étages pour approcher la taille voulue. Au-delà de `max` caissons,
-- le mur rétrécit en gardant ses proportions.
function Plan.grid(dims: Dims, width: number, height: number, max: number): (number, number)
    local cols, rows = math.max(1, width / dims.w), math.max(1, height / dims.h)
    if math.round(cols) * math.round(rows) > max then
        local shrink = math.sqrt(max / (cols * rows))
        rows = math.max(1, math.floor(rows * shrink))
        cols = math.min(math.floor(cols), max // rows)
    end
    return math.max(1, math.round(cols)), math.max(1, math.round(rows))
end

-- Positions des caissons. `heading` = cap vers lequel le mur envoie le son,
-- `turn` = angle entre l'avant du modèle et l'avant du jeu.
function Plan.wall(center: Vec, heading: number, turn: number, dims: Dims, cols: number, rows: number): { Vec }
    local out = {}
    local model_heading = heading + turn
    for row = 0, rows - 1 do
        for col = 0, cols - 1 do
            local side = (col - (cols - 1) / 2) * dims.w
            local x, y = Plan.offset(center.x, center.y, model_heading, 0, side - dims.cx)
            table.insert(out, { x = x, y = y, z = center.z + row * dims.h - dims.bottom })
        end
    end
    return out
end

-- Places de danse devant le mur : quinconce un peu désordonné, avec de l'air autour du joueur.
function Plan.crowd(center: Vec, heading: number, count: number, near: number, spacing: number, width: number,
    player: Vec, random: () -> number): { Vec }
    local out = {}
    local per_row = math.max(2, math.floor(width / spacing))
    local row = 0
    while #out < count and row < 40 do
        for col = 0, per_row - 1 do
            if #out >= count then
                break
            end
            local shift = if row % 2 == 1 then 0.5 else 0
            local side = (col + shift - (per_row - 1) / 2) * spacing + (random() - 0.5) * spacing * 0.5
            local ahead = near + row * spacing + (random() - 0.5) * spacing * 0.5
            local x, y = Plan.offset(center.x, center.y, heading, ahead, side)
            local dx, dy = x - player.x, y - player.y
            if dx * dx + dy * dy > 1.4 * 1.4 then
                table.insert(out, { x = x, y = y, z = center.z })
            end
        end
        row += 1
    end
    return out
end

-- Point d'arrivée d'une personne : loin, du côté opposé au mur.
function Plan.arrival(center: Vec, heading: number, near: number, far: number, random: () -> number): (number, number)
    local angle = heading + (random() - 0.5) * math.pi * 0.9
    return Plan.offset(center.x, center.y, angle, near + (far - near) * random(), 0)
end

return Plan
