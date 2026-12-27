--!strict
-- La conduite lumière : à partir des kicks d'un morceau et de l'heure, dit quoi faire à chaque lyre et chaque laser.
-- Aucune fonction du jeu ici, donc testable à part. Angles en radians : pan vers la gauche, tilt vers le haut.

local Show = {}

-- `gaps` : un caractère par écart entre deux kicks, en pas de 10 ms (voir outils/kicks.py). `duree` en ms.
export type Beats = { bpm: number, low: string, high: string, first: number, gaps: string, duree: number? }
export type Song = { beats: { number }, step: number, calm: { boolean }, drop: { number }, high: { number } }
export type Head = { group: string, n: number, count: number, side: number }
export type Aim = { on: boolean, pan: number, tilt: number, roll: number, tint: number }
export type Moment = {
    index: number, phase: number, pos: number, scene: string, calm: boolean, drop: boolean, kick: number, phrase: number,
    doux: boolean?, -- sans flash
}

local CALM_LEVEL, CALM_SPAN = 3, 4 -- basses sous 3/9 sur 4 temps : c'est une montée ou une pause
local DROP_AFTER, DROP_LENGTH = 8, 16 -- une pause d'au moins 8 temps donne un drop de 16 temps
local SCENE_BEATS = 32
local TAU = 2 * math.pi
local GAP_ZERO, GAP_STEP = 35, 10

Show.SCENES = { "vague", "flash", "croise", "chute", "chenillard", "ciel" }

local SILENCE: Song = { beats = {}, step = 60000 / 165, calm = {}, drop = {}, high = {} }

function Show.song(data: Beats?): Song
    if not data or #data.gaps < 1 then
        return SILENCE
    end
    local count = #data.gaps + 1
    local beats = table.create(count, data.first)
    for i = 2, count do
        beats[i] = beats[i - 1] + (string.byte(data.gaps, i - 1) - GAP_ZERO) * GAP_STEP
    end
    local calm, drop, high = table.create(count, false), table.create(count, 0), table.create(count, 0)
    local sum, quiet, left = 0, 0, 0
    for i = 1, count do
        local function low(k: number): number
            return if k >= 1 then tonumber(string.sub(data.low, k, k)) or 9 else 9
        end
        sum += low(i) - (if i > CALM_SPAN then low(i - CALM_SPAN) else 0)
        high[i] = tonumber(string.sub(data.high, i, i)) or 5
        -- le kick revient : la pause est finie tout de suite, sans attendre la moyenne
        calm[i] = sum / math.min(i, CALM_SPAN) < CALM_LEVEL and low(i) <= CALM_LEVEL + 1
        if calm[i] then
            quiet, left = quiet + 1, 0
        else
            if quiet >= DROP_AFTER then
                left = DROP_LENGTH
            end
            quiet = 0
        end
        drop[i] = left
        left = math.max(0, left - 1)
    end
    return { beats = beats, step = 60000 / data.bpm, calm = calm, drop = drop, high = high }
end

