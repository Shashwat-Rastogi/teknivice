local T = require("vise_test")
local Mode = require("teuf_mode")
local Models = require("teuf_modeles")
local Reglages = require("teuf_reglages")
local Rig = require("teuf_rig")
local Show = require("teuf_show")
local Textes = require("teuf_textes")

-- un morceau de 200 temps, avec une pause puis un drop
local function song()
    return Show.song({ bpm = 180, low = string.rep("9", 64) .. string.rep("0", 32) .. string.rep("9", 104),
        high = string.rep("5", 200), first = 0, gaps = string.rep("D", 199) })
end

T.test("chaque réglage fait le tour de ses choix et revient", function()
    local r = Reglages.new()
    for _, ligne in r:lignes() do
        local cle = string.sub(ligne[2], 7)
        local depart, tours = r:valeur(cle), 0
        repeat
            r:changer(cle); tours += 1
        until r:valeur(cle) == depart or tours > 9
        T.truthy(tours >= 2 and tours <= (if cle == "langue" then 9 else 3), cle)
    end
end)

T.test("les réglages sont retenus, et une valeur abîmée est ignorée", function()
    local r = Reglages.new()
    r:changer("flashs")
    T.equal(Reglages.new():valeur("flashs"), false)
    vise.storage.set("reglages", { flashs = 12, monde = "x", lumieres = 1.5, volume = 1 })
    r = Reglages.new()
    T.equal(r:valeur("flashs"), true); T.equal(r:valeur("monde"), 1); T.equal(r:valeur("lumieres"), 1)
    T.truthy(r:valeur("volume") > 0)
    vise.storage.set("reglages", nil)
end)

T.test("changer la langue traduit tout de suite, et une phrase inconnue reste en français", function()
    local r = Reglages.new()
    r:changer("langue")
    T.equal(Textes.t("Remballer"), "Pack up")
    T.equal(Textes.t("phrase jamais traduite"), "phrase jamais traduite")
    for _, attendu in { "Smonta", "Recoger todo", "Abbauen", "Inpakken", "Arrumar", "Spakuj się", "Sbalit", "Remballer" } do
        r:changer("langue")
        T.equal(Textes.t("Remballer"), attendu)
    end
end)

T.test("sans flash, rien ne change plus de trois fois par seconde", function()
    local vus = {}
    local rig = Rig.new(function(nom, _, h, on)
        if nom == "ENTITY::SET_ENTITY_VISIBLE" then vus[h] = (vus[h] or 0) + 1 end
        return nil
    end, Models.rgb, Models.led_tints)
    local n = 0
    local function item() n += 1; return rig:item("h" .. n) end
    for i = 1, 4 do
        local slot = rig:fixture("head", { group = "x", n = i, count = 4, side = 1 }, 0)
        for tint = 1, 2 do n += 1; slot(tint)("h" .. n) end
        slot = rig:fixture("laser", { group = "laser", n = i, count = 1, side = 1 }, 0, "nappe")
        for tint = 1, 2 do n += 1; slot(tint)("h" .. n) end
    end
    for i = 1, 8 do rig.maps[i] = { item(), item(), item() } end
    for i = 1, #Models.led_tints do rig.ring[i], rig.rays[i], rig.pars[i] = item(), item(), item() end
    rig.strobe = item()
    vus = {}
    local s, secondes = song(), 60
    for ms = 0, secondes * 1000, 40 do
        rig:tick(s, ms, false, 1)
        if ms % 2000 == 0 then T.wait(20) end
    end
    T.equal(vus["h" .. n], nil) -- le stroboscope n'a jamais servi
    for h, fois in vus do
        T.truthy(fois / 2 / secondes < 1, h .. " : " .. fois)
    end
end)

T.test("la force des lumières multiplie ce qui éclaire", function()
    local rig = Rig.new(function() return nil end, Models.rgb, Models.led_tints)
    table.insert(rig.washes, { x = 0, y = 0, z = 0 })
    local jetee = 0
    rig.light = function(_, _, _, _, power) jetee = power end
    local function mesure(force)
        rig.force = force
        rig:tick(song(), 10, true, 1)
        return jetee
    end
    T.near(mesure(2), mesure(1) * 2, 0.01)
end)

T.test("les réglages s'ouvrent depuis le menu, changent et reviennent", function()
    T.reset()
    T.fake("VISE::_SET_TEXT_LABEL", "b", true)
    T.fake("HUD::_CREATE_LOCALIZED_TEXT", "u64", 5)
    local mode = Mode.new(function() end)
    mode:menu(false, false)
    T.truthy(table.find(mode:rangs(), "reglages"))
    mode:choisir("reglages")
    T.equal(mode:rangs()[1], "regle_flashs")
    local avant = mode.choix[1][1]
    mode:choisir("regle_flashs")
    T.truthy(mode.choix[1][1] ~= avant)
    mode:choisir("regle_flashs")
    mode:choisir("retour")
    T.truthy(table.find(mode:rangs(), "poser_ksam"))
end)

T.test("le volume du joueur s'ajoute à celui de la teuf", function()
    local mode = Mode.new(function() end)
    mode.temps = 300
    T.equal(mode:recul(100), 0)
    mode.reglages:changer("volume") -- fort, puis bas
    T.near(mode:recul(100), 35, 0.01)
    mode.reglages:changer("volume"); mode.reglages:changer("volume")
end)
