--!strict
-- Clavier ou manette : ce qui ouvre le menu, comment l'écrire à l'écran, et les vibrations.
-- À la manette, un seul raccourci : il ouvre le menu, où tout se trouve. Les boutons d'action et le téléphone sont ceux du jeu.
-- Déjà pris par d'autres mods : View + Menu (VODKA), LB + haut ou bas (Vicewaves), RB + droite (ViceMenu).

local T = require("teuf_textes").t

local Touches = {}

Touches.vibrations = true -- réglage du menu

local CLAVIER = { poser = "F5", remballer = "END", voyage = "HOME", menu = "DELETE" }
local TENIR, APPUYER = "LB", "DPAD_RIGHT"
local STICKS = { "LX", "LY", "RX", "RY" }
local BOUGE = 0.3 -- en dessous, c'est un stick qui dérive
local AU_CLAVIER = { "W", "A", "S", "D", "Z", "Q", "SPACE", "ENTER", "UP", "DOWN" } -- on joue au clavier si l'une est enfoncée
local TOUS_LES = 0.2 -- secondes entre deux coups d'œil

local manette, prochain = false, 0

local function branchee(): boolean
    return vise.input.pad_connected() == true
end

local function menu_manette(): boolean
    return branchee() and vise.input.pad_is_down(TENIR) and vise.input.pad_just_pressed(APPUYER)
end

-- Vrai l'image où le joueur demande cette action : poser, remballer, voyage ou menu.
function Touches.demande(action: string): boolean
    if vise.input.just_pressed((CLAVIER :: any)[action]) then
        manette = false
        return true
    elseif action == "menu" and menu_manette() then
        manette = true
        return true
    end
    return false
end

-- À chaque image : retient ce que le joueur a en main. Le clavier passe devant, car VODKA le fait passer pour une manette.
function Touches.tick(now: number)
    if now < prochain then
        return
    end
    prochain = now + TOUS_LES
    if not branchee() then
        manette = false
        return
    end
    for _, touche in AU_CLAVIER do
        if vise.input.is_down(touche) then
            manette = false
            return
        end
    end
    for _, axe in STICKS do
        if math.abs(tonumber(vise.input.pad_axis(axe)) or 0) > BOUGE then
            manette = true
            return
        end
    end
end

function Touches.manette(): boolean
    return manette
end

-- Remplace {menu} et {remballer} par la touche à presser, selon ce que le joueur a en main.
function Touches.remplir(texte: string): string
    return (string.gsub(texte, "{(%a+)}", function(action)
        if manette then
            return T("LB (L1) + croix droite")
        end
        return if action == "remballer" then T("Fin") else T("Suppr")
    end))
end

-- `duree` en millisecondes, `force` de 0 à 255. Rien au clavier : la manette posée sur la table ne doit pas trembler.
function Touches.vibrer(call: (name: string, sig: string, ...any) -> ...any, duree: number, force: number)
    if manette and Touches.vibrations then
        call("PAD::SET_CONTROL_SHAKE", "i32,i32,i32->", 0, duree, force)
    end
end

return Touches
