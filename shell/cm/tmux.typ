// Module `tmux` du cours « Fondements de l’administration système GNU/Linux » : « tmux : un terminal qui survit à
// sa fenêtre » — Typst + Touying, un diaporama par module.
// Compilation (depuis la racine du dépôt) :
//   typst compile --root . --font-path commun/fonts shell/cm/tmux.typ build/shell/tmux.pdf
//   (une variante : --input variante=dyslexie ; le site publie shell/cm/tmux-<variante>.pdf)
// Contenu : les notions du module `tmux` de shell/progression.yaml ; il tient pour acquis le module `processus`.
// Numéros de module : lus dans l’index (partage/carte.typ : numero, module-ref), jamais écrits ici.
// Relevé : shell/cm/rejouer-tmux.sh (Alpine 3.22.8 comme la VM du terminal des pages, tmux 3.5a, machine « cours »).
// Étiquettes des diapos (les TP y renvoient, ne pas les changer) : tmux-probleme, tmux-survie, tmux-hierarchie,
// tmux-commandes, tmux-clavier, tmux-script, tmux-conf, exercice-tmux.
//
// Diapos déplacées du cours Accès distants (acces-distants/cm/acces-distants.typ) le 8 décembre 2026, sans être
// remises en scène : seul a changé ce que le changement de cours rendait faux (une machine, pas de ssh ; ni `$?`
// ni expression régulière, qui viennent plus tard). Ce qui relève encore de l’ancienne forme, à reprendre :
// - <tmux-probleme>, <tmux-survie> : un terminal haut, sorties empilées dans des cadres, à côté d’une liste révélée
//   ligne à ligne ; la fermeture de la fenêtre se lit dans un commentaire, au lieu d’une transformation
//   (fenêtre ouverte, fermée ; le processus présent, absent) qui avance d’un clic.
// - <tmux-hierarchie> : déjà une scène (un niveau par clic), mais l’arbre ne se construit pas avec les commandes
//   de la diapo suivante ; les deux pourraient avancer ensemble.
// - <tmux-commandes> : mur de terminal (huit commandes d’un bloc) et liste « Lire la sortie » révélée ligne à ligne.
// - <tmux-clavier> : deux listes de cinq lignes révélées une à une (dix clics), sans écran qui change à la touche.
// - <tmux-script>, <tmux-conf> : mur de terminal à gauche, liste révélée à droite ; <tmux-conf> a seize lignes de
//   terminal.
// - <exercice-tmux> et ses deux corrigés : liste numérotée révélée, corrigés en blocs de terminal ; pas de
//   prédiction (que reste-t-il après la fermeture ?) avant l’état réel.

#import "../../commun/theme-cours.typ": *
#import "partage/carte.typ": carte-progression, prog, module, numero, module-ref, titre-de, surtitre-module, pied-module

#show: cours-theme.with(
  auteur: [Jean-Mathieu Chantrein],
  titre-court: pied-module("tmux"),
)

// Le module qui suit dans l’ordre de l’index.
#let suivant = prog.modules.find(m => m.ordre == numero("tmux") + 1).id

#couverture(illustration: "tube", surtitre: surtitre-module("tmux"))[#titre-de("tmux")][#module.at("tmux").sous-titre][Jean-Mathieu Chantrein][8 décembre 2026]
#speaker-note[Quarante-cinq minutes. Ces diapos viennent du cours Accès distants, où tmux était une digression de la partie SSH : c’est un outil du terminal, il a sa place ici, et le cours Accès distants y renvoie pour une session longue sur un serveur.]

// ======================================================================
= Ouverture

== Où en est-on dans le cours

#slide[
  #carte-progression(ici: "tmux")
  #speaker-note[La carte est calculée à partir de l’index (shell/progression.yaml). On est au module #numero("tmux") ; le #module-ref("processus") est acquis, et avec lui tout ce qu’il requiert.]
]

== Ce qu’on tient pour acquis

