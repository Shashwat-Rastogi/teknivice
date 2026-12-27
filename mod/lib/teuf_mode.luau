--!strict
-- Le mode partie, branché au jeu : sauvegarde, menu, affichage et messages. Les règles sont dans teuf_partie.
-- Sans partie commencée (mode libre), il ne reste que le déroulé : les moments de la soirée, sans argent ni soucis.

local Deroule = require("teuf_deroule")
local Jeu = require("teuf_jeu")
local Ksam = require("teuf_ksam")
local ListMenu = require("list_menu_helpers")
local Partie = require("teuf_partie")
local Reglages = require("teuf_reglages")
local T = require("teuf_textes").t
local Touches = require("teuf_touches")
local WorldHelpers = require("world_helpers")

local Mode = {}
Mode.__index = Mode

local MOI = "moi" -- le joueur local ; en ligne, chacun aura le sien
local PAS = 1 -- secondes entre deux calculs
local SAUVER = 60 -- secondes entre deux sauvegardes hors teuf
local RECUL = { 0.55, 0.12, 0 } -- son bas, normal, à fond : part de la portée du mur
local BILAN = 14 -- secondes d'affichage
local TITRES = { remballe = "Teuf finie", coupee = "La police a coupé la teuf", abandon = "T'es parti sans ranger" }
local MESSAGES = {
    voisin = "Un voisin est venu râler : ça s'entend jusque chez lui",
    patrouille = "Une patrouille passe au ralenti, tous phares allumés",
    ordre = "La police est là : baisse le son ou remballe, vite",
    calme = "Ça se calme, la police s'éloigne",
}

-- Pendant l'histoire, c'est elle qui décide de tout, pas la partie : le moment, une coupure de courant, l'éloignement du son.
export type Scene = { moment: Deroule.Moment, coupe: boolean, recul: number }

-- `regler_heure` change l'heure du jeu.
function Mode.new(say: (title: string, body: string) -> (), regler_heure: ((heure: number) -> ())?): any
    local self = setmetatable({
        say = say, etat = Partie.lire(vise.storage.get("partie")), joue = vise.storage.get("joue") == true,
        attente = 0, depuis = 0, choix = {}, avant = nil, bilan = nil, bilan_reste = 0,
        regler_heure = regler_heure, temps = 0, rang = 0, pluie = false,
        reglages = Reglages.new(), scene = nil :: Scene?, histoire = nil :: any,
        menu_posee = false, menu_radio = false,
        mur_libre = if vise.storage.get("mur_libre") == "tekni" then "tekni" else "ksam",
    }, Mode)
    local tetes = vise.storage.get("tetes") -- « t24n » : l'ancien nom des Double 12
    Ksam.tops = if tetes == "double12" or tetes == "t24n" then "double12" else "turbine4"
    self.joue = self.joue and self.etat ~= nil
    return self
end

function Mode:active(): boolean
    return self.joue and not self.scene
end

-- La soirée de la partie en cours, s'il y en a une.
function Mode:soiree(): Partie.Soiree?
    return if self:active() then self.etat.soiree else nil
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

-- Quelle installation poser : dans l'histoire celle de Ksam, en partie celle qu'on possède.
function Mode:installation(): "small" | "ksam" | "tekni"
    if self.scene then
        return "ksam"
    elseif self.joue then
        return if Partie.MURS[self.etat.carriere.mur].tekni then "tekni" else "small"
    end
    return self.mur_libre
end

-- Combien de caissons au plus pour un petit mur, ou nil s'il n'y a pas de limite.
function Mode:caissons(): number?
    return if self:active() then Partie.MURS[self.etat.carriere.mur].caissons else nil
end

-- Le moment de la soirée. En partie il suit le temps de la partie, sinon le temps depuis que le mur est monté.
function Mode:moment(): Deroule.Moment
    if self.scene then
        return self.scene.moment
    end
    local s = self:soiree()
    return (Deroule.moment((if s then s.temps else self.temps) / Partie.HEURE))
end

function Mode:souci(): Deroule.Souci?
    local s = self:soiree()
    return if s then Deroule.souci(s.suivi.genre) else nil
end

-- Plus de courant : ni son ni lumière.
function Mode:coupure(): boolean
    if self.scene then
        return self.scene.coupe
    end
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

-- La taille du teknival qu'on possède, ou nil pour l'avoir en entier.
function Mode:niveau(): number?
    return if self:active() then Partie.MURS[self.etat.carriere.mur].tekni else nil
end

function Mode:public(): number
    local s = self:soiree()
    return if s then math.floor(s.public) else 0
end

-- De combien de mètres éloigner le son : la force choisie pour la teuf, plus le réglage de volume du joueur.
function Mode:recul(portee: number): number
    local s = self:soiree()
    if self:coupure() then
        return portee * 1.1 -- hors de portée : silence
    end
    local force = if self.scene then self.scene.recul elseif s then RECUL[s.force] else 0
    return (math.max(force, self:moment().retenue) + self.reglages:valeur("volume")) * portee
end

