local T = require("vise_test")
local Deroule = require("teuf_deroule")
local Partie = require("teuf_partie")

-- Fait tourner la soirée seconde par seconde et note le moment de chaque événement.
local function tourner(etat, secondes, sur)
    local vus = {}
    for i = 1, secondes do
        local evenements
        etat, evenements = Partie.pas(etat, 1)
        for _, e in evenements do
            vus[e.genre] = vus[e.genre] or i
            if sur then etat = sur(etat, e.genre) or etat end
        end
        if vus.coupee then break end
        if i % 40 == 0 then T.wait(20) end -- l'outil limite le travail par image
    end
    return etat, vus
end

local function force(etat, n)
    return (Partie.agir(etat, { par = "moi", genre = "force", valeur = n }))
end

T.test("une première teuf bien placée rapporte argent et respect", function()
    local etat, vus = tourner(Partie.poser(Partie.nouvelle(), 0, 0, 160), 300)
    T.equal(vus.coupee, nil)
    local suite, bilan = Partie.finir(etat, "remballe")
    T.truthy(bilan.sommet >= 15 and bilan.sommet < 40, "public " .. bilan.sommet)
    T.truthy(bilan.gain > 200 and bilan.respect == 9, "gain " .. bilan.gain .. " respect " .. bilan.respect)
    T.equal(suite.soiree, nil)
    T.equal(suite.carriere.teufs, 1)
end)

T.test("à fond au bord de la route, la police finit par couper", function()
    local etat, vus = tourner(force(Partie.poser(Partie.nouvelle(), 0, 0, 40), 3), 900)
    T.truthy(vus.voisin < vus.patrouille and vus.patrouille < vus.ordre and vus.ordre < vus.coupee)
    T.equal(vus.coupee - vus.ordre, Partie.DELAI)
    local suite, bilan = Partie.finir(etat, "coupee")
    T.equal(bilan.amende, Partie.MURS[1].amende)
    T.equal(suite.carriere.respect, 0) -- on ne descend pas sous zéro
    local _, gros = Partie.finir({ carriere = etat.carriere, soiree = Partie.poser(Partie.lire({ version = 3, mur = 6 }), 0, 0, 40).soiree }, "coupee")
    T.truthy(gros.amende > bilan.amende)
end)

T.test("baisser le son à temps évite la coupure", function()
    local _, vus = tourner(force(Partie.poser(Partie.nouvelle(), 0, 0, 40), 3), 900, function(etat, genre)
        return if genre == "ordre" then force(etat, 1) else nil
    end)
    T.truthy(vus.ordre and vus.calme)
    T.equal(vus.coupee, nil)
end)

T.test("un spot déjà utilisé attire moins et énerve plus", function()
    local neuf = Partie.poser(Partie.nouvelle(), 0, 0, 80)
    local vieux = Partie.poser(neuf, 100, 0, 80)
    T.equal(vieux.soiree.grille, true)
    T.truthy(Partie.potentiel(vieux.carriere, vieux.soiree) < Partie.potentiel(neuf.carriere, neuf.soiree))
    T.truthy(Partie.plaintes(vieux.soiree) > Partie.plaintes(neuf.soiree))
end)

T.test("les fonctions ne modifient pas l'état reçu", function()
    local etat = Partie.poser(Partie.nouvelle(), 0, 0, 80)
    Partie.pas(etat, 10); Partie.finir(etat, "remballe"); force(etat, 3)
    T.equal(etat.soiree.temps, 0)
    T.equal(etat.soiree.force, 2)
    T.equal(etat.carriere.teufs, 0)
end)

T.test("acheter demande du respect, puis de l'argent", function()
    local etat = Partie.nouvelle()
    local achat = { par = "moi", genre = "acheter" }
    local _, refus = Partie.agir(etat, achat)
    T.truthy(string.find(refus, "respect"))
    etat = Partie.lire({ version = 3, respect = 10, caisse = 50 })
    _, refus = Partie.agir(etat, achat)
    T.truthy(string.find(refus, "en caisse"))
    etat = Partie.agir(Partie.lire({ version = 3, respect = 10, caisse = 5000 }), achat)
    T.equal(etat.carriere.mur, 2)
    T.equal(etat.carriere.caisse, 3800)
end)

T.test("une partie de l'ancienne version garde son matos", function()
    T.equal(Partie.lire({ version = 1, mur = 2 }).carriere.mur, 4) -- le premier grand mur
    T.equal(Partie.lire({ version = 1, mur = 1 }).carriere.mur, 3)
    local c = Partie.lire({ version = 2, mur = 3, galettes = 250, noto = 12.5, chaleur = 40, teufs = 4 }).carriere
    T.equal(c.mur, 3); T.equal(c.caisse, 2500); T.equal(c.respect, 12.5); T.equal(c.tension, 40); T.equal(c.teufs, 4)
    T.equal(Partie.lire({ version = 2 }).carriere.caisse, Partie.nouvelle().carriere.caisse)
end)

