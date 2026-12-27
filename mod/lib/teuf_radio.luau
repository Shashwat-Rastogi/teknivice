--!strict
-- Sans musique à soi, le mur passe la radio de GTA : un poste invisible, caché dans le mur, branché sur une station du jeu.
-- S'utilise comme le DJ (teuf_son) : tick, ecoute, stop. Les lumières tournent alors à leur propre tempo.

local Show = require("teuf_show")

local Radio = {}
Radio.__index = Radio

type Vec = { x: number, y: number, z: number }
type Call = (name: string, sig: string, ...any) -> ...any

Radio.POSTE = "prop_am_excon_boombox_01a"
local PAUSE = 0.5 -- secondes entre deux réglages du poste

-- `station` : le rang de la station choisie la dernière fois.
function Radio.new(o: { call: Call, heure: () -> number, reach: { near: number, far: number }, station: number }): any
    return setmetatable({ o = o, station = o.station, poste = nil :: string?, debut = o.heure(), suite = 0, allume = false, recents = {} }, Radio)
end

-- À quel volume (0 à 1) pour l'effet d'un mur éloigné de `recul` mètres.
function Radio.volume(recul: number, reach: { near: number, far: number }): number
    return if recul >= reach.far then 0 else reach.near / (reach.near + math.max(0, recul))
end

function Radio:brancher(h: string)
    self.poste, self.allume, self.suite = h, false, 0
end

function Radio:regler()
    local call = self.o.call
    local combien = call("AUDIO::GET_NUM_UNLOCKED_RADIO_STATIONS", "->i32")
    if type(combien) ~= "number" or combien < 1 then
        return
    end
    self.station %= combien
    local nom = call("AUDIO::GET_RADIO_STATION_NAME", "i32->u32", self.station)
    call("AUDIO::_SET_ENTITY_AUDIO_EMITTER_ENABLED", "h,b->", self.poste, true)
    call("AUDIO::_TURN_ENTITY_RADIO_ON", "h,b->", self.poste, true)
    if type(nom) == "number" and nom ~= 0 then
        call("AUDIO::_CHANGE_ENTITY_RADIO_STATION", "h,u32,b,b->b", self.poste, nom, true, false)
    end
    self.allume = true
end

function Radio:suivante(): number
    self.station += 1
    self.allume, self.suite = false, 0
    return self.station
end

function Radio:tick(_at: Vec, recul: number, _genres: { string })
    local now = self.o.heure()
    if not self.poste or now < self.suite then
        return
    end
    self.suite = now + PAUSE
    if not self.allume then
        self:regler()
    end
    self.o.call("AUDIO::_SET_ENTITY_RADIO_VOLUME", "h,f32,b->b", self.poste, Radio.volume(recul, self.o.reach), true)
end

function Radio:ecoute(): (Show.Song, number)
    return Show.song(nil), (self.o.heure() - self.debut) * 1000
end

function Radio:stop()
    if self.poste then
        self.o.call("AUDIO::_TURN_ENTITY_RADIO_OFF", "h->", self.poste)
        self.poste = nil
    end
end

return Radio
