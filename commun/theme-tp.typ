// theme-tp.typ — charte des pages web (travaux pratiques, page d’accueil), compilées en HTML par Typst.
// Dérive de charte.typ comme theme-cours.typ : mêmes rôles, mêmes palettes. Une page embarque toutes les
// variantes ; le lecteur choisit la sienne dans la page (tp.js), sans recompilation.
// Mise en forme : tp.css ; comportements (variante, copie des commandes, terminal) : tp.js.

#import "charte.typ": *

// Élément HTML : attributs en arguments nommés ; `data: (role: …)` donne `data-role="…"` ;
// `attrs: ("aria-hidden": "true")` pour un nom d’attribut qui n’est pas un identifiant.
#let _el(balise, corps, data: (:), attrs: (:), ..autres) = html.elem(balise,
  attrs: autres.named() + attrs + data.pairs().map(((k, v)) => ("data-" + k, v)).to-dict(), corps)

// ---------- Couleurs : une variable CSS par couleur de la charte, pour chaque variante ----------
#let _variables(v) = {
  let ch = charte-de(v)
  let lignes = ch.c.pairs().map(((k, col)) => "--c-" + k + ":" + col.to-hex())
  for (r, d) in ch.roles {
    lignes += d.pairs().map(((k, col)) => "--" + r + "-" + k + ":" + col.to-hex())
  }
  lignes.join(";")
}
// Pictogrammes des rôles, en masque CSS : ils prennent la couleur du texte qui les porte.
#let _masque(svg) = {
  let s = svg.replace(regex("<!--[^>]*-->"), "").replace("\n", " ").replace("\"", "'")
  "url(\"data:image/svg+xml," + s.replace("%", "%25").replace("#", "%23").replace("<", "%3C").replace(">", "%3E") + "\")"
}
#let _triangle = "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24'><path fill-rule='evenodd' d='M12 1 23.5 22h-23zm-1.4 7.5.5 7h1.8l.5-7zm1.4 8.4a1.4 1.4 0 1 0 0 2.8 1.4 1.4 0 0 0 0-2.8z'/></svg>"
// Pictogramme d’accessibilité (dessin propre au dépôt).
#let _pictos-acces = "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24' fill='none' stroke='black' stroke-width='2' stroke-linecap='round' stroke-linejoin='round'><circle cx='12' cy='12' r='10'/><circle cx='12' cy='7' r='1' fill='black'/><path d='M7 10.5l5 1 5-1M12 11.5v4M9.5 19l2.5-3.5 2.5 3.5'/></svg>"
#let _css-charte = {
  ":root{" + _variables("projection")
  ";--picto-question:" + _masque(read("pictos/coureur.svg"))
  ";--picto-retenir:" + _masque(read("pictos/cerveau.svg"))
  ";--picto-alerte:" + _masque(_triangle)
  ";--picto-acces:" + _masque(_pictos-acces) + "}"
  palettes.keys().map(v => "[data-variante=\"" + v + "\"]{" + _variables(v) + "}").join()
}
// Le sélecteur d’accessibilité : les variantes, nommées pour qui les cherche et groupées par besoin.
#let _choix-variantes = (
  (none, (("projection", "Rendu standard"),)),
  ("Vision des couleurs", (
    ("deuteranopie", "Daltonisme : deutéranopie (rouge-vert)"),
    ("protanopie", "Daltonisme : protanopie (rouge-vert)"),
    ("tritanopie", "Daltonisme : tritanopie (bleu-jaune)"),
    ("achromatopsie", "Achromatopsie (sans couleur)"),
  )),
  ("Lecture", (("dyslexie", "Dyslexie (texte espacé)"),)),
)
#assert(_choix-variantes.map(g => g.at(1).map(o => o.at(0))).flatten().sorted() == variantes.sorted(),
  message: "le sélecteur d’accessibilité doit proposer chaque variante de charte.typ")

