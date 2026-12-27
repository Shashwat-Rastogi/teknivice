--!strict
-- Le mode partie, branché au jeu : sauvegarde, menu, affichage et messages. Les règles sont dans teuf_partie.
-- Sans partie commencée (mode libre), il ne reste que le déroulé : les moments de la soirée, sans argent ni soucis.

local Deroule = require("teuf_deroule")
local Ksam = require("teuf_ksam")
local ListMenu = require("list_menu_helpers")
local Partie = require("teuf_partie")
local WorldHelpers = require("world_helpers")

local Mode = {}
Mode.__index = Mode

local MOI = "moi" -- le joueur local ; en ligne, chacun aura le sien
local PAS = 1 -- secondes entre deux calculs
local SAUVER = 60 -- secondes entre deux sauvegardes hors teuf
local RECUL = { 0.55, 0.12, 0 } -- son bas, normal, à fond : part de la portée du mur
local BILAN = 14 -- secondes d'affichage
local TITRES = { remballe = "Teuf finie", saisie = "Saisie !", abandon = "T'es parti sans ranger" }
local MESSAGES = {
    alerte = "Des voisins ont appelé, une patrouille tourne",
    ultimatum = "La police est là : baisse le son ou remballe, vite",
    calme = "Ça se calme, la police s'éloigne",
}

-- `regler_heure` change l'heure du jeu.
function Mode.new(say: (title: string, body: string) -> (), regler_heure: ((heure: number) -> ())?): any
    local self = setmetatable({
        say = say, etat = Partie.lire(vise.storage.get("partie")), joue = vise.storage.get("joue") == true,
        attente = 0, depuis = 0, choix = {}, avant = nil, bilan = nil, bilan_reste = 0,
        regler_heure = regler_heure, temps = 0, rang = 0, pluie = false,
        mur_libre = if vise.storage.get("mur_libre") == "tekni" then "tekni" else "ksam",
    }, Mode)
    Ksam.tops = if vise.storage.get("tetes") == "t24n" then "t24n" else "tms4"
    self.joue = self.joue and self.etat ~= nil
    return self
end

function Mode:active(): boolean
    return self.joue
end

function Mode:sauver()
    if self.etat and not vise.storage.set("partie", self.etat.carriere) then
        vise.log("teuf: la partie n'a pas pu être enregistrée")
    end
    vise.storage.set("joue", self.joue)
end

-- Les derniers morceaux joués, pour que le DJ ne recommence pas pareil à la teuf suivante.
function Mode:recents(): { string }
    local lu, out = vise.storage.get("recents"), {}
    for _, titre in if type(lu) == "table" then lu else {} do
        if type(titre) == "string" then
            table.insert(out, titre)
        end
    end
    return out
end

-- La station de radio choisie la dernière fois, pour ceux qui n'ont pas mis leur musique.
function Mode:station(): number
    local n = vise.storage.get("station")
    return if type(n) == "number" then math.max(0, math.floor(n)) else 0
end

function Mode:retenir(son: any)
    if son.station then
        vise.storage.set("station", son.station)
    else
        vise.storage.set("recents", son.recents)
    end
end

-- Quelle installation poser : en partie, celle qu'on possède.
function Mode:installation(): "ksam" | "tekni"
    if self.joue then
        return if self.etat.carriere.mur == 1 then "ksam" else "tekni"
    end
    return self.mur_libre
end

-- Le moment de la soirée. En partie il suit le temps de la partie, sinon le temps depuis que le mur est monté.
function Mode:moment(): Deroule.Moment
    local s = self.joue and self.etat.soiree
    return (Deroule.moment((if s then s.temps else self.temps) / Partie.HEURE))
end

function Mode:souci(): Deroule.Souci?
    local s = self.joue and self.etat.soiree
    return if s then Deroule.souci(s.suivi.genre) else nil
end

-- Plus de courant : ni son ni lumière.
function Mode:coupure(): boolean
    local souci = self:souci()
    return souci ~= nil and souci.coupe == true
end

function Mode:annoncer(moment: Deroule.Moment)
    self.say(moment.nom, moment.message)
    if moment.heure and self.regler_heure then
        self.regler_heure(moment.heure)
    end
    self:secher()
end

function Mode:secher()
    if self.pluie then
        self.pluie = false
        WorldHelpers.reset_weather()
    end
end

-- Le mur qu'on possède, ou nil en mode libre.
function Mode:niveau(): number?
    return if self.joue then self.etat.carriere.mur else nil
end

function Mode:public(): number
    local s = self.joue and self.etat.soiree
    return if s then math.floor(s.public) else 0
end

-- De combien de mètres éloigner le son, selon le réglage de volume.
function Mode:recul(portee: number): number
    local s = self.joue and self.etat.soiree
    if self:coupure() then
        return portee * 1.1 -- hors de portée : silence
    end
    return math.max(if s then RECUL[s.force] else 0, self:moment().retenue) * portee
end

