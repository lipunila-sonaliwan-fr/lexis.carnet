&& CC BY-NC-SA 4.0 - jean-marc "jihem" quere 2026
&& Carnet Lexis+ : résultats affichés sous les cellules.
&&   texte    sortie de ? (bloc à chasse fixe, regroupée au fil de l'exécution)
&&   valeur   afficher(x) d'une valeur
&&   markdown afficher_md(texte)
&&   table    afficher_table / afficher_sql / afficher(liste de fiches) : grille
&&   graphe   afficher_graphe : colonnes, lignes, aires, secteurs
&&   forme    afficher_forme : tracés et textes (SVG produit par le noyau) dans une toile
&&   erreur   message, ligne de la cellule et pile d'appels
&&
&& Sans clignotement : à la réexécution d'une cellule, ses anciennes sorties restent affichées
&& (SORTIES_DIFFERER) ; chaque nouvelle sortie reprend, dans l'ordre, le contrôle de même
&& sorte (texte remplacé sur place) et les anciennes qui restent ne sont détruites qu'à la fin
&& (SORTIES_PURGER) : la cellule ne se replie plus pour se redéployer aussitôt.

procedure SORTIES_VIDER(u)
  pour chaque x dans u.ctrls
    essayer
      x:detruire()
    capturer e
    finessayer
  suivant
  u.ctrls = {}
  u.sortes = {}
  u.texte_ctl = nul
  SORTIES_PURGER(u)
retourner

&& anciennes sorties gardées jusqu'à leur remplacement
procedure SORTIES_DIFFERER(u)
  SORTIES_PURGER(u)
  u.anciens = u.ctrls
  u.anciens_sortes = sisinon(u.sortes = nul, {}, u.sortes)
  u.ctrls = {}
  u.sortes = {}
  u.texte_ctl = nul
retourner

procedure SORTIES_PURGER(u)
  si u.anciens <> nul
    pour chaque x dans u.anciens
      essayer
        x:detruire()
      capturer e
      finessayer
    suivant
  finsi
  u.anciens = {}
  u.anciens_sortes = {}
retourner

&& contrôle de sortie : le premier ancien s'il est de cette sorte (repris), sinon nul (les
&& anciens sont alors détruits : le nouveau contrôle s'ajoute à la suite)
fonction SORTIE_REPRENDRE(u, sorte)
  si u.anciens <> nul et taille(u.anciens) > 0
    si u.anciens_sortes[1] = sorte
      locale x = retirer(u.anciens, 1)
      retirer(u.anciens_sortes, 1)
      retourner x
    finsi
    SORTIES_PURGER(u)
  finsi
retourner nul

procedure SORTIE_GARDER(u, x, sorte)
  inserer x dans u.ctrls
  si u.sortes = nul
    u.sortes = {}
  finsi
  inserer sorte dans u.sortes
retourner

&& texte Markdown : contrôle repris (valeur remplacée) ou créé
fonction SORTIE_MD(u, t, hmax)
  locale md = SORTIE_REPRENDRE(u, "md" + sisinon(hmax = nul, "", chaine(hmax)))
  si md = nul
    si hmax = nul
      md = u.sorties:ajouter(ui.markdown{texte = t, ajuster = vrai})
    sinon
      md = u.sorties:ajouter(ui.markdown{texte = t, ajuster = vrai, hauteurmax = hmax})
    finsi
  sinon
    md.valeur = t
  finsi
  SORTIE_GARDER(u, md, "md" + sisinon(hmax = nul, "", chaine(hmax)))
retourner md

fonction SORTIE_ETIQUETTE(u, t, couleur)
  locale l = SORTIE_REPRENDRE(u, "etiquette")
  si l = nul
    l = u.sorties:ajouter(ui.etiquette(t))
  sinon
    l.libelle = t
  finsi
  l.couleur = couleur
  SORTIE_GARDER(u, l, "etiquette")
retourner l

fonction BLOC_CODE(t)
  locale lignes = decouper(t, car(10))
  locale n = taille(lignes)
  locale tete = ""
  si n > MAX_LIGNES_AFFICHEES
    locale garde = {}
    pour i = n - MAX_LIGNES_AFFICHEES + 1 a n
      inserer lignes[i] dans garde
    suivant
    tete = "*… " + (n - MAX_LIGNES_AFFICHEES) + " lignes plus haut (complètes dans l'export)*" + car(10) + car(10)
    t = joindre(garde, car(10))
  finsi
  si rogner(t) = ""
    t = " "
  finsi
retourner tete + "```" + car(10) + remplacertexte(t, "```", "ʼʼʼ") + car(10) + "```"

&& affiche une sortie (enregistrée ou reçue du noyau) sous la cellule
procedure SORTIE_CONTROLE(u, s)
  locale g = minuscule(chaine(s.genre))
  faire cas
  cas g = "texte" ou g = "valeur"
    locale md = SORTIE_MD(u, BLOC_CODE(chaine(s.texte)), 420)
    si g = "texte"
      u.texte_ctl = md
    sinon
      u.texte_ctl = nul
    finsi
  cas g = "markdown"
    SORTIE_MD(u, chaine(s.texte), nul)
    u.texte_ctl = nul
  cas g = "table"
    SORTIE_TABLE(u, s)
    u.texte_ctl = nul
  cas g = "graphe"
    SORTIE_GRAPHE(u, s)
    u.texte_ctl = nul
  cas g = "forme"
    SORTIE_FORME(u, s)
    u.texte_ctl = nul
  cas g = "erreur"
    locale titre = "⚠ Erreur"
    si s.ligne <> nul et s.ligne > 0
      titre = titre + " — ligne " + s.ligne + " de la cellule"
    finsi
    SORTIE_ETIQUETTE(u, titre, "#F87171")
    SORTIE_MD(u, BLOC_CODE(chaine(s.texte)), 420)
    u.texte_ctl = nul
  fincas
retourner

procedure SORTIE_TABLE(u, s)
  locale cols = s.colonnes
  si cols = nul
    cols = {}
  finsi
  locale lignes = s.lignes
  si lignes = nul
    lignes = {}
  finsi
  locale total = sisinon(s.total = nul, taille(lignes), s.total)
  locale resume = chaine(total) + " ligne" + sisinon(total > 1, "s", "") + " · " + taille(cols) + " colonne" + ;
                  sisinon(taille(cols) > 1, "s", "")
  si total > taille(lignes)
    resume = resume + " (les " + taille(lignes) + " premières sont affichées)"
  finsi
  SORTIE_ETIQUETTE(u, resume, "#9CA3AF")
  si taille(cols) = 0
    retourner
  finsi
  SORTIE_REPRENDRE(u, "")               && une grille ne se reprend pas : anciens détruits
  locale gr = u.sorties:ajouter(ui.grille())
  SORTIE_GARDER(u, gr, "grille")
  locale largeur_totale = 0
  pour i = 1 a taille(cols)
    locale lg = longueur(chaine(cols[i]))
    pour j = 1 a min(taille(lignes), 60)
      locale r = lignes[j]
      si i <= taille(r)
        lg = max(lg, longueur(chaine(r[i])))
      finsi
    suivant
    locale px = max(70, min(340, lg * 9 + 40))
    largeur_totale += px
    gr:ajoutercolonne{nom = "c" + i, titre = chaine(cols[i]), largeur = px}
  suivant
  pour chaque r dans lignes
    locale ligne = {}
    pour i = 1 a taille(cols)
      locale v = ""
      si i <= taille(r) et r[i] <> nul
        v = chaine(r[i])
      finsi
      inserer v dans ligne
    suivant
    gr:ajouterligne(ligne)
  suivant
  essayer
    gr:fixermodifiable(faux)
  capturer e
  finessayer
  gr.hauteurfixe = 34 + 26 * max(1, min(taille(lignes), 12))
retourner

fonction FORME_GRAPHE(f)
  f = minuscule(chaine(f))
  faire cas
  cas f = "lignes" ou f = "ligne" ou f = "courbe" ou f = "courbes"
    retourner "lignes"
  cas f = "aires" ou f = "aire"
    retourner "aires"
  cas f = "secteurs" ou f = "camembert" ou f = "secteur"
    retourner "secteurs"
  fincas
retourner "colonnes"

procedure SORTIE_GRAPHE(u, s)
  SORTIE_REPRENDRE(u, "")
  locale gr = u.sorties:ajouter(ui.graphe(FORME_GRAPHE(s.forme), chaine(sisinon(s.titre = nul, "", s.titre))))
  SORTIE_GARDER(u, gr, "graphe")
  gr.hauteurfixe = 320
  locale si_ = 0
  pour chaque serie dans s.series
    si_ += 1
    locale nom = chaine(sisinon(serie.nom = nul, "", serie.nom))
    si nom = ""
      nom = "Série " + si_
    finsi
    gr:libelleserie(si_, nom)
    locale ci = 0
    pour chaque v dans serie.valeurs
      ci += 1
      gr:ajouterdonnee(si_, ci, valeur(chaine(v)))
    suivant
  suivant
  locale ci2 = 0
  pour chaque cat dans s.categories
    ci2 += 1
    gr:libellecategorie(ci2, chaine(cat))
  suivant
retourner

&& afficher_forme : SVG (produit par le noyau) dans une toile en lecture, à sa taille
procedure SORTIE_FORME(u, s)
  locale t = SORTIE_REPRENDRE(u, "forme")
  si t = nul
    t = u.sorties:ajouter(ui.toile{mode = "lecture"})
  finsi
  locale larg = sisinon(s.largeur = nul, 640, s.largeur)
  locale haut = sisinon(s.hauteur = nul, 360, s.hauteur)
  t.largeurfixe = larg
  t.hauteurfixe = haut
  t:chargersvg(chaine(s.svg))
  SORTIE_GARDER(u, t, "forme")
retourner

&&
&& réception (noyau)
&&

procedure SORTIE_RECUE(id, s)
  locale c = CELLULE(id)
  locale u = UIC[id]
  si c = nul
    retourner
  finsi
  inserer s dans c.sorties
  si u <> nul
    SORTIE_CONTROLE(u, s)
  finsi
retourner

procedure SORTIE_TEXTE(id, ligne)
  locale c = CELLULE(id)
  si c = nul
    retourner
  finsi
  locale n = taille(c.sorties)
  si n > 0 et c.sorties[n].genre = "texte"
    locale s = c.sorties[n]
    si longueur(s.texte) < MAX_TEXTE
      s.texte = s.texte + car(10) + ligne
    finsi
    locale u = UIC[id]
    si u <> nul et u.texte_ctl <> nul
      u.texte_ctl.valeur = BLOC_CODE(s.texte)
      essayer
        u.texte_ctl:defilera("fin")
      capturer e
      finessayer
      retourner
    finsi
    si u <> nul
      SORTIE_CONTROLE(u, s)
    finsi
    retourner
  finsi
  SORTIE_RECUE(id, {genre = "texte", texte = ligne})
retourner
