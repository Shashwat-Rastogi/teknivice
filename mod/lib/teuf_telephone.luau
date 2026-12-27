--!strict
-- L'infoline : un contact dans le téléphone du jeu, qui appelle et qui écrit.
-- Si le téléphone ne répond pas, les mêmes phrases passent en messages à l'écran.

local T = require("teuf_textes").t

local Telephone = {}
Telephone.__index = Telephone

export type Ligne = { texte: string, duree: number } -- `duree` : secondes pour la lire

local SONNERIE = 20 -- secondes avant l'appel manqué
local DECROCHE = 0.6 -- secondes de blanc avant la première phrase

local charge, PhoneComms = pcall(require, "phone_comms")

-- `rappel` : le joueur appelle l'infoline lui-même.
function Telephone.new(say: (titre: string, texte: string) -> (), rappel: () -> ()): any
    local contact = nil
    if charge then
        local ok, c = pcall((PhoneComms :: any).contact, { id = "teuf_infoline", name = "Infoline", subtitle = "Ksam Ostranyt",
            color = { 255, 176, 0 }, on_call = rappel })
        contact = if ok then c else nil
    end
    if not contact then
        vise.log("teuf: pas de téléphone, l'infoline passe par les messages")
    end
    return setmetatable({ say = say, contact = contact }, Telephone)
end

-- Passe un appel. `sens` : « recu » ou « donne ». `manque` : le message laissé si personne ne décroche.
-- `fini` est appelé une fois, quoi qu'il arrive.
function Telephone:appel(sens: string, lignes: { Ligne }, manque: string?, fini: () -> ())
    local contact, termine = self.contact, false
    local function terminer()
        if not termine then
            termine = true
            fini()
        end
    end
    local dites, total = {}, DECROCHE
    for i, l in lignes do
        table.insert(dites, { text = T(l.texte), delay_ms = (if i == 1 then DECROCHE else lignes[i - 1].duree) * 1000 })
        total += l.duree
    end
    local function raccrocher() -- VISE laisse la ligne ouverte après la dernière phrase
        vise.timer.after(total * 1000, function()
            if not termine then
                pcall(contact.hangup, contact)
                terminer()
            end
        end)
    end
    if contact then
        local options = { timeout_ms = SONNERIE * 1000, lines = dites, missed_text = if manque then T(manque) else false,
            on_answer = raccrocher, on_hangup = terminer }
        local ok, parti = pcall(if sens == "recu" then contact.call_incoming else contact.start_call, contact, options)
        if ok and parti then
            return
        end
    end
    for _, l in lignes do
        self.say("Infoline", l.texte)
    end
    terminer()
end

function Telephone:ecrire(texte: string)
    if self.contact then
        local ok, parti = pcall(self.contact.send_text, self.contact, T(texte))
        if ok and parti then
            return
        end
    end
    self.say("Infoline", texte)
end

return Telephone