#let _q = module.at("tmux").ouverture.first()
#anime(
  rang(bloc(role: "question", revele: "bloc", taille: px(34))[Question à la salle][#eval(_q.question, mode: "markup")]),
  rang(bloc(role: "reponse", revele: "bloc", taille: px(32))[Un signal][Ctrl+C fait envoyer par le noyau le signal SIGINT au programme de premier plan ; sans consigne contraire, il s’arrête. Fermer le terminal envoie un autre signal : la suite de ce module.]),
  note(role: "retenir", taille: px(28))[Une hésitation ? C’est le #module-ref(_q.renvoi).],
  note: [La question vient de l’index (champ ouverture du module). Laisser répondre la salle avant de dévoiler.],
)

// ======================================================================
= tmux · le terminal qui survit

== Le terminal se ferme, et le travail est perdu <tmux-probleme>

#anime(
  rang(
    bloc(role: "pratique", poids: 1.3, taille: px(24))[Une mise à jour longue, lancée dans un terminal][
      #terminal(titre: [cours · ada, fenêtre 1], taille: px(19))[
        ```
        # sleep 600 joue le rôle d’une mise à jour de dix minutes
        $ sleep 600
        ```
        #cadre([fenêtre 2 · ada], niveau: 0)[
          ```
          $ ps -C sleep -o pid,cmd
              PID CMD
               28 sleep 600
          ```
        ]
        ```
        # la fenêtre 1 se ferme : sa croix, une panne, une connexion qui tombe
        ```
        #cadre([fenêtre 2 · ada], niveau: 0)[
          ```
          $ ps -C sleep -o pid,cmd
              PID CMD
          ```
        ]
      ]
    ],
    bloc(taille: px(24))[Ce qui s’est passé][
      - Ce qu’on lance dans un terminal lui est *attaché* : c’est son terminal de contrôle
      - La fenêtre se ferme : ses processus reçoivent le signal *SIGHUP* (_hang-up_, raccroché) et s’arrêtent
      - Plus de `sleep 600` : la mise à jour est interrompue au milieu
    ],
  ),
  source-de: [#link("https://man7.org/linux/man-pages/man7/signal.7.html")[man 7 signal, SIGHUP] · #link("https://man7.org/linux/man-pages/man1/ps.1.html")[man ps, -C]],
  note: [Sorties de shell/cm/rejouer-tmux.sh : la fenêtre 1 est un pseudo-terminal tenu par un petit programme, tué par SIGKILL, comme un émulateur de terminal qu’on ferme ou qui plante. ps -C sleep : les processus nommés sleep ; quand il n’y en a plus, seul l’en-tête reste. Une connexion ssh qui tombe fait la même chose sur la machine distante : le terminal de la session se ferme (cours Accès distants). Le cours d’origine : « Si la connexion SSH se coupe, vos commandes et programmes continuent de s’exécuter en arrière-plan » : c’est vrai avec tmux, pas sans.],
)

== tmux : un serveur qui garde les terminaux <tmux-survie>

#anime(
  rang(
    bloc(taille: px(25))[Ce que c’est][
      - tmux (_terminal multiplexer_) crée et gère des terminaux, et les garde *après* la déconnexion
      - Un *serveur* tmux, processus détaché de toute fenêtre, possède les terminaux et ce qui y tourne
      - La fenêtre d’Ada n’est qu’un *client* qui les affiche : qu’elle disparaisse, le serveur continue
    ],
    bloc(role: "pratique", poids: 1.25, taille: px(24))[La même coupure, avec tmux][
      #terminal(titre: [cours · ada, fenêtre 1], taille: px(19))[
        ```
        # la mise à jour tourne dans une session tmux nommée « maj »
        $ tmux new -s maj sleep 600
        # la fenêtre 1 se ferme
        ```
        #cadre([fenêtre 2 · ada], niveau: 0)[
          ```
          $ tmux ls
          maj: 1 windows (created Tue Dec  8 08:35:36 2026)
          $ ps -C sleep -o pid,cmd
              PID CMD
               40 sleep 600
          # pour reprendre la main : tmux attach -t maj
          ```
        ]
      ]
    ],
  ),
  rang(bloc(role: "retenir", taille: px(25))[Le réflexe][
    Ouvrir tmux *avant* de lancer quoi que ce soit de long, sur sa machine comme sur un serveur : un processus déjà lancé ne se rapatrie pas dans tmux.
  ]),
  source-de: link("https://man.openbsd.org/tmux#DESCRIPTION")[man tmux, DESCRIPTION],
  note: [man tmux : « Each session is persistent and will survive accidental disconnection (such as ssh(1) connection timeout) or intentional detaching ». « all sessions are managed by a single server. The server and each client are separate processes which communicate through a socket in /tmp ». tmux 3.5a (Alpine 3.22.8). Sur un serveur, on lance tmux dans la session ssh : la connexion qui tombe n’est alors qu’un client qui disparaît (cours Accès distants). La session reste jusqu’à la fin de sleep 600, ou jusqu’à tmux kill-session -t maj. Réponse au cours d’origine (digression tmux de la partie SSH) : « sessions persistantes, multiplexage des terminaux, organisation, travail collaboratif ».],
)