function Mode:poser(x: number, y: number, route: number?)
    ListMenu.close() -- ses lignes ne valent plus rien
    self.temps, self.rang = 0, 0
    if not self:active() then
        return
    end
    self.avant = self.etat
    self.etat = Partie.poser(self.etat, x, y, route, math.random(1, 2147483646))
    self.bilan, self.attente = nil, 0
    if self.etat.soiree.grille then
        self.say("Teknivice", "Encore ici ? Il y aura moins de monde, et les voisins t'attendent")
    end
end

-- `fin` : « remballe », « coupee », « abandon », ou « annule ». Une soirée annulée, ou remballée avant que
-- le son parte, ne compte pas : on revient à l'état d'avant.
function Mode:finir(fin: string)
    self:secher()
    local s = self:soiree()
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
        vise.log(string.format("teuf: bilan %s, %.1f h, %d personnes, %+d dollars, %+d respect",
            bilan.fin, bilan.heures, bilan.sommet, bilan.gain, bilan.respect))
    end
end

-- `radio` : le mur passe la radio du jeu, on peut changer de station.
local function lignes(self: any, posee: boolean, radio: boolean): { { string } }
    local out = {}
    if posee then
        local souci = self:souci()
        if souci then
            table.insert(out, { T(souci.choix), "regler" })
        end
        if self:active() then
            table.insert(out, { T("Baisser le son"), "force1" })
            table.insert(out, { T("Son normal"), "force2" })
            table.insert(out, { T("Son à fond"), "force3" })
        end
        if radio then
            table.insert(out, { T("Changer de station"), "station" })
        end
        table.insert(out, { T("Remballer"), "remballer" })
        table.insert(out, { T("Réglages"), "reglages" })
        return out
    end
    if self.joue then
        table.insert(out, { T("Poser le son ici"), "poser" })
        table.insert(out, { T("Repérer ce terrain"), "reperer" })
        table.insert(out, { T("Aller sur le grand terrain"), "voyage" })
        table.insert(out, { T("Acheter le mur suivant"), "acheter" })
        table.insert(out, { T("Passer en mode libre"), "libre" })
    else
        table.insert(out, { T("Poser le mur Ksam ici"), "poser_ksam" })
        table.insert(out, { T("Poser le teknival ici"), "poser_tekni" })
        table.insert(out, { T("Aller sur le grand terrain"), "voyage" })
        table.insert(out, { if Ksam.tops == "double12" then T("Mettre les Turbine 4") else T("Mettre les Double 12"), "tetes" })
        table.insert(out, { if self.etat then T("Reprendre ma partie") else T("Commencer une partie"), "partie" })
    end
    table.insert(out, { T("Réglages"), "reglages" })
    return out
end