function Mode:poser(x: number, y: number, route: number?)
    ListMenu.close() -- ses lignes ne valent plus rien
    self.temps, self.rang = 0, 0
    if not self.joue then
        return
    end
    self.avant = self.etat
    self.etat = Partie.poser(self.etat, x, y, route, math.random(1, 2147483646))
    self.bilan, self.attente = nil, 0
    if self.etat.soiree.grille then
        self.say("Pose ta teuf", "Spot déjà grillé : moins de monde, et les voisins sont à cran")
    end
end

-- `fin` : « remballe », « saisie », « abandon », ou « annule ». Une soirée annulée, ou remballée avant que
-- le son parte, ne compte pas : on revient à l'état d'avant.
function Mode:finir(fin: string)
    self:secher()
    local s = self.joue and self.etat.soiree
    if not s then
        return
    elseif fin == "annule" or s.temps == 0 then
        self.etat = self.avant
        return
    end
    local etat, bilan = Partie.finir(self.etat, fin)
    if bilan then
        self.etat, self.bilan, self.bilan_reste = etat, bilan, BILAN
        self:sauver()
        vise.log(string.format("teuf: bilan %s, %.1f h, %d personnes, %+d galettes, +%.1f notoriété",
            bilan.fin, bilan.heures, bilan.sommet, bilan.gain, bilan.noto))
    end
end

-- `radio` : le mur passe la radio du jeu, on peut changer de station.
local function lignes(self: any, posee: boolean, radio: boolean): { { string } }
    local out = {}
    if posee then
        local souci = self:souci()
        if souci then
            table.insert(out, { souci.choix, "regler" })
        end
        if self.joue then
            table.insert(out, { "Baisser le son", "force1" })
            table.insert(out, { "Son normal", "force2" })
            table.insert(out, { "Son à fond", "force3" })
        end
        if radio then
            table.insert(out, { "Changer de station", "station" })
        end
        table.insert(out, { "Remballer", "remballer" })
        return out
    end
    if self.joue then
        table.insert(out, { "Poser le son ici", "poser" })
    else
        table.insert(out, { "Poser le mur Ksam ici", "poser_ksam" })
        table.insert(out, { "Poser le teknival ici", "poser_tekni" })
    end
    table.insert(out, { "Aller sur le grand terrain", "voyage" })
    if self.joue then
        table.insert(out, { "Acheter le mur suivant", "acheter" })
        table.insert(out, { if Ksam.tops == "t24n" then "Mettre les TMS4" else "Mettre les T24N", "tetes" })
        table.insert(out, { "Passer en mode libre", "libre" })
    else
        table.insert(out, { if Ksam.tops == "t24n" then "Mettre les TMS4" else "Mettre les T24N", "tetes" })
        table.insert(out, { if self.etat then "Reprendre ma partie" else "Commencer une partie", "partie" })
    end
    return out
end

-- Ouvre ou ferme le menu.
function Mode:menu(posee: boolean, radio: boolean?)
    if ListMenu.is_open() then
        ListMenu.close()
        return
    end
    self.choix = lignes(self, posee, radio == true)
    self.menu_posee = posee
    local textes = {}
    for _, l in self.choix do
        table.insert(textes, l[1])
    end
    local ouvert, raison = ListMenu.open(textes)
    if not ouvert then
        vise.log("teuf: menu impossible : " .. tostring(raison))
    end
end

function Mode:agir(genre: string, valeur: number?): boolean
    local etat, refus = Partie.agir(self.etat, { par = MOI, genre = genre, valeur = valeur })
    if refus then
        self.say("Pose ta teuf", refus)
        return false
    end
    self.etat = etat
    return true
end

-- Applique un choix du menu. Rend l'action que le script principal doit faire, s'il y en a une.
function Mode:choisir(choix: string): string?
    local force = tonumber(string.match(choix, "^force(%d)$"))
    if force then
        if self:agir("force", force) then
            self.say("Pose ta teuf", "Son : " .. Partie.FORCES[force].nom)
        end
    elseif choix == "regler" then
        local souci = self:souci()
        if self:agir("regler") and souci then
            self.say("Pose ta teuf", souci.regle)
        end
    elseif choix == "poser_ksam" or choix == "poser_tekni" then
        self.mur_libre = if choix == "poser_ksam" then "ksam" else "tekni"
        vise.storage.set("mur_libre", self.mur_libre)
        return "poser"
    elseif choix == "tetes" then
        Ksam.tops = if Ksam.tops == "t24n" then "tms4" else "t24n"
        vise.storage.set("tetes", Ksam.tops)
        self.say("Mur Ksam", if Ksam.tops == "t24n" then "Têtes T24N" else "Têtes TMS4")
    elseif choix == "acheter" then
        if self:agir("acheter") then
            self:sauver()
            self.say("Pose ta teuf", "Nouveau matos : " .. Partie.MURS[self.etat.carriere.mur].nom)
        end
    elseif choix == "partie" then
        self.etat, self.joue = self.etat or Partie.nouvelle(), true
        self:sauver()
        self.say("Pose ta teuf", "Ta partie : trouve un champ, loin des voisins")
    elseif choix == "libre" then
        self.joue = false
        self:sauver()
        self.say("Pose ta teuf", "Mode libre : tout le matos, pas de police")
    else
        return choix
    end
    return nil