== Serveur, session, fenêtre, panneau <tmux-hierarchie>

#slide(repeat: 5, self => {
  let (uncover,) = utils.methods(self)
  let boite(titre, couleur, corps, fond: c.fond) = block(width: 100%, stroke: px(2) + couleur, radius: px(10), fill: fond,
    inset: (x: px(12), y: px(10)), stack(spacing: px(10), text(size: px(24), weight: 600, fill: couleur, titre), corps))
  let panneau(nom) = block(width: 100%, height: px(96), fill: c.nuit, radius: px(6),
    align(center + horizon, text(font: mono, size: px(24), fill: c.texte-term, nom)))
  let fenetre(nom, panneaux) = uncover("3-", boite(nom, c.ardoise, uncover("4-",
    grid(columns: (1fr,) * panneaux.len(), column-gutter: px(8), ..panneaux.map(panneau)))))
  let client(nom, role) = uncover("5-", grid(columns: (1fr, px(90)), column-gutter: px(8), align: horizon,
    machine(distant: false, role: role, taille: px(24), nom), fleche()))
  grid(columns: (px(380), 1fr, px(520)), column-gutter: px(16), align: top,
    stack(spacing: px(24), v(px(70)),
      client([client 1], [une fenêtre de terminal]),
      client([client 2], [une autre fenêtre]),
      uncover("5-", align(center, text(size: px(20), fill: c.gris)[tous deux attachés à `admin`])),
    ),
    boite([serveur tmux (un processus de la machine)], c.appli, fond: c.espace, stack(spacing: px(12),
      uncover("2-", boite([session `admin`], c.bleu, grid(columns: (1.6fr, 1fr), column-gutter: px(10),
        fenetre([fenêtre 0 : `edition`], ([0.0], [0.1])),
        fenetre([fenêtre 1 : `journaux`], ([1.0],)),
      ))),
      uncover("2-", boite([session `perso`], c.bleu, grid(columns: (1fr, 1.6fr), column-gutter: px(10),
        fenetre([fenêtre 0 : `bash`], ([0.0],)), []))),
    )),
    stack(spacing: px(14),
      uncover("2-", note(role: "notion", taille: px(23))[*Session* : un ensemble de terminaux, un par contexte de travail ; elle survit à la déconnexion]),
      uncover("3-", note(role: "notion", taille: px(23))[*Fenêtre* : occupe tout l’écran, comme un onglet ; numérotée à partir de 0]),
      uncover("4-", note(role: "notion", taille: px(23))[*Panneau* : une découpe rectangulaire d’une fenêtre ; chacun est un terminal à part. Cible : `session:fenêtre.panneau`]),
      uncover("5-", note(role: "notion", taille: px(23))[*Clients* : plusieurs terminaux peuvent afficher la même session ; tmux s’arrête quand la dernière session est fermée]),
    ),
  )
  source[#link("https://man.openbsd.org/tmux#DESCRIPTION")[man tmux, DESCRIPTION]]
  utils.speaker-note(self: self)[Un clic par niveau : serveur, sessions, fenêtres, panneaux, puis clients. L’arbre est exactement celui que construit la diapositive suivante (sortie de list-panes : admin:0.0, admin:0.1, admin:1.0, perso:0.0). man tmux : « A session is a single collection of pseudo terminals under the management of tmux. Each session has one or more windows linked to it. A window occupies the entire screen and may be split into rectangular panes, each of which is a separate pseudo terminal. Any number of tmux instances may connect to the same session ». Diapo de référence pour le TP tmux.]
})

== Construire l’arbre en commandes <tmux-commandes>