// Variantes regroupées par palette identique : ("projection dyslexie", "projection"), ("deuteranopie protanopie", …)…
// Un dessin (schéma, illustration) est embarqué une fois par palette ; tp.js montre celui de la variante choisie.
#let _palettes-distinctes = {
  let groupes = ()
  for v in variantes {
    let pal = repr(charte-de(v).pal)
    let i = groupes.position(g => g.at(2) == pal)
    if i == none { groupes.push((v, v, pal)) } else { groupes.at(i).at(0) += " " + v }
  }
  groupes.map(g => (g.at(0), g.at(1)))
}
#let _par-palette(dessin) = for (vs, v) in _palettes-distinctes {
  _el("div", data: (pour: vs), html.frame(dessin(charte-de(v))))
}
// Illustration de couverture d’un cours, décorative : "vm", "couches", "tube", "graphe", "texte", "tunnel" ou "noeuds"
// (dessinées dans charte.typ).
#let _dessin-couverture(nom) = _el("div", class: "couverture-dessin", attrs: ("aria-hidden": "true"),
  _par-palette(ch => illustration(nom, ch.c, 0.4385pt)))

// ---------- Page ----------
// racine : chemin relatif de la page vers la racine du dépôt (polices, accueil).
// liens : paires (texte, adresse) affichées dans le bandeau.
// illustration-couverture : l’illustration de couverture du cours (celles de l’accueil, voir ci-dessus).
// sommaire : affiche le sommaire des titres `=` (en colonne à gauche sur un écran large).
// atelier : page d’artefact, compacte, qui tient sur un écran de portable sans défilement.
// terminal : les modes du terminal de la page (commun/terminal/), par ordre de préférence : "vm" (VM Linux dans
// le navigateur), "host-shell-access" (le vrai shell de l’étudiant). Par exemple ("host-shell-access",) pour un TP Docker,
// ("vm", "host-shell-access") pour un TP shell. none : pas de terminal, la page reste telle quelle.
// cours : page de cours (<cours>/pages/<module>/) : le texte à gauche et, sur un écran large, une colonne à droite qui
// reste en vue, avec le repère de contexte puis le terminal ; sur un écran étroit, le repère se réduit à une ligne sous
// le bandeau et le terminal redevient un volet en bas. Le sommaire est une boîte en tête du texte.
// contexte : le repère de contexte d'une page de cours (terminal/contexte.js), un arbre dessiné qui dit où l'on est.
// En mode vm, il est lu dans la VM après chaque commande ; sinon, il est déclaré par la page :
//   (compte: "ada", depart: "/home/ada", arbre: ("/home/ada/atelier/", "/home/ada/atelier/notes/a-faire.txt", …),
//    creations: (("bash preparer.sh", ("/home/ada/atelier/",)), …))
// arbre : les chemins absolus connus (un répertoire finit par « / ») ; creations : ce qu'une commande de la page crée
// (absent tant qu'elle n'est pas passée) ; depart : le répertoire courant au début de la page.
// depart : l'état de départ que la page suppose, obligatoire avec le mode "vm" : (script: "shell/tp/premiers-pas/preparer.sh",
// cree: "~/atelier", ici: "~"). script : le script versionné (chemin depuis la racine du dépôt) qui crée dossiers,
// fichiers et contenus ; cree : ce qu'il crée, dit à l'étudiant ; ici : le répertoire où l'on arrive. La VM le lance au
// démarrage, avant la première invite ; avec `host-shell-access`, la page propose la commande, sans rien lancer d'office.
// (ici: "~") seul : la page part d'un répertoire personnel vide.
// compacte : couverture réduite à une bande (page d’un cours : le premier module se voit sans défiler).
// Aperçu d’une branche (commun/construire-site.sh, `--input apercu=<branche>`) : le bandeau le dit.
#let _apercu = sys.inputs.at("apercu", default: none)
#let depot = "https://github.com/jmchantrein/Cours"
#let page-web(titre: none, surtitre: none, sous-titre: none, auteur: none, date: none, racine: "../../../",
  liens: (), sommaire: true, illustration-couverture: none, atelier: false, terminal: none, cours: false,
  contexte: none, depart: none, compacte: false, corps) = {
  let modes = if terminal == none { () } else if type(terminal) == str { (terminal,) } else { terminal }
  assert(modes.len() > 0 or terminal == none, message: "terminal : au moins un mode, ou none")
  assert(modes.all(m => m in ("vm", "host-shell-access")), message: "terminal : les modes sont \"vm\" et \"host-shell-access\"")
  assert(depart != none or "vm" not in modes, message: "terminal \"vm\" : déclarez l'état de départ, depart: (script: …, cree: …, ici: …)")
  let donnees-depart = if depart == none { (:) } else {
    (ici: depart.at("ici", default: "~")) + if depart.at("script", default: none) != none {
      (depart: depart.script, depart-cree: depart.at("cree", default: ""))
    } else { (:) }
  }
  let police(fichier, graisse, style) = (
    "@font-face{font-family:'IBM Plex " + (if "Mono" in fichier { "Mono" } else { "Sans" }) + "';src:url('"
    + racine + "commun/fonts/" + fichier + ".ttf');font-weight:" + graisse + ";font-style:" + style + ";font-display:swap}"
  )
  let polices = (
    police("IBMPlexSans-Regular", "400", "normal") + police("IBMPlexSans-Italic", "400", "italic")
    + police("IBMPlexSans-SemiBold", "600", "normal") + police("IBMPlexSans-Bold", "700", "normal")
    + police("IBMPlexMono-Regular", "400", "normal") + police("IBMPlexMono-SemiBold", "600", "normal")
  )
  set text(lang: "fr")
  _el("html", lang: "fr", data: (variante: "projection"))[
    #_el("head")[
      #_el("meta", none, charset: "utf-8")
      #_el("meta", none, name: "viewport", content: "width=device-width, initial-scale=1")
      #_el("title", titre)
      #_el("style", polices + _css-charte + read("tp.css") + if modes != () { read("terminal/terminal.css") }
        + if contexte != none { read("terminal/contexte.css") })
    ]
    #_el("body", class: if atelier { "atelier" } else if cours { "page-cours" } else if sommaire { "avec-sommaire" } else { "simple" },
      data: if modes != () { (terminal: modes.join(" "), racine: racine) + donnees-depart } else { (:) })[
      #_el("header", class: "bandeau")[
        #_el("a", class: "accueil", href: racine + "index.html")[Cours]
        #if _apercu != none {
          _el("strong", style: "color:var(--c-prompt)", [Aperçu de la branche #_apercu — ce n’est pas le site publié])
        }
        #_el("nav", liens.map(((t, a)) => _el("a", href: a, t)).join())
        #_el("label", class: "variante")[
          #_el("span", class: "variante-nom")[Accessibilité]
          #_el("select", id: "variante", title: "Rendus adaptés : daltonismes, achromatopsie, dyslexie",
            _choix-variantes.map(((groupe, options)) => {
              let o = options.map(((v, nom)) => _el("option", value: v, nom)).join()
              if groupe == none { o } else { _el("optgroup", o, label: groupe) }
            }).join())
        ]
      ]
      #let texte = [
        // En-tête : la couverture des diapos (fond nuit, surtitre, titre, illustration du cours).
        #_el("div", class: if compacte { "couverture compacte" } else { "couverture" })[
          #_el("div", class: "couverture-texte")[
            #if surtitre != none { _el("p", class: "surtitre", surtitre) }
            #_el("h1", titre)
            #if sous-titre != none { _el("p", class: "sous-titre", sous-titre) }
            #if auteur != none { _el("p", class: "auteur", [#auteur#if date != none [ · #date]]) }
          ]
          #if illustration-couverture != none { _dessin-couverture(illustration-couverture) }
        ]
        #_el("div", class: "page")[
          #if sommaire { outline(title: [Sommaire], depth: 1) }
          #_el("main", corps)
        ]
        #_el("footer", class: "pied")[
          #_el("p")[
            Une erreur, une idée ?
            #_el("a", href: depot + "/issues")[Ouvrez une issue] ou proposez une pull request sur le
            #_el("a", href: depot)[dépôt] : les propositions rédigées par une IA, ou avec son aide, sont acceptées
            elles aussi.
          ]
          #_el("p")[Contenus sous licence #_el("a", href: "https://creativecommons.org/licenses/by-nc-sa/4.0/deed.fr")[CC BY-NC-SA 4.0].]
        ]
      ]
      // Page de cours : le texte, et la colonne qui reste en vue (le repère de contexte ; terminal.js y place le terminal).
      #if cours {
        _el("div", class: "plan-cours")[
          #_el("div", class: "texte-cours", texte)
          #_el("aside", class: "cote", attrs: ("aria-label": "Où vous êtes, et le terminal"))[
            #if contexte != none {
              _el("section", class: "contexte", attrs: ("aria-label": "Où vous êtes dans l’arborescence"),
                _el("p", class: "contexte-sans-script")[Le repère de contexte a besoin de JavaScript.])
              _el("script", type: "application/json", id: "contexte-declare", json.encode(contexte, pretty: false))
            }
          ]
        ]
      } else { texte }
      #_el("script", read("tp.js"))
      #if modes != () { _el("script", read("terminal/terminal.js")) }
      #if contexte != none { _el("script", read("terminal/contexte.js")) }
    ]
  ]
}