-- Le temps musical à `ms` millisecondes du début du morceau.
function Show.moment(song: Song, ms: number): Moment
    local beats = song.beats
    local index, phase
    if #beats == 0 or ms < beats[1] or ms >= beats[#beats] then
        local from = if #beats == 0 then 0 elseif ms < beats[1] then beats[1] else beats[#beats]
        local base = if #beats > 0 and ms >= beats[#beats] then #beats else 1
        local free = (ms - from) / song.step
        index, phase = base + math.floor(free), free - math.floor(free)
    else
        local lo, hi = 1, #beats
        while hi - lo > 1 do
            local mid = (lo + hi) // 2
            if beats[mid] <= ms then
                lo = mid
            else
                hi = mid
            end
        end
        index, phase = lo, (ms - beats[lo]) / math.max(1, beats[lo + 1] - beats[lo])
    end
    local calm = song.calm[index] or false
    local left = song.drop[index] or 0
    local block = (index - 1) // SCENE_BEATS
    local scene = if calm then "calme" elseif left > 0 then "drop" else Show.SCENES[block % #Show.SCENES + 1]
    return {
        index = index, phase = phase, pos = index - 1 + phase, scene = scene, calm = calm, drop = left > 0,
        kick = if calm then 0 else (1 - phase) ^ 2, phrase = (index - 1) // 16,
    }
end

-- Le même moment sans rien qui clignote : les scènes qui sautent deviennent une vague, et la lumière ne bat plus.
local DOUCES = { calme = true, vague = true, ciel = true }
function Show.sans_flash(m: Moment): Moment
    local out = table.clone(m)
    out.scene = if DOUCES[m.scene] then m.scene else "vague"
    out.drop, out.kick, out.doux = false, 0.5, true
    return out
end

local function spread(h: Head): number -- de -1 à 1 selon la place dans le groupe
    return if h.count > 1 then 2 * (h.n - 1) / (h.count - 1) - 1 else 0
end

local MOVES: { [string]: (m: Moment, h: Head, f: number) -> (boolean, number, number) } = {
    calme = function(m, h, f)
        return h.n % 2 == 1, 0.5 * math.sin(TAU * m.pos / 64 + h.n), 0.65 + 0.25 * math.sin(TAU * m.pos / 32 + h.n)
    end,
    drop = function(m, h, f)
        return m.phase < 0.7, -f * 0.9 + 0.25 * math.sin(TAU * m.pos / 2), -0.35 + 0.6 * (m.index % 2)
    end,
    vague = function(m, h, f)
        local a = (h.n - 1) / h.count
        return true, 0.6 * math.sin(TAU * (m.pos / 16 + a)), -0.2 + 0.3 * math.sin(TAU * (m.pos / 8 + a))
    end,
    flash = function(m, h, f)
        return (m.index + h.n) % 2 == 0 and m.phase < 0.6, -f * 0.8, 0.3 - 0.55 * ((m.index // 4) % 2)
    end,
    croise = function(m, h, f)
        local way = if h.n % 2 == 0 then 1 else -1
        return true, way * 0.6 * math.cos(TAU * m.pos / 8), -0.12 - 0.22 * math.abs(math.sin(TAU * m.pos / 16))
    end,
    chute = function(m, h, f)
        return m.phase < 0.85, -f * 0.5, 0.55 - 1.0 * math.sqrt(m.phase)
    end,
    chenillard = function(m, h, f)
        return (h.n + math.floor(m.pos * 2)) % 3 == 0, -f * 0.6, -0.15 + 0.1 * math.sin(TAU * m.pos / 4)
    end,
    ciel = function(m, h, f)
        return true, TAU * m.pos / 16 * (if h.n % 2 == 0 then 1 else -1), 1.05 + 0.2 * math.sin(TAU * m.pos / 16 + h.n)
    end,
}

-- Où pointe une lyre. `tints` = nombre de couleurs qu'elle peut prendre.
function Show.head(m: Moment, h: Head, tints: number, out: Aim): Aim
    local on, pan, tilt = MOVES[m.scene](m, h, spread(h))
    out.on, out.pan, out.tilt, out.roll = on, pan, tilt, 0
    local mix = if m.scene == "croise" or m.scene == "drop" then h.n else 0
    out.tint = (m.phrase + mix) % tints + 1
    return out
end

-- Un projecteur laser. `shape` : "nappe" ou "tunnel".
function Show.laser(m: Moment, shape: string, n: number, side: number, tints: number, out: Aim): Aim
    local pass = (m.index - 1) // SCENE_BEATS
    out.tint = ((m.index - 1) // 8 + n) % tints + 1
    out.pan = 0
    if shape == "tunnel" then
        out.on = m.calm or m.drop or pass % 2 == 1
        out.pan = 0.25 * math.sin(TAU * m.pos / 32)
        out.tilt = -0.02 + 0.08 * math.sin(TAU * m.pos / 16)
        out.roll = TAU * m.pos / (if m.calm then 64 else 16)
        return out
    end
    out.on = not m.calm and (m.drop or pass % 3 ~= 0) and not (m.scene == "flash" and (m.index + n) % 2 == 0)
    out.tilt = 0.02 + 0.12 * math.sin(TAU * m.pos / 8 + n)
    out.roll = side * 0.5 * math.sin(TAU * m.pos / 16)
    return out
end

-- Les stroboscopes : au drop, et sur les 4 derniers temps de chaque série de 32.
function Show.strobe(m: Moment): boolean
    local last = (m.index - 1) % SCENE_BEATS >= SCENE_BEATS - 4
    return not m.doux and not m.calm and (m.drop or last) and math.floor(m.phase * 4) % 2 == 0
end

-- Le mapping : les motifs vont par deux et se répondent d'un temps à l'autre. Une paire par bloc de 8 temps, une couleur
-- par bloc de 16. Il bat sur le kick, et respire dans les pauses. Sans flash : un motif par bloc, toujours allumé.
function Show.mapping(m: Moment, motifs: number, tints: number): (number, number, boolean)
    if m.doux then
        return (m.index - 1) // 8 % math.max(1, motifs) + 1, (m.index - 1) // 16 % tints + 1, true
    end
    local pair = (m.index - 1) // 8 % math.max(1, motifs // 2)
    local motif = math.min(motifs, pair * 2 + (m.index - 1) % 2 + 1)
    local on = if m.calm then math.floor(m.pos) % 4 < 2 elseif m.drop then math.floor(m.phase * 3) % 2 == 0 else m.phase < 0.85
    return motif, (m.index - 1) // 16 % tints + 1, on
end

-- Les PAR qui éclairent le mur : une couleur à la fois, qui change lentement.
function Show.par(m: Moment, tints: number): number
    return (m.index - 1) // SCENE_BEATS % tints + 1
end

-- L'anneau : une couleur par mesure, il bat sur le kick ; les rayons, un temps sur deux.
function Show.ring(m: Moment, tints: number): (number, boolean, boolean)
    if m.doux then
        return (m.index - 1) // 8 % tints + 1, true, false
    end
    return (m.index - 1) // 4 % tints + 1, m.calm or m.phase < 0.65, not m.calm and m.index % 2 == 0 and m.phase < 0.5
end

return Show