#anime(
  rang(
    bloc(role: "pratique", poids: 1.35, taille: px(24))[Démonstration][
      #terminal(titre: [cours · ada], taille: px(19))[
          ```
          # -d : créer sans s’attacher ; -s : session ; -n : fenêtre
          $ tmux new -d -s admin -n edition
          # -h : coupe en deux panneaux côte à côte
          $ tmux split-window -h -t admin:edition
          $ tmux new-window -t admin -n journaux
          $ tmux new -d -s perso
          $ tmux ls
          admin: 2 windows (created Tue Dec  8 08:35:39 2026)
          perso: 1 windows (created Tue Dec  8 08:35:39 2026)
          $ tmux list-panes -a -F '#{session_name}:#{window_index}.#{pane_index} #{window_name}'
          admin:0.0 edition
          admin:0.1 edition
          admin:1.0 journaux
          perso:0.0 bash
          ```
      ]
    ],
    bloc(taille: px(24))[Lire la sortie][
      - `tmux ls` : une ligne par session, avec son nombre de fenêtres
      - `list-panes -a` : tous les panneaux de toutes les sessions ; `-F` choisit les champs
      - `admin:0.1` : session `admin`, fenêtre 0, panneau 1 ; la même écriture sert de *cible* (`-t`)
      - La fenêtre de `perso`, sans nom donné, porte le nom du programme qu’elle exécute : `bash`
    ],
  ),
  source-de: link("https://man.openbsd.org/tmux#COMMANDS")[man tmux, COMMANDS],
  note: [Sorties de shell/cm/rejouer-tmux.sh (tmux 3.5a, Alpine 3.22.8). new est l’alias de new-session. Les dates de création viennent de l’horloge du serveur. Ces commandes, tapées hors de tmux, s’adressent au serveur tmux de l’utilisateur (socket /tmp/tmux-1000/default) ; tapées dans tmux, elles agissent sur la session courante.],
)

== Au clavier : le préfixe Ctrl+b <tmux-clavier>

#anime(
  rang(
    bloc(taille: px(25))[Dans tmux : préfixe, puis une touche][
      - On presse #touche[Ctrl+b], on relâche, puis la touche : « préfixe d » = #touche[Ctrl+b], puis #touche[d]
      - `d` : se *détacher* ; la session continue · `c` : nouvelle fenêtre · `,` : la renommer
      - `n` / `p` : fenêtre suivante / précédente · `0` à `9` : aller à une fenêtre
      - `%` : couper gauche / droite · `"` : couper haut / bas · flèches : changer de panneau
      - `z` : agrandir le panneau (et revenir) · `x` : fermer le panneau · `?` : toutes les touches
    ],
    bloc(role: "pratique", taille: px(25))[Hors de tmux : le cycle de vie][
      - `tmux new -s admin` : créer la session et s’y attacher
      - `tmux ls` : lister les sessions
      - `tmux attach -t admin` : se rattacher, même après une coupure
      - `tmux attach -t admin -r` : regarder sans pouvoir taper (lecture seule)
      - `tmux kill-session -t admin` : fermer la session et ses programmes
    ],
  ),
  source-de: link("https://man.openbsd.org/tmux#DEFAULT_KEY_BINDINGS")[man tmux, DEFAULT KEY BINDINGS],
  note: [Touches relevées dans la section DEFAULT KEY BINDINGS de man tmux 3.5a ; les touches ont aussi été relues avec tmux list-keys (Debian 13). Attention à une confusion fréquente : % coupe en deux panneaux côte à côte (gauche et droite), " en deux panneaux superposés (haut et bas). Préfixe : puis une commande ouvre l’invite de tmux : chaque touche a sa commande longue (split-window -h pour %). Partage : deux personnes connectées au même compte s’attachent à la même session et voient la même chose ; -r est un alias de -f read-only,ignore-size : seules les touches de détachement agissent (man tmux, attach-session).],
)

== Piloter tmux par script : send-keys, capture-pane <tmux-script>

