-- Le vrai script, du menu jusqu'à la teuf de Ksam : ce que les tests de chaque module ne voient pas.
local T = require("vise_test")
local Trip = require("teuf_trip")

local OBJ = "VISE::_CREATE_OBJECT_TRACKED"

local function monde()
    T.reset()
    T.fake("PLAYER::PLAYER_PED_ID", "h", 1)
    T.fake("ENTITY::DOES_ENTITY_EXIST", "b", true)
    T.fake("ENTITY::GET_ENTITY_COORDS", "v3", 100, 200, 31)
    T.fake("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD", "b", true)
    T.fake_out_buf("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD", 3, "f32", 30)
    T.fake("STREAMING::IS_MODEL_VALID", "b", true)
    T.fake("STREAMING::HAS_MODEL_LOADED", "b", true)
    T.fake(OBJ, "u32", 7)
    T.fake("VISE::_CREATE_PED_TRACKED", "u32", 8)
    T.fake("VISE::_CREATE_RESULT", "i32,h", 2, 55)
    T.fake("PED::IS_PED_USING_ANY_SCENARIO", "b", true)
    T.fake("VISE::_SET_TEXT_LABEL", "b", true)
    T.fake("HUD::_CREATE_LOCALIZED_TEXT", "u64", 5)
end

-- Ouvre le menu et valide la première ligne. Les quatre boutons sont lus dans l'ordre haut, bas, valider, retour.
local function premiere_ligne()
    T.fake("PAD::IS_CONTROL_PRESSED", "b", false)
    T.press("DELETE"); T.wait(300)
    T.fake_seq("PAD::IS_CONTROL_PRESSED", "b", { { false }, { false }, { true }, { false } })
    T.wait(300)
end

T.test("depuis le menu, l'histoire commence et F5 ne pose plus rien", function()
    monde()
    premiere_ligne()
    T.logged("Ton téléphone sonne")
    T.press("F5"); T.wait(500)
    T.logged("Suis l'histoire")
    T.assert_not_called(OBJ)
end)

T.test("« Y aller tout de suite » monte la teuf de Ksam et y dépose le joueur", function()
    premiere_ligne()
    T.fake("ENTITY::GET_ENTITY_COORDS", "v3", Trip.PLACE.x, Trip.PLACE.y + 60, 31)
    T.wait(45000)
    T.logged("1 grand mur")
    T.equal(T.call_count("VISE::_CREATE_PED_TRACKED"), 32) -- le monde est déjà là, avec le DJ et le gars des lumières
end)

T.test("remballer avec Fin arrête l'histoire sans rien laisser", function()
    T.press("END"); T.wait(1000)
    T.logged("L'équipe a remballé sans toi")
    T.truthy(T.call_count("ENTITY::DELETE_ENTITY") > 50)
    T.press("F5"); T.wait(1000)
    T.equal(T.log_count("Suis l'histoire"), 1)
    T.press("END"); T.wait(1000)
end)

T.test("sans nos modèles 3D, l'histoire se joue avec le petit mur du jeu", function()
    monde()
    T.fake_out_buf("MISC::GET_MODEL_DIMENSIONS", 2, "v3", -0.5, -0.5, 0)
    T.fake_out_buf("MISC::GET_MODEL_DIMENSIONS", 3, "v3", 0.5, 0.5, 2)
    local cales = T.log_count("Le groupe a calé")
    premiere_ligne()
    premiere_ligne()
    T.fake_seq("STREAMING::IS_MODEL_VALID", "b", { { false }, { true } }) -- la première question porte sur le mur de Ksam
    T.fake("ENTITY::GET_ENTITY_COORDS", "v3", Trip.PLACE.x, Trip.PLACE.y + 60, 31)
    T.wait(45000)
    T.logged(" caissons, ")
    local centre = T.calls(OBJ, "u64,v3")[1][2]
    T.fake("ENTITY::GET_ENTITY_COORDS", "v3", centre.x, centre.y, 31)
    T.wait(25000)
    T.equal(T.log_count("Le groupe a calé"), cales + 1)
    T.press("END"); T.wait(1000)
end)
