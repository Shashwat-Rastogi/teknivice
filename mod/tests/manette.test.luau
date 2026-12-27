local T = require("vise_test")
local ListMenu = require("list_menu_helpers")
local Mode = require("teuf_mode")
local Touches = require("teuf_touches")

local SECOUSSE = "PAD::SET_CONTROL_SHAKE"
local now = 0

local function regarder()
    now += 1
    Touches.tick(now)
end

local function vibrer()
    Touches.vibrer(vise.native.call, 100, 200)
end

local function monde()
    T.reset()
    T.fake("PLAYER::PLAYER_PED_ID", "h", 1)
    T.fake("ENTITY::DOES_ENTITY_EXIST", "b", true)
    T.fake("ENTITY::GET_ENTITY_COORDS", "v3", 100, 200, 31)
    T.fake("VISE::_SET_TEXT_LABEL", "b", true)
    T.fake("HUD::_CREATE_LOCALIZED_TEXT", "u64", 5)
end

T.test("les textes suivent ce que le joueur a en main", function()
    monde()
    regarder()
    T.equal(Touches.remplir("Menu : {menu}"), "Menu : Suppr")
    T.equal(Touches.remplir("{remballer}"), "Fin")
    T.pad_axis("LY", 0.9); T.wait(50); regarder()
    T.equal(Touches.remplir("Menu : {menu}"), "Menu : LB (L1) + croix droite")
    T.pad_axis("LY", 0); T.wait(50); regarder()
    T.equal(Touches.manette(), true) -- sticks lâchés, il a toujours la manette
    T.hold("W"); T.wait(50); regarder()
    T.equal(Touches.manette(), false)
    T.release("W")
end)

T.test("un stick qui dérive un peu ne compte pas", function()
    T.pad_axis("RX", 0.12); T.wait(50); regarder()
    T.equal(Touches.manette(), false)
    T.pad_axis("RX", 0)
end)

T.test("la manette vibre seulement si on la tient et si le réglage est mis", function()
    monde()
    vibrer()
    T.assert_not_called(SECOUSSE)
    T.pad_axis("LX", -1); T.wait(50); regarder()
    vibrer()
    T.assert_called(SECOUSSE, 1)
    local mode = Mode.new(function() end)
    mode.reglages:changer("vibrations")
    vibrer()
    T.assert_called(SECOUSSE, 1)
    mode.reglages:changer("vibrations")
    T.pad_axis("LX", 0)
end)

T.test("LB + croix droite ouvre le menu du vrai script, croix droite seule ne fait rien", function()
    monde()
    T.pad_press("DPAD_RIGHT"); T.wait(200)
    T.assert_not_called("HUD::_OPEN_LIST_MENU_AT_COORDS")
    T.pad_hold("LB"); T.wait(50)
    T.pad_press("DPAD_RIGHT"); T.wait(200)
    T.pad_release("LB")
    T.assert_called("HUD::_OPEN_LIST_MENU_AT_COORDS")
end)

local function decouvrir_la_manette()
    ListMenu.close()
    T.storage_seed("teuf", {})
    T.reload("teuf")
    monde()
end

T.test("l'astuce de la manette ne sort qu'une fois", function()
    decouvrir_la_manette()
    T.pad_axis("LY", 1); T.wait(2600)
    T.equal(T.log_count("Le menu à la manette : LB (L1) + croix droite"), 1)
    T.reload("teuf")
    monde()
    T.pad_axis("LY", 1); T.wait(2600)
    T.equal(T.log_count("Le menu à la manette"), 1) -- déjà dite
    T.pad_axis("LY", 0)
end)

T.test("pas d'astuce pour qui ouvre le menu tout seul", function()
    decouvrir_la_manette()
    local avant = T.log_count("Le menu à la manette")
    T.pad_hold("LB"); T.wait(50)
    T.pad_press("DPAD_RIGHT"); T.wait(2600)
    T.pad_release("LB")
    T.equal(T.log_count("Le menu à la manette"), avant)
end)