#anime(
  rang(
    bloc(role: "pratique", poids: 1.3, taille: px(24))[Taper et lire dans un panneau, sans s’y attacher][
      #terminal(titre: [cours · ada], taille: px(19))[
          ```
          # taper une commande dans la fenêtre « journaux »
          $ tmux send-keys -t admin:journaux 'hostname; whoami' Enter
          # lire ce que le panneau affiche (ses quatre premières lignes)
          $ tmux capture-pane -p -t admin:journaux | head -n 4
          ada@cours:~$ hostname; whoami
          cours
          ada
          ada@cours:~$
          ```
      ]
    ],
    bloc(taille: px(24))[À quoi ça sert][
      - `send-keys` envoie des touches comme si on les tapait ; `Enter` est le nom d’une touche
      - `capture-pane -p` écrit le contenu du panneau sur la sortie standard
      - Usage : préparer un poste de travail, lancer une tâche dans une session qui survivra, vérifier un résultat depuis un script
    ],
  ),
  source-de: link("https://man.openbsd.org/tmux#send-keys")[man tmux, send-keys et capture-pane],
  note: [Sortie réelle (shell/cm/rejouer-tmux.sh, tmux 3.5a). capture-pane -p : « the output goes to stdout » ; sans -p, le contenu va dans un tampon de tmux. Le panneau a autant de lignes que la fenêtre, vides pour la plupart : head -n 4 ne garde que le début (la version du cours Accès distants filtrait les lignes vides par `grep -v "^$"`, une expression régulière, enseignée après ce module). -J recolle les lignes qu’un panneau étroit a coupées (corrigé de l’exercice). Ces deux commandes permettent aussi de tester un TP tmux sans terminal attaché.],
)

== Configurer tmux : \~/.tmux.conf <tmux-conf>

#anime(
  rang(
    bloc(role: "pratique", poids: 1.25, taille: px(24))[Le fichier, puis la vérification][
      #terminal(titre: [cours · ada], taille: px(19))[
          ```
          $ cat ~/.tmux.conf
          set -g mouse on
          set -g history-limit 50000
          setw -g mode-keys vi
          set -g base-index 1
          setw -g pane-base-index 1
          bind | split-window -h
          bind _ split-window -v
          $ tmux new -d -s essai
          $ tmux show -g base-index; tmux show -gw mode-keys
          base-index 1
          mode-keys vi
          $ tmux list-keys -T prefix '|'
          bind-key -T prefix | split-window -h
          $ tmux list-keys -T prefix _
          bind-key -T prefix _ split-window -v
          ```
      ]
    ],
    bloc(taille: px(24))[Une habitude par ligne][
      - `mouse on` : cliquer pour choisir un panneau, faire défiler à la molette
      - `history-limit` : lignes gardées par panneau (2 000 par défaut)
      - `mode-keys vi` : le *mode copie* (préfixe `[`) se parcourt avec les touches de Vim ; `/` cherche, Espace puis Entrée copient, `q` sort ; préfixe `]` colle
      - `base-index 1` : fenêtres numérotées à partir de 1
      - `|` et `_` : des touches qui *dessinent* la coupure ; `%` et `"` restent
    ],
  ),
  source-de: link("https://man.openbsd.org/tmux#OPTIONS")[man tmux, OPTIONS et WINDOW AND PANE COMMANDS],
  note: [Lu au démarrage du serveur tmux ; à chaud : préfixe : puis source-file \~/.tmux.conf. Sortie réelle (shell/cm/rejouer-tmux.sh, tmux 3.5a). list-keys -T prefix suivi d’une touche : la commande liée à cette touche ; % et " gardent split-window -h et split-window (tmux list-keys -T prefix %). La version du cours Accès distants filtrait toute la table par grep -E, une expression régulière, enseignée après ce module. Touches du mode copie en mode vi d’après man tmux : begin-selection (Espace), copy-pipe-and-cancel (Entrée : c’est la commande que list-keys -T copy-mode-vi montre dans tmux 3.5a, le tableau du manuel écrit encore copy-selection-and-cancel ; sans commande de tube, option copy-command vide, elle copie dans le tampon de tmux), search-forward (/), cancel (q) ; v ne sélectionne pas, il bascule la sélection rectangulaire : le commentaire du fichier du site (« v to select, y to yank ») était faux. « \_ » plutôt que « - » : la touche - est déjà liée par défaut (supprimer le dernier tampon copié). Aller plus loin (hors cadre) : tmuxp décrit une session complète dans un fichier YAML.],
)

== À vous : tmux <exercice-tmux>

