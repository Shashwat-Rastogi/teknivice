local T = require("vise_test")
local Radio = require("teuf_radio")

local REACH = { volume = 1, near = 10, far = 200 }
local AT = { x = 0, y = 0, z = 0 }

-- Un faux jeu qui note ce qu'on lui demande.
local function poste(stations: number)
    local p = { now = 0, appels = {}, volume = nil, station = nil }
    p.radio = Radio.new({ reach = REACH, station = 0, heure = function() return p.now end, call = function(nom, _, a, b)
        p.appels[nom] = (p.appels[nom] or 0) + 1
        if nom == "AUDIO::GET_NUM_UNLOCKED_RADIO_STATIONS" then return stations end
        if nom == "AUDIO::GET_RADIO_STATION_NAME" then return 100 + a end
        if nom == "AUDIO::_CHANGE_ENTITY_RADIO_STATION" then p.station = b end
        if nom == "AUDIO::_SET_ENTITY_RADIO_VOLUME" then p.volume = b end
        return nil
    end })
    p.avance = function(secondes, recul)
        p.now += secondes
        p.radio:tick(AT, recul or 0, {})
    end
    return p
end

T.test("le volume baisse avec la distance et se coupe au loin", function()
    T.equal(Radio.volume(0, REACH), 1)
    T.truthy(Radio.volume(50, REACH) < Radio.volume(10, REACH))
    T.equal(Radio.volume(200, REACH), 0)
end)

T.test("attend que le poste soit posé, puis l'allume une seule fois", function()
    local p = poste(5)
    p.avance(1)
    T.equal(next(p.appels), nil)
    p.radio:brancher("h1")
    for _ = 1, 10 do p.avance(1) end
    T.equal(p.appels["AUDIO::_TURN_ENTITY_RADIO_ON"], 1)
    T.equal(p.station, 100); T.equal(p.volume, 1)
end)

T.test("change de station et revient à la première après la dernière", function()
    local p = poste(3)
    p.radio:brancher("h1")
    p.avance(1)
    for _, voulue in { 101, 102, 100 } do
        p.radio:suivante()
        p.avance(1)
        T.equal(p.station, voulue)
    end
end)

T.test("sans station débloquée, réessaie sans casser", function()
    local p = poste(0)
    p.radio:brancher("h1")
    p.avance(1); p.avance(1)
    T.equal(p.appels["AUDIO::_TURN_ENTITY_RADIO_ON"], nil)
    T.equal(p.appels["AUDIO::GET_NUM_UNLOCKED_RADIO_STATIONS"], 2)
end)

T.test("s'éteint une fois, et les lumières ont toujours un tempo", function()
    local p = poste(3)
    p.radio:brancher("h1")
    p.avance(1)
    local song, ms = p.radio:ecoute()
    T.truthy(song ~= nil); T.equal(ms, 1000)
    p.radio:stop(); p.radio:stop()
    T.equal(p.appels["AUDIO::_TURN_ENTITY_RADIO_OFF"], 1)
end)
