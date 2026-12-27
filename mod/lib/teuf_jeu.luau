--!strict
-- Les appels au jeu dont tout le mod se sert : le journal, les messages, les objets et les modèles.

local Plan = require("teuf_plan")
local T = require("teuf_textes").t
local Touches = require("teuf_touches")

local Jeu = {}

function Jeu.log(text: string)
    vise.log("teuf: " .. text)
end

-- Appelle une fonction du jeu. Si elle échoue, rend nil et le dit une seule fois dans le journal.
local failed: { [string]: boolean } = {}
function Jeu.call(name: string, sig: string, ...: any): ...any
    local r = table.pack(pcall(vise.native.call, name, sig, ...))
    if not r[1] then
        if not failed[name] then
            failed[name] = true
            Jeu.log(name .. " a échoué : " .. tostring(r[2]))
        end
        return nil
    end
    return table.unpack(r, 2, r.n)
end

-- Une alerte dans la manette : quelque chose demande une réaction.
function Jeu.alerter()
    Touches.vibrer(Jeu.call, 350, 180)
end

-- Un message à l'écran, dans la langue choisie, avec les touches de ce que le joueur a en main.
function Jeu.say(title: string, body: string)
    title, body = T(title), Touches.remplir(T(body))
    Jeu.log(title .. " - " .. body)
    if vise.gameui and vise.gameui.available() then
        pcall(vise.gameui.notice, "toast", title, body, nil, 5)
    end
end

function Jeu.exists(h: string): boolean
    return Jeu.call("ENTITY::DOES_ENTITY_EXIST", "h->b", h) == true
end

function Jeu.coords(h: string): Plan.Vec?
    local x, y, z = Jeu.call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
    return if type(x) == "number" then { x = x, y = y, z = z } else nil
end

-- Le personnage du joueur et sa position, ou rien pendant un chargement.
function Jeu.joueur(): (string?, Plan.Vec?)
    local ped = Jeu.call("PLAYER::PLAYER_PED_ID", "->h")
    local at = ped and vise.native.handle_valid(ped) and Jeu.coords(ped)
    if not at then
        return nil, nil
    end
    return ped, at
end

function Jeu.en_voiture(ped: string): boolean
    return Jeu.call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, false, false, false) == true
end

function Jeu.delete_entity(h: string)
    if Jeu.exists(h) then
        Jeu.call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
        local b = buffer.create(16)
        buffer.writestring(b, 0, h, 16)
        Jeu.call("ENTITY::DELETE_ENTITY", "buf->", b)
    end
end

function Jeu.loaded(hash: string): boolean
    return Jeu.call("STREAMING::HAS_MODEL_LOADED", "u64->b", hash) == true
end

function Jeu.valid(hash: string): boolean
    return Jeu.call("STREAMING::IS_MODEL_VALID", "u64->b", hash) == true
end

function Jeu.model_dims(hash: string): Plan.Dims
    local lo, hi = buffer.create(32), buffer.create(32)
    Jeu.call("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", hash, lo, hi)
    local function vec(b: buffer): Plan.Vec
        return { x = buffer.readf32(b, 0), y = buffer.readf32(b, 4), z = buffer.readf32(b, 8) }
    end
    local dims = Plan.dims(vec(lo), vec(hi))
    if dims then
        Jeu.log(string.format("caisson de %.2f x %.2f x %.2f m, bas à %.2f", dims.w, dims.d, dims.h, dims.bottom))
        return dims
    end
    Jeu.log("taille du caisson inconnue, valeurs par défaut")
    return { w = 1.2, d = 0.9, h = 1.2, bottom = 0, cx = 0 }
end

return Jeu