#anime(
  rang(bloc(role: "question", taille: px(27))[À vous, sur une machine avec tmux][
    + Créez, sans vous y attacher, une session `atelier` dont la première fenêtre s’appelle `edition`, coupée en deux panneaux côte à côte
    + Ajoutez une fenêtre `surveillance` qui exécute `top`
    + Listez les panneaux de la session, avec la commande qui tourne dans chacun
    + Sans vous attacher, faites taper `echo bonjour depuis le panneau de droite` dans le panneau de droite d’`edition`, puis lisez ce qu’il affiche
    + Fermez brutalement votre terminal : que reste-t-il ? Comment reprendre ?
  ]),
  note(role: "pratique")[Prérequis : le paquet `tmux` ; `man tmux`, section FORMATS, pour le nom du champ « commande en cours ».],
  note: [À faire en direct, une question par clic ; dans le terminal d’une page du cours (la VM a tmux) ou sur sa machine. Laisser chercher avant de passer au corrigé.],
)

== À vous : tmux, corrigé (1/2)

#corriges(
  note: [Sorties réelles (tmux 3.5a). -s de list-panes : tous les panneaux de la session ciblée. pane\_current\_command : le programme au premier plan du panneau. La question reste affichée ; un clic par réponse.],
  (1, [Session `atelier`, fenêtre `edition` coupée en deux côte à côte],
    reponse(terminal(titre: none, taille: px(19))[```
  $ tmux new -d -s atelier -n edition
  $ tmux split-window -h -t atelier:edition
  ```])),
  (2, [Une fenêtre `surveillance` qui exécute `top`],
    reponse(terminal(titre: none, taille: px(19))[```
  $ tmux new-window -t atelier -n surveillance top
  ```])),
  (3, [Les panneaux, avec la commande qui tourne dans chacun],
    reponse(terminal(titre: none, taille: px(19))[```
  $ tmux list-panes -s -t atelier -F '#{window_index}.#{pane_index} #{window_name} #{pane_current_command}'
  0.0 edition bash
  0.1 edition bash
  1.0 surveillance top
  ```])),
)

== À vous : tmux, corrigé (2/2)

#corriges(
  note: [Sortie réelle (shell/cm/rejouer-tmux.sh, tmux 3.5a). Sans -J, la ligne de commande, plus large que le panneau (39 colonnes), apparaît coupée en deux. Question 5 : la session survit à la fermeture du terminal (diapositive « tmux : un serveur qui garde les terminaux ») ; top tourne toujours.],
  (4, [Taper une commande dans le panneau de droite d’`edition`, puis lire ce qu’il affiche],
    reponse(terminal(titre: none, taille: px(19))[```
  $ tmux send-keys -t atelier:edition.1 'echo bonjour depuis le panneau de droite' Enter
  # -J : recolle les lignes coupées par la largeur du panneau
  $ tmux capture-pane -pJ -t atelier:edition.1 | head -n 3
  ada@cours:~$ echo bonjour depuis le panneau de droite
  bonjour depuis le panneau de droite
  ada@cours:~$
  ```])),
  (5, [Fermez brutalement votre terminal : que reste-t-il ? Comment reprendre ?],
    reponse(terminal(titre: none, taille: px(19))[```
  # tout : la session et ses programmes appartiennent au serveur tmux
  $ tmux ls
  atelier: 2 windows (created Tue Dec  8 08:35:41 2026)
  $ tmux attach -t atelier
  ```])),
)

// ======================================================================
= Pour la suite

== Pour la suite

#slide[
  #note(role: "retenir", taille: px(30))[tmux : un serveur garde sessions, fenêtres et panneaux ; fermer la fenêtre n’est qu’un détachement.]
  #v(px(24))
  #note(role: "pratique", taille: px(28))[TP : « Travailler dans tmux ». Sur un serveur, on lance tmux dans la session ssh : cours Accès distants.]
  #v(px(24))
  #note(role: "retenir", taille: px(28))[Suite : #module-ref(suivant).]
  #speaker-note[Le récapitulatif de l’ancien cours (une ligne) ; le TP « Travailler dans tmux » est dans shell/tp/tmux.]
]

#cloture(illustration: "tube")[Merci][Des questions ?][Jean-Mathieu Chantrein][Supports : github.com/jmchantrein/cours]
#speaker-note[Page de clôture, dans le même design que la couverture.]
