local T = require("vise_test")
local Regisseur = require("teuf_regisseur")

T.test("envoyer au début d'une phrase compte, une fois par phrase", function()
    local etat, verdict = Regisseur.envoyer(Regisseur.nouveau(), 33)
    T.equal(verdict, "bien"); T.equal(etat.bons, 1)
    etat, verdict = Regisseur.envoyer(etat, 34)
    T.equal(verdict, "deja"); T.equal(etat.bons, 1)
    etat, verdict = Regisseur.envoyer(etat, 63) -- un poil en avance sur la suivante
    T.equal(verdict, "bien"); T.equal(etat.bons, 2)
    etat, verdict = Regisseur.envoyer(etat, 65)
    T.equal(verdict, "deja")
end)

T.test("au milieu d'une phrase, c'est trop tôt", function()
    local etat, verdict = Regisseur.envoyer(Regisseur.nouveau(), 48)
    T.equal(verdict, "tot"); T.equal(etat.bons, 0)
end)

T.test("quand le DJ change de morceau, le compte repart sans se bloquer", function()
    local etat = Regisseur.envoyer(Regisseur.nouveau(), 320)
    local suite, verdict = Regisseur.envoyer(etat, 1)
    T.equal(verdict, "bien"); T.equal(suite.bons, 2)
    T.truthy(Regisseur.energie(etat, 10) < 1)
end)

T.test("la lumière tombe avant la phrase, et remonte à fond après l'envoi", function()
    local etat = Regisseur.nouveau()
    T.truthy(Regisseur.energie(etat, 30) < Regisseur.energie(etat, 20))
    etat = Regisseur.envoyer(etat, 32)
    T.equal(Regisseur.energie(etat, 33), 1)
    T.truthy(Regisseur.energie(etat, 50) < 1)
end)

T.test("le bouton compte à rebours puis dit d'envoyer", function()
    local etat = Regisseur.nouveau()
    T.equal(Regisseur.consigne(etat, 10), "Attends la fin de la phrase")
    T.equal(Regisseur.consigne(etat, 28.1), "4")
    T.equal(Regisseur.consigne(etat, 29.5), "3")
    T.equal(Regisseur.consigne(etat, 32), "Envoie !")
end)

T.test("le compte à rebours ne donne que quatre temps", function()
    local vus = {}
    for pos = 32, 64, 0.1 do
        local n = Regisseur.decompte(pos)
        if n and vus[#vus] ~= n then table.insert(vus, n) end
    end
    T.equal(table.concat(vus, " "), "4 3 2 1")
end)