// ---------- Blocs ----------
// Le rôle est écrit en toutes lettres dans le bloc (sauf pour une notion) : il ne repose jamais sur la couleur seule.
#let bloc(titre, role: "notion", corps) = _el("section", class: "bloc", data: (role: role))[
  #_el("p", class: "bloc-titre")[
    #if role != "notion" { _el("span", class: "role", roles-def.at(role).nom) }
    #titre
  ]
  #corps
]
// Remarque courte, sans titre.
#let note(role: "pratique", corps) = _el("aside", class: "note", data: (role: role))[
  #if role != "notion" { _el("span", class: "role", roles-def.at(role).nom) }
  #corps
]

// ---------- Corrigés à la demande ----------
// Repliés par défaut : l’étudiant choisit de les ouvrir. L’impression de la page les omet.
#let _repli(classe, titre, corps) = _el("details", class: classe)[#_el("summary", titre)#_el("div", class: "repli", corps)]
#let indice(titre: [Indice], corps) = _repli("indice", titre, corps)
#let corrige(titre: [Corrigé], corps) = _repli("corrige", titre, corps)

// ---------- Code ----------
// Terminal : `$ ` ouvre une commande, `# ` un commentaire ; le bouton « Copier » ne copie que les commandes.
// host-shell-access: true : des commandes pour le seul shell de l'étudiant (installer l'état de départ chez soi) ; dans la VM,
// l'état de départ est déjà là, et tester-vm.mjs ne les rejoue pas.
#let terminal(host-shell-access: false, corps) = if host-shell-access { _el("div", class: "terminal", data: (mode: "host-shell-access"), corps) } else { _el("div", class: "terminal", corps) }
// Fichier réel du dépôt, affiché tel quel : `fichier("corrige/…/Dockerfile", read("corrige/…/Dockerfile"))`.
// Le corrigé montré est ainsi le fichier testé par la CI.
#let fichier(chemin, contenu, lang: auto) = {
  let nom = chemin.split("/").last()
  let langage = if lang != auto { lang } else if nom == "Dockerfile" { "dockerfile" } else if nom.ends-with(".yaml") or nom.ends-with(".yml") { "yaml" } else if nom.ends-with(".sh") { "bash" } else { none }
  _el("figure", class: "fichier")[
    #_el("figcaption")[#_el("a", href: chemin, chemin)]
    #raw(contenu.trim("\n", at: end), lang: langage, block: true)
  ]
}

