--!strict
-- Le DJ : choisit les morceaux selon le moment de la soirée et les enchaîne au kick, avec deux platines.
-- VISE ne change pas le volume d'un son en cours : pour le baisser, on l'éloigne vers le haut, ce qui l'étouffe aussi.

local Show = require("teuf_show")

local Son = {}
Son.__index = Son

export type Track = { file: string, title: string, genre: string }
export type Vec = { x: number, y: number, z: number }
export type Reach = { volume: number, near: number, far: number }
type Platine = { id: number, track: Track, song: Show.Song, debut: number, duree: number, bpm: number }

local DOSSIER = "teuf/"
local PHRASE = 32 -- temps : on enchaîne toujours au début d'une phrase
local JOUE, PRESSE = 150, 70 -- secondes jouées avant d'enchaîner ; moins si le moment de la soirée a changé
local MIX_LONG, MIX_COURT = 32, 4 -- temps de mélange : tempos accordés, ou trop éloignés pour tenir ensemble
local ACCORD = 0.008 -- écart de tempo qui reste calé pendant tout le mélange
local MAX_RATES, RETENTE = 4, 2
local MEMOIRE = 60 -- morceaux retenus d'une teuf à l'autre
local HASARD = 9 -- en bpm : à quel point le DJ s'écarte du tempo le plus proche

