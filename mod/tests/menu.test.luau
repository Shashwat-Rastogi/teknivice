local T = require("vise_test")
local Mode = require("teuf_mode")

local dits = {}
local mode = Mode.new(function(_, texte) table.insert(dits, texte) end)

T.test("sans partie, rien ne change", function()
    T.equal(mode:active(), false)
    T.equal(mode:niveau(), nil)
    T.truthy(mode:recul(300) > 0) -- pendant le calage, le son est retenu
    mode.temps = 300
    T.equal(mode:recul(300), 0)
    mode.temps = 0
    mode:poser(0, 0, 40)
    mode:finir("remballe")
    T.equal(mode.etat, nil)
end)

T.test("le menu commence une partie, règle le son et rend les actions du script", function()
    T.equal(mode:choisir("partie"), nil)
    T.equal(mode:niveau(), nil)
    T.equal(mode:installation(), "small")
    T.equal(mode:caissons(), 2)
    mode:choisir("acheter")
    T.truthy(string.find(dits[#dits], "notoriété"))
    T.equal(mode:choisir("poser"), "poser")
    mode:poser(0, 0, 160)
    mode:choisir("force1")
    local bas = mode:recul(300)
    mode:choisir("force3")
    T.truthy(bas > mode:recul(300))
end)

T.test("le mode libre garde la partie de côté", function()
    mode:finir("annule")
    mode:choisir("libre")
    T.equal(mode:niveau(), nil)
    mode:choisir("partie")
    T.equal(mode.etat.carriere.galettes, 100)
end)

T.test("un souci coupe le son et passe en premier dans le menu", function()
    mode:poser(0, 0, nil)
    mode.etat.soiree.temps = 200
    mode.etat.soiree.suivi = { graine = 1, prochain = 0, genre = "groupe", reste = 45 }
    T.equal(mode:coupure(), true)
    T.truthy(mode:recul(300) >= 300)
    mode:choisir("regler")
    T.equal(mode:coupure(), false)
    T.equal(dits[#dits], "Le groupe repart, le son aussi")
end)