// ---------- Pages de cours ----------
// Prédire avant de cliquer : la question, puis un terminal dont la sortie reste masquée (tp.js) jusqu'à ce que la
// commande soit exécutée, ou jusqu'au bouton « Voir la sortie » ; l'explication, facultative, paraît avec elle.
// Sans script, tout est visible.
//   #predire[question][#terminal[```console …```]][explication]
#let predire(question, corps, ..explication) = _el("section", class: "bloc predire", data: (role: "question"))[
  #_el("p", class: "bloc-titre")[#_el("span", class: "role", roles-def.at("question").nom) Prédisez, puis cliquez]
  #question
  #corps
  #if explication.pos().len() > 0 { _el("div", class: "predire-explication", explication.pos().first()) }
]
// Un geste au clavier (page de cours) : ce qu’on tape, les touches, ce qu’on doit voir. L’étudiant le joue lui-même :
// rien ne s’exécute au clic, sauf « Écrire », qui dépose une ligne longue (`ecrire`) à l’invite.
//   #geste(tape: "who", touches: ("Tab", "Tab"), ligne: "who", ecran: "who     whoami  whois")[ce qu’il faut regarder]
// touches : des noms de touche (« Tab », « Entrée », « Ctrl+A », « Ctrl+← », « Alt+Retour arrière », « ↑ »…) ou un
// texte à taper (« Ada ») ; ligne et point : la ligne en cours et la position du curseur (0 : début) après les
// touches ; ecran : un texte qui doit paraître ; sortie : ce qu’affiche la commande validée. tester-vm.mjs rejoue
// chaque geste dans la VM et compare la ligne, le curseur, l’écran et la sortie. voir : un écran montré, non vérifié
// (une recherche Ctrl+R, que le terminal redessine par morceaux), à la place de la ligne.
#let _touches-connues = ("Tab", "Entrée", "↑", "↓", "Retour arrière", "Ctrl+A", "Ctrl+E", "Ctrl+←", "Ctrl+→", "Ctrl+K",
  "Ctrl+U", "Ctrl+Y", "Ctrl+W", "Alt+Retour arrière", "Ctrl+L", "Ctrl+R", "Ctrl+C", "Ctrl+D")
