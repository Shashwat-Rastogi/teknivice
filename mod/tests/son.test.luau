local T = require("vise_test")
local Son = require("teuf_son")

local REACH = { volume = 1, near = 10, far = 200 }
local AT = { x = 0, y = 0, z = 0 }
local tours = 0

-- Un kick toutes les 400 ms (150 bpm), le premier à 200 ms, 220 secondes.
local function beats(bpm: number)
    local gaps = math.floor(6000 / bpm + 0.5)
    local n = math.floor(220000 / (gaps * 10))
    return { bpm = bpm, first = 200, gaps = string.rep(string.char(35 + gaps), n), low = string.rep("9", n + 1), high = string.rep("5", n + 1), duree = 221000 }
end

local function studio(tracks, bpms, recents)
    local s = { now = 0, sons = {}, dits = {}, refuse = false }
    local audio = {
        play_at = function(path, x, y, z)
            if s.refuse then return nil end
            table.insert(s.sons, { path = path, z = z, debut = s.now, joue = true })
            return #s.sons
        end,
        move = function(id, x, y, z) s.sons[id].z = z return true end,
        stop = function(id) s.sons[id].joue = false return true end,
        playing = function(id) return s.sons[id].joue and s.now - s.sons[id].debut < 221 end,
    }
    local b = {}
    for i, t in tracks do b[t.file] = beats(bpms[i]) end
    s.dj = Son.new({ audio = audio, heure = function() return s.now end, tracks = tracks, beats = b, reach = REACH,
        recents = recents or {}, dire = function(t) table.insert(s.dits, t) end, random = function() return 0.5 end })
    s.avance = function(secondes, genres, pas)
        local fin = s.now + secondes
        while s.now < fin do
            s.now += pas or 0.1
            s.dj:tick(AT, 0, genres)
            tours += 1
            if tours % 100 == 0 then T.wait(20) end -- le banc d'essai limite le travail par image
        end
    end
    return s
end

local function piste(n, genre) return { file = "f" .. n, title = "t" .. n, genre = genre } end

T.test("choisit le genre du moment, au tempo le plus proche", function()
    local pistes = { piste(1, "acid"), piste(2, "acid"), piste(3, "tekno"), piste(4, "acid"), piste(5, "acid") }
    local bpms = { f1 = 150, f2 = 170, f3 = 160, f4 = 150, f5 = 190 }
    local t = Son.choisir(pistes, bpms, { "tekno" }, 150, {}, function() return 0.5 end)
    T.equal(t.title, "t3")
    T.truthy(Son.choisir(pistes, bpms, { "inconnu" }, 150, {}, math.random) == nil)
end)

T.test("ne rejoue pas ce qu'on vient d'entendre", function()
    local recents = {}
    local vus = {}
    local pistes = {}
    for i = 1, 66 do table.insert(pistes, piste(i, "tribe")) end
    for _ = 1, 30 do
        local t = Son.choisir(pistes, {}, {}, nil, recents, math.random)
        T.truthy(vus[t.title] == nil, t.title)
        vus[t.title] = true
        recents = Son.retenir(recents, t.title)
    end
end)

T.test("la mémoire ne garde qu'une fois chaque titre et reste courte", function()
    local r = {}
    for i = 1, 100 do r = Son.retenir(r, "t" .. i) end
    T.equal(#r, 60)
    r = Son.retenir(r, "t70")
    T.equal(#r, 60); T.equal(r[60], "t70")
end)

T.test("enchaîne au kick, en début de phrase, avec un fondu quand les tempos s'accordent", function()
    local s = studio({ piste(1, "acid"), piste(2, "acid") }, { 150, 150 })
    s.avance(140, { "acid" })
    T.equal(#s.sons, 1)
    s.avance(30, { "acid" }, 0.02)
    T.equal(#s.sons, 2)
    -- le premier kick du nouveau tombe sur un début de phrase de l'ancien
    local ecart = (s.sons[2].debut - s.sons[1].debut) / (32 * 0.4)
    T.near(ecart, math.floor(ecart + 0.5), 0.005)
    T.equal(s.sons[1].joue, false) -- le fondu est fini, l'ancien est coupé
    T.near(s.sons[2].z, 0, 0.01)
    T.equal(s.dits[2], s.dj.actuel.track.title)
end)

T.test("pendant le mélange, l'un monte et l'autre descend", function()
    local s = studio({ piste(1, "acid"), piste(2, "acid") }, { 150, 150 })
    s.avance(150, { "acid" })
    while #s.sons < 2 do s.avance(0.1, { "acid" }) end
    s.avance(1, { "acid" })
    T.truthy(s.sons[2].z > s.sons[1].z)
    s.avance(9, { "acid" })
    T.truthy(s.sons[1].joue and s.sons[1].z > s.sons[2].z)
end)

T.test("quand la soirée change de moment, le DJ enchaîne plus tôt", function()
    local s = studio({ piste(1, "tribe"), piste(2, "acid") }, { 150, 170 })
    s.avance(30, { "tribe" })
    s.avance(65, { "acid" })
    T.equal(#s.sons, 2)
    T.equal(s.dj.actuel.track.genre, "acid")
end)

T.test("un son refusé est retenté, puis le DJ lâche l'affaire et le dit une fois", function()
    local s = studio({ piste(1, "acid") }, { 150 })
    s.refuse = true
    s.avance(30, { "acid" })
    T.equal(#s.dits, 1); T.equal(s.dits[1], "Le son ne sort pas")
end)

T.test("Fin coupe les deux platines", function()
    local s = studio({ piste(1, "acid"), piste(2, "acid") }, { 150, 150 })
    s.avance(150, { "acid" })
    while #s.sons < 2 do s.avance(0.1, { "acid" }) end
    s.dj:stop()
    T.equal(s.sons[1].joue, false); T.equal(s.sons[2].joue, false)
end)
