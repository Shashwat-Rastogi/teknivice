local T = require("vise_test")
local Show = require("teuf_show")
local Site = require("teuf_site")

-- 48 kicks à 100 ms : 16 forts, 16 sans basse, 16 forts
local function song()
    return Show.song({ bpm = 600, low = string.rep("9", 16) .. string.rep("0", 16) .. string.rep("9", 16),
        high = string.rep("5", 48), first = 1000, gaps = string.rep("-", 47) })
end

T.test("retrouve le kick en cours et sa phase", function()
    local m = Show.moment(song(), 1250)
    T.equal(m.index, 3); T.near(m.phase, 0.5, 0.001)
    T.equal(Show.moment(song(), 1000).index, 1)
end)

T.test("avant le premier kick et après le dernier, ça continue sans casser", function()
    T.equal(Show.moment(song(), 0).index, -9)
    local m = Show.moment(song(), 5700 + 250)
    T.equal(m.index, 50); T.near(m.phase, 0.5, 0.001)
    T.equal(Show.moment(Show.song(nil), 5000).calm, false)
end)

T.test("une pause sans basse calme les lumières, le retour du kick fait un drop", function()
    local s = song()
    T.equal(Show.moment(s, 1500).scene, "vague")
    T.equal(Show.moment(s, 1000 + 25 * 100).scene, "calme")
    T.equal(Show.moment(s, 1000 + 32 * 100).scene, "drop")
    T.equal(Show.strobe(Show.moment(s, 1000 + 25 * 100)), false)
    T.equal(Show.strobe(Show.moment(s, 1000 + 32 * 100)), true)
end)

T.test("toutes les scènes donnent des angles et des couleurs valables", function()
    local s, aim = song(), { on = false, pan = 0, tilt = 0, roll = 0, tint = 1 }
    local scenes = table.clone(Show.SCENES)
    table.insert(scenes, "calme"); table.insert(scenes, "drop")
    for _, scene in scenes do
        for ms = 1000, 5600, 37 do
            local m = Show.moment(s, ms)
            m.scene = scene
            for n = 1, 4 do
                Show.head(m, { group = "x", n = n, count = 4, side = 1 }, 3, aim)
                T.truthy(aim.tint >= 1 and aim.tint <= 3 and aim.tint % 1 == 0)
                T.truthy(aim.tilt > -1.2 and aim.tilt < 1.5 and aim.pan == aim.pan)
            end
            for _, shape in { "nappe", "tunnel" } do
                Show.laser(m, shape, 1, -1, 4, aim)
                T.truthy(aim.tint >= 1 and aim.tint <= 4 and math.abs(aim.tilt) < 0.3)
            end
        end
    end
end)

T.test("les murs regardent tous le centre de la piste", function()
    for _, p in Site.places() do
        if p.name ~= "portique" then
            -- 24 m devant chaque mur : le centre, à 24 m devant le mur principal
            T.near(p.ahead + 24 * math.cos(p.turn), 24, 0.001)
            T.near(p.side - 24 * math.sin(p.turn), 0, 0.001)
        end
    end
end)

T.test("un point du modèle suit son cap", function()
    local w = Site.world({ x = 10, y = 20, z = 5 }, 0, { 1, 2, 3 })
    T.near(w.x, 11); T.near(w.y, 22); T.near(w.z, 8)
    w = Site.world({ x = 0, y = 0, z = 0 }, math.pi / 2, { 1, 2, 0 })
    T.near(w.x, -2, 0.001); T.near(w.y, 1, 0.001)
end)