#let _invite = "ada@cours:~$ "
#let geste(ecrire: none, tape: none, touches: (), ligne: none, point: none, ecran: none, voir: none, sortie: none, corps) = {
  let donnees = (touches: touches.join("|"))
  if ecrire != none { donnees.insert("ecrire", ecrire) }
  if tape != none { donnees.insert("tape", tape) }
  let p = if point == none and ligne != none { ligne.len() } else { point }
  if ligne != none { donnees.insert("ligne", ligne); donnees.insert("point", str(p)) }
  if ecran != none { donnees.insert("ecran", ecran) }
  if sortie != none { donnees.insert("sortie", sortie) }
  let touche-ou-texte(t) = if t in _touches-connues { _el("kbd", t) } else { [tapez #raw(t)] }
  let suite = if touches.len() > 0 { [, puis : ] + touches.map(touche-ou-texte).join([ · ]) }
  let faire = if ecrire != none { [Écrivez la ligne (bouton « Écrire »)] + suite }
    else if tape != none { [Tapez #raw(tape)] + suite }
    else { [Appuyez sur : ] + touches.map(touche-ou-texte).join([ · ]) }
  let ecran-attendu = if voir != none { _el("pre", class: "ecran", voir) } else if ligne != none or ecran != none or sortie != none {
    _el("pre", class: "ecran", {
      if ecran != none { ecran; if ligne != none or sortie != none { "\n" } }
      if ligne != none {
        _invite + ligne.slice(0, p)
        _el("span", class: "curseur", if p < ligne.len() { ligne.slice(p, p + 1) } else { " " })
        if p + 1 < ligne.len() { ligne.slice(p + 1) }
        if sortie != none { "\n" }
      }
      if sortie != none { sortie }
    })
  }
  _el("div", class: "geste", data: donnees, {
    if ecrire != none { _el("div", class: "terminal", data: (ecrire: "seul"), raw("$ " + ecrire, block: true, lang: "console")) }
    _el("p", class: "geste-faire", faire)
    _el("div", class: "geste-resultat", { ecran-attendu; corps })
  })
}

// Pastille d’un pas (carré bleu à chiffre blanc), celle du repère de contexte et des diapos : `#pastille(2)`.
#let pastille(n) = _el("span", class: "pastille", str(n))
// Une touche du clavier, dans le texte : `#touche[Tab]`, `#touche[Ctrl+R]`.
#let touche(corps) = _el("kbd", corps)
// Ce qu'il faut regarder après un clic : la sortie dans le terminal, ou l'arbre de contexte.
#let regardez(corps) = _el("p", class: "regardez", corps)

// ---------- Modules d’un cours, lus dans son index ----------
// `#let mod = module-de.with(yaml("../../progression.yaml"))`, puis `mod("arbo").numero`, `mod("arbo").titre`,
// `mod("arbo").suivant` (l’identifiant du module suivant dans l’ordre, ou none). Rien n’est écrit en dur : un module
// inséré dans l’index renumérote les pages à leur prochaine compilation.
#let module-de(index, id) = {
  let mods = index.modules.sorted(key: m => m.ordre)
  let i = mods.position(m => m.id == id)
  assert(i != none, message: "module absent de l’index : " + id)
  let m = mods.at(i)
  (id: id, numero: m.ordre, titre: m.titre,
   precedent: if i > 0 { mods.at(i - 1).id } else { none },
   suivant: if i + 1 < mods.len() { mods.at(i + 1).id } else { none })
}
// « module N, « titre » » : le nom d’un module, tel que l’index le donne.
#let nom-module(index, id) = { let m = module-de(index, id); [module #m.numero, « #m.titre »] }

// ---------- Liens vers les autres supports ----------
// Diapositive du cours magistral : `ancre` est l’étiquette posée sur son titre (`== Titre <ancre>`),
// que Typst exporte comme destination nommée du PDF.
#let diapo(pdf, ancre, corps) = _el("a", class: "diapo", href: pdf + "#nameddest=" + ancre, title: "Diapositive du cours", corps)

// ---------- Schémas ----------
// Un schéma se dessine en Typst et reçoit la charte d’une variante : `schema([légende], ch => …)`, avec
// ch.c (couleurs) et ch.roles. La page embarque un dessin par palette distincte ; tp.js montre celui de la variante choisie.
#let schema(legende, dessin) = _el("figure", class: "schema")[
  #_par-palette(ch => {
    set text(font: "IBM Plex Sans", size: 11pt, fill: encre)
    dessin(ch)
  })
  #_el("figcaption", legende)
]
// Briques de schéma : une boîte titrée (machine, réseau, conteneur) et une case (processus, volume).
#let boite(titre, fond: white, trait: encre, tirets: none, largeur: auto, corps) = rect(width: largeur, fill: fond, radius: 4pt,
  stroke: (paint: trait, thickness: 1pt, dash: tirets), inset: 7pt,
  stack(spacing: 6pt, text(size: 9pt, weight: 600, fill: trait, titre), corps))