-- Le prochain morceau : du bon genre, parmi la moitié la moins entendue récemment, au tempo proche. `recents` : du plus vieux au plus neuf.
function Son.choisir(tracks: { Track }, bpms: { [string]: number }, genres: { string }, bpm: number?, recents: { string }, random: () -> number): Track?
    local choix = {}
    for _, t in tracks do
        if #genres == 0 or table.find(genres, t.genre) then
            table.insert(choix, { track = t, vu = table.find(recents, t.title) or 0, ordre = random() })
        end
    end
    table.sort(choix, function(a, b)
        return if a.vu ~= b.vu then a.vu < b.vu else a.ordre < b.ordre
    end)
    local meilleur, note = nil :: Track?, math.huge
    for i = 1, math.ceil(#choix / 2) do
        local t = choix[i].track
        local ecart = if bpm then math.abs((bpms[t.file] or bpm) - bpm) else 0
        local n = ecart + random() * HASARD
        if n < note then
            meilleur, note = t, n
        end
    end
    return meilleur
end

-- La mémoire du DJ, `titre` passé en dernier.
function Son.retenir(recents: { string }, titre: string): { string }
    local out = {}
    for _, r in recents do
        if r ~= titre then
            table.insert(out, r)
        end
    end
    table.insert(out, titre)
    while #out > MEMOIRE do
        table.remove(out, 1)
    end
    return out
end

function Son.accordes(a: number, b: number): boolean
    return math.abs(a - b) / math.max(a, b) <= ACCORD
end

-- L'heure (ms du morceau) du prochain début de phrase à partir de `ms`, ou nil s'il n'y en a plus.
function Son.phrase(song: Show.Song, ms: number): number?
    for i = 1, #song.beats, PHRASE do
        if song.beats[i] >= ms then
            return song.beats[i]
        end
    end
    return nil
end

-- De combien monter le son pour l'entendre à `gain` (0 à 1).
function Son.hauteur(gain: number, reach: Reach): number
    return math.min(reach.far * 1.1, reach.near * (1 / math.max(gain, 0.001) - 1))
end

-- `audio` : vise.audio ; `heure` : une horloge en secondes ; `dire(titre)` annonce le morceau.
function Son.new(o: {
    audio: any, heure: () -> number, tracks: { Track }, beats: { [string]: Show.Beats }, reach: Reach,
    recents: { string }, dire: (titre: string) -> (), random: () -> number,
}): any
    local bpms = {}
    for file, b in o.beats do
        bpms[file] = b.bpm
    end
    return setmetatable({
        o = o, bpms = bpms, recents = o.recents, actuel = nil :: Platine?, suivant = nil :: Platine?,
        pret = nil :: Track?, depart = 0, fondu = 0, rates = 0, attendre = 0,
    }, Son)
end

function Son:lancer(track: Track, at: Vec, lift: number): Platine?
    local o = self.o
    local id = o.audio.play_at(DOSSIER .. track.file, at.x, at.y, at.z + lift, o.reach)
    if not id then
        self.rates += 1
        self.attendre = o.heure() + RETENTE
        vise.log("teuf: morceau refusé : " .. track.file)
        if self.rates == MAX_RATES then
            o.dire("Le son ne sort pas")
        end
        return nil
    end
    self.rates = 0
    self.recents = Son.retenir(self.recents, track.title)
    o.dire(track.title)
    local b = o.beats[track.file]
    return {
        id = id, track = track, song = Show.song(b), debut = o.heure(),
        duree = (if b then b.duree or 0 else 0) / 1000, bpm = if b then b.bpm else 0,
    }
end

function Son:prochain(genres: { string }): Track?
    local a = self.actuel
    return Son.choisir(self.o.tracks, self.bpms, genres, if a then a.bpm else nil, self.recents, self.o.random)
end

-- Quand lancer le morceau suivant pour que son premier kick tombe sur un début de phrase. En secondes d'horloge.
function Son:preparer(genres: { string })
    local a = self.actuel :: Platine
    local passe = self.o.heure() - a.debut
    local joue = if table.find(genres, a.track.genre) or #genres == 0 then JOUE else PRESSE
    if passe < joue - 20 then
        return
    end
    local track = self:prochain(genres)
    if not track then
        return
    end
    local b = self.o.beats[track.file]
    local temps = if b and Son.accordes(a.bpm, b.bpm) then MIX_LONG else MIX_COURT
    local avance = if b and b.first then b.first else 0
    local coupe = Son.phrase(a.song, math.max(joue, passe + 1) * 1000 + avance)
    if not coupe then
        return -- plus de phrase : le suivant partira à la fin du morceau
    end
    self.pret = track
    self.depart = a.debut + (coupe - avance) / 1000
    self.fondu = temps * a.song.step / 1000
end

-- À chaque image. `recul` : mètres d'éloignement voulus par le réglage de volume.
function Son:tick(at: Vec, recul: number, genres: { string })
    local o, now = self.o, self.o.heure()
    if #o.tracks == 0 or self.rates >= MAX_RATES then
        return
    end
    local a = self.actuel
    if not a or not o.audio.playing(a.id) then
        self.actuel, self.suivant, self.pret = self.suivant, nil, nil
        if not self.actuel and now >= self.attendre then
            local track = self:prochain(genres)
            self.actuel = track and self:lancer(track, at, recul)
        end
        return
    end
    if not self.suivant then
        if not self.pret then
            self:preparer(genres)
        elseif now >= self.depart and now >= self.attendre then
            local track = self.pret
            self.pret = nil
            self.suivant = self:lancer(track, at, math.max(recul, Son.hauteur(0, o.reach)))
        end
    end
    local s, part = self.suivant, 0
    if s then
        part = math.clamp((now - s.debut) / math.max(0.1, self.fondu), 0, 1)
        o.audio.move(s.id, at.x, at.y, at.z + math.max(recul, Son.hauteur(math.sin(part * math.pi / 2), o.reach)))
        if part >= 1 then
            o.audio.stop(a.id)
            self.actuel, self.suivant = s, nil
            return
        end
    end
    o.audio.move(a.id, at.x, at.y, at.z + math.max(recul, Son.hauteur(math.cos(part * math.pi / 2), o.reach)))
end

-- Le morceau que suivent les lumières, et où il en est (ms). Pendant un mélange, elles changent à mi-chemin.
function Son:ecoute(): (Show.Song, number)
    local a, s, now = self.actuel, self.suivant, self.o.heure()
    if s and now - s.debut > self.fondu / 2 then
        a = s
    end
    if not a then
        return Show.song(nil), now * 1000
    end
    return a.song, (now - a.debut) * 1000
end

function Son:stop()
    for _, p in { self.actuel or false, self.suivant or false } do
        if p then
            self.o.audio.stop((p :: any).id)
        end
    end
    self.actuel, self.suivant, self.pret = nil, nil, nil
end

return Son
