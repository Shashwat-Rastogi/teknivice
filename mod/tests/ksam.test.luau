local T = require("vise_test")
local Ksam = require("teuf_ksam")
local Models = require("teuf_modeles")
local Show = require("teuf_show")
local Site = require("teuf_site")

local function build()
    return Ksam.build({ x = 0, y = 0, z = 10 }, 0, function() return nil end, function() return 10 end)
end

T.test("chaque pièce du mur Ksam est demandée au jeu", function()
    local demandes = {}
    for _, name in Ksam.model_names() do demandes[name] = true end
    local pieces = build()
    for _, p in pieces do
        T.truthy(p.name and demandes[p.name], tostring(p.name))
    end
    T.equal(pieces[1].kind, "wall")
end)

T.test("les deux jeux de têtes existent", function()
    T.equal(Ksam.key(), Models.names.mur_ksam)
    Ksam.tops = "double12"
    T.truthy(Ksam.key() ~= Models.names.mur_ksam)
    Ksam.tops = "turbine4"
end)

T.test("le mapping n'allume qu'un motif, et rien pendant le calage ou une coupure", function()
    local pieces, rig = build()
    local n = 0
    for _, p in pieces do
        if p.ready then n += 1; p.ready("h" .. n) end
    end
    local function allumes()
        local total = 0
        for _, tints in rig.maps do
            for _, item in tints do total += if item.shown then 1 else 0 end
        end
        return total
    end
    local song = Show.song(nil)
    rig:tick(song, 10, true, 1)
    T.equal(allumes(), 1)
    rig:tick(song, 10, true, 0.2)
    T.equal(allumes(), 0)
    rig:tick(song, 10, true, 1)
    T.truthy(rig.toujours[1].shown)
    rig:dark()
    T.equal(allumes(), 0)
    for _, groupe in { rig.pars, rig.projection, rig.toujours } do
        T.truthy(#groupe > 0)
        for _, item in groupe do T.equal(item.shown, false) end
    end
end)

T.test("la régie est face au mur, derrière la piste, avec le DJ et le gars des lumières", function()
    local _, _, _, postes = build()
    T.equal(#postes, 2)
    for _, p in postes do
        T.truthy(p.y > 14 and p.y < 18, p.y) -- le mur regarde vers +y
        T.near(math.abs(p.x), 1.25, 0.2)
        T.near(p.heading, math.pi, 0.001)
    end
end)

T.test("la régie avance ou recule quand le terrain penche trop", function()
    local _, _, _, postes = Ksam.build({ x = 0, y = 0, z = 10 }, 0, function() return nil end, function(_, y)
        return if y > 14.5 then 13 else 10
    end)
    T.truthy(postes[1].y < 15.5, postes[1].y)
end)

T.test("le mapping reste en haut : rien sous 1,7 m, donc rien sur les basses", function()
    for _, motif in Models.map_motifs do
        T.truthy(Models.low[motif] > 1.7, motif)
    end
end)

T.test("deux motifs se répondent d'un temps à l'autre", function()
    local song = Show.song(nil)
    local a = Show.mapping(Show.moment(song, 10), 8, 3)
    local b = Show.mapping(Show.moment(song, song.step + 10), 8, 3)
    T.equal(a, 1); T.equal(b, 2)
end)

T.test("un accessoire évite la pente et la place d'un autre", function()
    local pris = {}
    local function pente(x, y) return if x > 0 then x else 0 end
    local at = Site.spot({ x = 0, y = 0, z = 0 }, 0, 10, 6, 2, pente, pris)
    T.truthy(at.x < 0)
    local autre = Site.spot({ x = 0, y = 0, z = 0 }, 0, 10, 6, 2, pente, { at })
    T.truthy(math.abs(autre.y - at.y) >= 1.5 or math.abs(autre.x - at.x) >= 1.5)
    T.equal(Site.spot({ x = 0, y = 0, z = 0 }, 0, 10, 6, 2, function() return 9 end, {}), nil)
end)