T.test("le respect vient de la façon de faire, pas du monde", function()
    local function fin(champs, comment)
        local etat = Partie.poser(Partie.lire({ version = 3, respect = 50 }), 0, 0, 160)
        etat.soiree.temps = 300
        for k, v in champs do etat.soiree[k] = v end
        local _, bilan = Partie.finir(etat, comment)
        return bilan.respect
    end
    T.equal(fin({ sommet = 10 }, "remballe"), fin({ sommet = 900 }, "remballe"))
    T.truthy(fin({ regles = 2 }, "remballe") > fin({}, "remballe"))
    T.truthy(fin({ rates = 1 }, "remballe") < fin({}, "remballe"))
    T.truthy(fin({ pire = 2 }, "remballe") < fin({ pire = 1 }, "remballe"))
    T.truthy(fin({}, "coupee") < 0 and fin({}, "abandon") < fin({}, "coupee"))
end)

T.test("en jouant bien, on change de mur toutes les deux ou trois teufs au début", function()
    local etat, achats = Partie.nouvelle(), {}
    for n = 1, 12 do
        etat = tourner(Partie.poser(etat, n * 1000, 0, 160), 360)
        etat = Partie.finir(etat, "remballe")
        etat = tourner(etat, 120)
        local suite, refus = Partie.agir(etat, { par = "moi", genre = "acheter" })
        if not refus then
            etat = suite
            table.insert(achats, n)
        end
    end
    T.truthy(#achats >= 3, "achats " .. table.concat(achats, " "))
    T.truthy(achats[1] >= 1 and achats[1] <= 3 and achats[3] <= 9, "achats " .. table.concat(achats, " "))
end)

T.test("une sauvegarde abîmée est réparée ou refusée", function()
    T.equal(Partie.lire(nil), nil)
    T.equal(Partie.lire({ version = 99 }), nil)
    local c = Partie.lire({ version = 3, caisse = -5, respect = 0 / 0, mur = 40, spots = { 1, { x = 2, y = 3 } } }).carriere
    T.equal(c.caisse, 0); T.equal(c.respect, 0); T.equal(c.mur, #Partie.MURS); T.equal(#c.spots, 1)
end)

T.test("trop court : pas de respect ; parti trop loin : pas de dons", function()
    local etat = tourner(Partie.poser(Partie.nouvelle(), 0, 0, 160), 60)
    local _, bilan = Partie.finir(etat, "remballe")
    T.equal(bilan.respect, 0)
    etat = tourner(etat, 200)
    _, bilan = Partie.finir(etat, "abandon")
    T.equal(bilan.dons, 0)
end)

T.test("la police se calme entre deux teufs", function()
    local etat = Partie.lire({ version = 3, tension = 70 })
    T.equal(Partie.pas(etat, 60).carriere.tension, 60)
end)

T.test("les moments se suivent, du calage au petit matin", function()
    local noms = {}
    local etat = Partie.poser(Partie.nouvelle(), 0, 0, nil)
    for i = 1, 480 do
        local evenements
        etat, evenements = Partie.pas(etat, 1)
        for _, e in evenements do
            if e.genre == "moment" then table.insert(noms, e.quoi) end
        end
        if i % 40 == 0 then T.wait(20) end
    end
    T.equal(table.concat(noms, ", "), "Calage, Ouverture, Ça monte, Plein feu, Petit matin")
    T.equal(Deroule.MOMENTS[5].heure, 7) -- à 6 h il fait encore nuit noire dans le jeu
end)

T.test("même graine, même soirée ; un souci ignoré coûte plus qu'un souci réglé", function()
    local function soiree(regle)
        local vus, fins = {}, {}
        local etat = tourner(Partie.poser(Partie.nouvelle(), 0, 0, nil, 1234), 480, function(e, genre)
            table.insert(vus, genre .. (e.soiree.suivi.genre or ""))
            if genre == "souci" and regle then
                return (Partie.agir(e, { par = "moi", genre = "regler" }))
            end
            return nil
        end)
        return table.concat(vus, " "), etat
    end
    local a, laisse = soiree(false)
    T.equal(a, (soiree(false)))
    T.truthy(string.find(a, "souci") and string.find(a, "rate"), a)
    local _, regle = soiree(true)
    T.truthy(regle.soiree.dons > laisse.soiree.dons)
end)

T.test("une coupure arrête le public et les plaintes", function()
    local etat = Partie.poser(Partie.nouvelle(), 0, 0, 40)
    etat.soiree.public = 30
    etat.soiree.suivi = { graine = 1, prochain = 0, genre = "groupe", reste = 45 }
    T.equal(Partie.plaintes(etat.soiree), 0)
    T.truthy(Partie.pas(etat, 1).soiree.public < 30)
end)

T.test("repérer dit ce que valent les alentours, et si le spot a déjà servi", function()
    local etat = Partie.poser(Partie.nouvelle(), 0, 0, 80)
    local pres, grille = Partie.reperer(etat.carriere, 100, 0, 40)
    T.truthy(string.find(pres, "tout près") and grille)
    local bon, neuf = Partie.reperer(etat.carriere, 5000, 0, 160)
    T.truthy(string.find(bon, "Bon coin")); T.equal(neuf, nil)
    T.truthy(string.find((Partie.reperer(etat.carriere, 5000, 0, nil)), "Loin de tout"))
end)