end

function Mode:raconter(e: Partie.Evenement)
    if e.genre == "moment" then
        self:annoncer(self:moment())
        return
    end
    local souci = Deroule.souci(e.quoi)
    if not souci then
        self.say("Pose ta teuf", MESSAGES[e.genre])
        return
    end
    self.say("Pose ta teuf", if e.genre == "rate" then souci.rate else souci.alerte)
    if e.genre == "souci" and souci.meteo then
        self.pluie = true
        WorldHelpers.transition_weather(souci.meteo, 6, true)
    end
end

-- Mode libre : seulement les moments.
function Mode:avancer_libre(dt: number)
    self.temps += dt * (self:moment().libre or 1)
    local moment, rang = Deroule.moment(self.temps / Partie.HEURE)
    if rang ~= self.rang then
        self.rang = rang
        self:annoncer(moment)
    end
end

function Mode:avancer(sonne: boolean): string?
    local etat = self.etat
    if etat.soiree and not sonne then
        return nil -- le mur se monte encore, le temps ne compte pas
    end
    local suite, evenements = Partie.pas(etat, PAS)
    self.etat = suite
    self.depuis += PAS
    if not suite.soiree and self.depuis >= SAUVER and suite.carriere.chaleur ~= etat.carriere.chaleur then
        self.depuis = 0
        self:sauver()
    end
    for _, e in evenements do
        if e.genre == "saisie" then
            return "saisie"
        end
        self:raconter(e)
    end
    return nil
end

-- À chaque image. `sonne` : le mur est monté.
-- Rend « poser », « voyage », « remballer » ou « saisie » quand le script principal doit agir.
function Mode:tick(dt: number, sonne: boolean): string?
    self.bilan_reste = math.max(0, self.bilan_reste - dt)
    local evenement, ligne = ListMenu.update()
    if evenement == "picked" and ligne and self.choix[ligne] then
        local action = self:choisir(self.choix[ligne][2])
        if action then
            return action
        end
    end
    if not self.joue then
        if sonne then
            self:avancer_libre(dt)
        end
        return nil
    end
    self.attente += dt
    if self.attente < PAS then
        return nil
    end
    self.attente = math.min(self.attente - PAS, PAS)
    return self:avancer(sonne)
end

-- ---- affichage ----
local X, Y, LARGE, LIGNE = 40, 220, 380, 26

local function panneau(textes: { string }, rouge: boolean)
    vise.ui.draw_rect(X, Y, LARGE, #textes * LIGNE + 20, if rouge then 0.35 else 0.03, 0.03, 0.05, 0.72, 8)
    for i, texte in textes do
        local clair = if i == 1 then 1 else 0.82
        vise.ui.draw_text(X + 14, Y + 10 + (i - 1) * LIGNE, texte, clair, clair, clair, 1)
    end
end

function Mode:draw(posee: boolean)
    if not self.joue then
        return
    end
    local c, s, b = self.etat.carriere, self.etat.soiree, self.bilan
    if posee and s then
        local textes = {
            string.format("%s, %.1f h", self:moment().nom, s.temps / Partie.HEURE),
            string.format("Public : %d", s.public), string.format("Ambiance : %d %%", s.ambiance),
            string.format("Voisins et police : %d %%", c.chaleur), string.format("Dons : %d galettes", s.dons),
            "Son : " .. Partie.FORCES[s.force].nom,
        }
        if s.ultimatum then
            table.insert(textes, string.format("BAISSE LE SON : %d s", math.ceil(s.ultimatum)))
        end
        local souci = self:souci()
        if souci then
            table.insert(textes, string.format("Suppr : %s (%d s)", souci.choix, math.ceil(s.suivi.reste)))
        end
        panneau(textes, s.ultimatum ~= nil or souci ~= nil)
    elseif b and self.bilan_reste > 0 then
        panneau({
            TITRES[b.fin] or "Bilan", string.format("%d personnes au plus fort, %.1f h", b.sommet, b.heures),
            string.format("Dons : %d, essence : -%d", b.dons, b.essence), string.format("Casse : -%d, amende : -%d", b.frais, b.amende),
            string.format("Total : %+d galettes", b.gain), string.format("Notoriété : +%.1f", b.noto),
        }, b.fin == "saisie")
    elseif ListMenu.is_open() then
        local mur, refus = Partie.prochain_mur(c)
        panneau({
            "Ma partie", string.format("%d galettes, notoriété %.1f", c.galettes, c.noto),
            string.format("Police : %d %%", c.chaleur), string.format("%d teufs, record %d personnes", c.teufs, c.record),
            "Matos : " .. Partie.MURS[c.mur].nom,
            refus or (if mur then string.format("À vendre : %s, %d galettes", mur.nom, mur.prix) else ""),
        }, false)
    end
end

return Mode