#let case(fond: white, texte: encre, largeur: auto, corps) = rect(width: largeur, fill: fond, radius: 3pt, inset: (x: 8pt, y: 6pt),
  stroke: 0.6pt + encre, align(center, text(size: 9.5pt, fill: texte, corps)))

// ---------- Accueil : cartes et boutons ----------
// Bouton-lien ; `principal: true` pour l’action première d’une carte.
#let bouton(texte, adresse, principal: false) = _el("a", class: if principal { "bouton principal" } else { "bouton" }, href: adresse, texte)
// Carte d’un cours : son illustration de couverture, son titre, puis ses supports.
#let carte(titre, illustration: none, corps) = _el("section", class: "carte")[
  #if illustration != none { _dessin-couverture(illustration) }
  #_el("div", class: "carte-corps")[
    #_el("h2", titre)
    #corps
  ]
]
#let cartes(..c) = _el("div", class: "cartes", c.pos().join())
// Rangée de boutons.
#let actions(..b) = _el("p", class: "actions", b.pos().join())

// ---------- Artefacts ----------
// Un artefact est un petit logiciel interactif, dans <cours>/artefacts/<nom>/ : une page `<nom>.typ`
// (`page-web(atelier: true, …)`) et un script qui construit son interface dans l’élément `#artefact`.
// `#artefact(read("<nom>.js"), style: read("<nom>.css"))[aide]` : l’aide (la règle, les expériences) s’affiche
// à gauche, avant l’artefact dans le document : on lit la consigne, puis on agit. Le style emploie les variables CSS de la charte. La page embarque d’abord ce que tous les artefacts
// partagent : `artefact.css`, et `artefact.js` (`Artefact` : création d’éléments et moteur de recettes).
#let artefact(script, style: none, aide) = {
  _el("style", read("artefact.css"))
  if style != none { _el("style", style) }
  _el("div", class: "plan-atelier")[
    #_el("aside", class: "aide", aide)
    #_el("div", _el("p", [Cet artefact a besoin de JavaScript.]), id: "artefact")
  ]
  _el("script", read("artefact.js"))
  _el("script", script)
}
// Expériences guidées : `#experiences(([question], [réponse]), …)`. tp.js en montre une à la fois.
// Un troisième élément nomme une recette que le script de l’artefact sait jouer : `([question], [réponse], "nom")`.
#let experiences(..paires) = _el("div", class: "experiences", paires.pos().enumerate().map(((i, e)) =>
  _el("section", class: "experience", data: if e.len() > 2 { (recette: e.at(2)) } else { (:) })[
    #_el("p", class: "experience-titre")[Expérience #(i + 1) sur #paires.pos().len()]
    #_el("div", class: "question", e.at(0))
    #_el("details", class: "corrige")[#_el("summary")[Réponse]#_el("div", class: "repli", e.at(1))]
  ]).join())
