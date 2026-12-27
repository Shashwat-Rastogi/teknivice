local T = require("vise_test")
local Plan = require("teuf_plan")

local function fixed(v) return function() return v end end
local DIMS = { w = 1, d = 1, h = 2, bottom = -1, cx = 0 }

T.test("devant et droite suivent le cap du jeu", function()
    local x, y = Plan.offset(0, 0, 0, 5, 2)
    T.near(x, 2); T.near(y, 5)
    x, y = Plan.offset(0, 0, math.pi / 2, 5, 2)
    T.near(x, -5); T.near(y, 2)
end)

T.test("heading_to retrouve la direction de offset", function()
    for _, h in { 0, 1, -2, 3 } do
        local x, y = Plan.offset(10, 20, h, 7, 0)
        T.near(Plan.heading_to(10, 20, x, y), h, 0.001)
    end
end)

T.test("dims refuse les tailles absurdes", function()
    T.equal(Plan.dims({ x = 0, y = 0, z = 0 }, { x = 0, y = 0, z = 0 }), nil)
    T.equal(Plan.dims({ x = 0, y = 0, z = 0 }, { x = 900, y = 1, z = 1 }), nil)
    T.near(Plan.dims({ x = -1, y = -0.5, z = -1 }, { x = 1, y = 0.5, z = 1 }).w, 2)
end)

T.test("la grille respecte le maximum de caissons", function()
    local cols, rows = Plan.grid({ w = 0.3, d = 0.3, h = 0.3, bottom = 0, cx = 0 }, 8, 4, 24)
    T.truthy(cols * rows <= 24)
    cols, rows = Plan.grid(DIMS, 8, 4, 24)
    T.equal(cols, 8); T.equal(rows, 2)
end)

T.test("un petit caisson donne un mur plus petit, pas une tour", function()
    local cols, rows = Plan.grid({ w = 0.77, d = 0.52, h = 0.34, bottom = 0, cx = 0 }, 8, 4, 24)
    T.truthy(cols * rows <= 24)
    T.truthy(cols * 0.77 > rows * 0.34)
end)

T.test("la grosse enceinte donne 11 colonnes sur 2 étages", function()
    local cols, rows = Plan.grid({ w = 0.75, d = 0.66, h = 2.14, bottom = 0, cx = 0 }, 8, 4, 24)
    T.equal(cols, 11); T.equal(rows, 2)
end)

T.test("le mur est centré et posé au sol", function()
    local wall = Plan.wall({ x = 10, y = 20, z = 5 }, 0.7, math.pi, DIMS, 4, 2)
    T.equal(#wall, 8)
    local sx, sy, low = 0, 0, math.huge
    for _, p in wall do sx += p.x; sy += p.y; low = math.min(low, p.z) end
    T.near(sx / 8, 10); T.near(sy / 8, 20)
    T.near(low - 1, 5) -- origine 1 m au-dessus du bas du modèle
end)

T.test("un modèle décentré reste centré une fois tourné", function()
    local dims = { w = 2, d = 1, h = 1, bottom = 0, cx = 1 }
    local p = Plan.wall({ x = 0, y = 0, z = 0 }, 0.4, math.pi, dims, 1, 1)[1]
    local x, y = Plan.offset(p.x, p.y, 0.4 + math.pi, 0, dims.cx)
    T.near(x, 0); T.near(y, 0)
end)

T.test("la foule est devant le mur et laisse la place au joueur", function()
    local player = { x = 0, y = 9, z = 0 }
    local crowd = Plan.crowd({ x = 0, y = 0, z = 0 }, 0, 20, 3.5, 1.9, 11, player, math.random)
    T.equal(#crowd, 20)
    for _, p in crowd do
        T.truthy(p.y > 2.5)
        T.truthy((p.x - player.x) ^ 2 + (p.y - player.y) ^ 2 > 1.9)
    end
end)

T.test("les gens arrivent du côté opposé au mur", function()
    for _, r in { 0, 0.5, 0.999 } do
        local _, y = Plan.arrival({ x = 0, y = 0, z = 0 }, 0, 24, 36, fixed(r))
        T.truthy(y > 0)
    end
end)