-- Toutes les lignes, avec celles de l'histoire : en premier tant qu'elle n'est pas finie, à la fin ensuite.
local function menu_principal(self: any): { { string } }
    local h = self.histoire
    if h and h:active() then
        return h:lignes()
    end
    local out = lignes(self, self.menu_posee, self.menu_radio)
    if h and not self.menu_posee then
        for _, l in h:lignes() do
            table.insert(out, if h:finie() then #out else 1, l)
        end
    end
    return out
end

-- Ouvre ou ferme le menu.
function Mode:menu(posee: boolean, radio: boolean?)
    if ListMenu.is_open() then
        ListMenu.close()
        return
    end
    self.menu_posee, self.menu_radio = posee, radio == true
    self:ouvrir(menu_principal(self), 1)
end

function Mode:menu_ouvert(): boolean
    return ListMenu.is_open()
end

function Mode:menu_reglages(ligne: number)
    local choix = self.reglages:lignes()
    table.insert(choix, { T("Retour"), "retour" })
    self:ouvrir(choix, ligne)
end

function Mode:ouvrir(choix: { { string } }, ligne: number)
    self.choix = choix
    local textes = {}
    for _, l in choix do
        table.insert(textes, l[1])
    end
    local ouvert, raison = ListMenu.open(textes, { highlight = ligne })
    if not ouvert then
        vise.log("teuf: menu impossible : " .. tostring(raison))
    end
end

function Mode:agir(genre: string, valeur: number?): boolean
    local etat, refus = Partie.agir(self.etat, { par = MOI, genre = genre, valeur = valeur })
    if refus then
        self.say("Teknivice", refus)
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
            self.say("Teknivice", Partie.FORCES[force].nom)
        end
    elseif choix == "regler" then
        local souci = self:souci()
        if self:agir("regler") and souci then
            self.say("Teknivice", souci.regle)
        end
    elseif choix == "reglages" then
        self:menu_reglages(1)
    elseif choix == "retour" then
        self:ouvrir(menu_principal(self), 1)
    elseif string.match(choix, "^regle_") then
        self.reglages:changer(string.sub(choix, 7))
        self:menu_reglages(table.find(self:rangs(), choix) or 1)
    elseif choix == "poser_ksam" or choix == "poser_tekni" then
        self.mur_libre = if choix == "poser_ksam" then "ksam" else "tekni"
        vise.storage.set("mur_libre", self.mur_libre)
        return "poser"
    elseif choix == "tetes" then
        Ksam.tops = if Ksam.tops == "double12" then "turbine4" else "double12"
        vise.storage.set("tetes", Ksam.tops)
        self.say("Mur Ksam", if Ksam.tops == "double12" then "Têtes Double 12" else "Têtes Turbine 4")
    elseif choix == "acheter" then
        if self:agir("acheter") then
            self:sauver()
            self.say("Nouveau matos", Partie.MURS[self.etat.carriere.mur].nom)
        end
    elseif choix == "partie" then
        self:commencer()
        self.say("Teknivice", "Ta partie : trouve un champ, loin des voisins")
    elseif choix == "libre" then
        self.joue = false
        self:sauver()
        self.say("Teknivice", "Mode libre : tout le matos, pas de police")
    else
        return choix
    end
    return nil
end

-- Dit ce que vaut le terrain. `route` : voir Partie.poser.
function Mode:reperer(x: number, y: number, route: number?)
    local avis, grille = Partie.reperer(self.etat.carriere, x, y, route)
    self.say("Repérage", avis)
    if grille then
        self.say("Repérage", grille)
    end
end

-- Reprend la partie, ou en commence une.
function Mode:commencer()
    self.etat, self.joue = self.etat or Partie.nouvelle(), true
    self:sauver()
end

-- Les actions du menu ouvert, dans l'ordre.
function Mode:rangs(): { string }
    local out = {}
    for _, l in self.choix do
        table.insert(out, l[2])
    end
    return out
end

function Mode:raconter(e: Partie.Evenement)
    if e.genre == "moment" then
        self:annoncer(self:moment())
        return
    end
    if e.genre == "souci" or e.genre == "patrouille" or e.genre == "ordre" then
        Jeu.alerter()
    end
    local souci = Deroule.souci(e.quoi)
    if not souci then
        self.say("Teknivice", MESSAGES[e.genre])
        return
    end
    self.say("Teknivice", if e.genre == "rate" then souci.rate else souci.alerte)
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
    if not suite.soiree and self.depuis >= SAUVER and suite.carriere.tension ~= etat.carriere.tension then
        self.depuis = 0
        self:sauver()
    end
    for _, e in evenements do
        if e.genre == "coupee" then
            return "coupee"
        end
        self:raconter(e)
    end
    return nil
end

-- À chaque image. `sonne` : le mur est monté.
-- Rend « poser », « voyage », « remballer » ou « coupee » quand le script principal doit agir.
function Mode:tick(dt: number, sonne: boolean): string?
    self.bilan_reste = math.max(0, self.bilan_reste - dt)
    local evenement, ligne = ListMenu.update()
    if evenement == "picked" and ligne and self.choix[ligne] then
        local action = self:choisir(self.choix[ligne][2])
        if action then
            return action
        end
    end
    if not self:active() then
        if sonne and not self.scene then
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
    if not self:active() then
        return
    end
    local c, s, b = self.etat.carriere, self.etat.soiree, self.bilan
    if posee and s then
        local textes = {
            string.format("%s, %.1f h", T(self:moment().nom), s.temps / Partie.HEURE),
            string.format(T("Public : %d"), s.public), string.format(T("Ambiance : %d %%"), s.ambiance),
            Partie.climat(c.tension), string.format(T("Dons : %d $"), s.dons),
            T(Partie.FORCES[s.force].nom),
        }
        if s.ultimatum then
            table.insert(textes, string.format(T("BAISSE LE SON : %d s"), math.ceil(s.ultimatum)))
        end
        local souci = self:souci()
        if souci then
            table.insert(textes, string.format(T("%s : %d s"), T(souci.choix), math.ceil(s.suivi.reste)))
        end
        if souci or s.ultimatum then
            table.insert(textes, Touches.remplir(T("Menu : {menu}")))
        end
        panneau(textes, s.ultimatum ~= nil or souci ~= nil)
    elseif b and self.bilan_reste > 0 then
        panneau({
            T(TITRES[b.fin] or "Teuf finie"), string.format(T("%d personnes au plus fort, %.1f h"), b.sommet, b.heures),
            string.format(T("Dons : %d $, essence : -%d $"), b.dons, b.essence), string.format(T("Casse : -%d $, amende : -%d $"), b.frais, b.amende),
            string.format(T("Total : %+d $"), b.gain), string.format(T("Respect : %+d"), b.respect),
        }, b.fin == "coupee")
    elseif ListMenu.is_open() then
        local mur, refus = Partie.prochain_mur(c)
        panneau({
            T("Ma partie"), string.format(T("Caisse : %d $"), c.caisse), string.format(T("Respect : %d"), c.respect),
            Partie.climat(c.tension), string.format(T("%d teufs, record %d personnes"), c.teufs, c.record),
            string.format(T("Matos : %s"), T(Partie.MURS[c.mur].nom)),
            refus or (if mur then string.format(T("À vendre : %s, %d $"), T(mur.nom), mur.prix) else ""),
        }, false)
    end
end

return Mode
