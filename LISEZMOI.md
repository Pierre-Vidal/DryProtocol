# Dry Protocol

Un camion de guerre, une file de remorques armées, et tout le désert à tes trousses.

- `index.html`, `js/`, `style.css` : la version web d'origine.
- `godot/` : la version Godot 4.2 en voxel 3D. Ouvre `godot/project.godot` et lance avec F5.
- `outils/` : ce qui fabrique les modèles, les sons et les réglages.

## Version Godot

Le mode principal est converti : 15 remorques à 5 niveaux, toutes disponibles à chaque partie, combos, ennemis, événements, Léviathan, mode sans fin, option physique.
Pas encore convertis : zombies, tutoriel, carnet des combos (leurs modèles sont déjà faits).

Commandes : Q et D, flèches ou souris pour tourner, Espace ou clic pour le boost, S pour freiner, Échap pour la pause, M pour le son, F11 pour le plein écran, Tab pour la carte en aventure.

**À la manette** (Xbox, ou PlayStation) : le stick dit où aller, RT boost, LT frein, View ouvre la carte, Menu met en pause. A parle aux gens et valide, B revient. Pour choisir un wagon : X à gauche, Y en haut, B à droite, A relance. Les touches écrites à l'écran changent toutes seules entre clavier et manette. Le code est dans `godot/interface/manette.gd`.

**Le sol** est en voxel : plat presque partout, avec de petites bosses et de petits creux. Ils ne changent pas la conduite, sauf les falaises de l'aventure, qui bloquent tout le monde. Les réglages sont dans `godot/jeu/terrain.gd`.

**Le garage.** Chaque ennemi détruit rapporte des pièces, gardées même si on perd. Elles achètent des améliorations du camion qui restent pour toutes les parties. Noms, effets et prix sont dans `LISTE`, en haut de `godot/jeu/garage.gd`.

**Le hub.** On commence avec un camion tout cassé, sans boost. Le mécano, dans son garage, pose le boost ; il sert à casser les planches qui ferment la route. Derrière : huit personnes, leurs armes, et la grande porte pour partir. La carte est dans `godot/hub/hub.json` et se change dans l'éditeur du hub. Ce que disent les gens est dans `godot/hub/dialogues`, les petites phrases des passants dans `godot/hub/passants.txt`. Le dessin du mécano se pose dans `godot/dessins/gens/mecano.png`, son décor dans `godot/dessins/lieux/mecano.jpg`.

**L'arrivée.** La première fois, un petit film : le camion est pris dans une tempête, passe entre deux collines et arrive au hub. Entrée le passe. Son terrain est dans `godot/hub/arrivee.json`, ses phrases en haut de `godot/principal.gd` (`REPLIQUES`). « Recommencer à zéro » le rejoue.

**La Reine** habite à l'écart. Quinze drones entourent le camion au contrôle : on s'arrête, ils analysent, puis ils laissent passer. Sinon, ils tirent. Le code est dans `godot/jeu/essaim.gd` ; l'endroit est le repère « Contrôle des drones » de l'éditeur du hub.

**L'aventure est un roguelike.** Dans le hub, le camion est toujours seul : les wagons de la mission attendent à la grande porte. Elle s'ouvre, le convoi passe, et on arrive de l'autre côté par la même porte, qui claque derrière nous : on ne revient pas. Entrée ou Échap passe la scène (`_sors` et `_scene`, dans `godot/principal.gd`). Le but est de survivre le plus longtemps possible et de découvrir des choses. À chaque départ, on choisit une première arme parmi trois tirées au hasard dans celles qu'on a (mitrailleuse, obusier et mines au début, plus celles gagnées chez les gens), et le désert est tout neuf : falaises, routes et trouvailles sont tirées au sort sur une carte de 9 cases sur 6 (A1 à F9). Seuls les 16 endroits restent à la même place. La carte se découvre en roulant. À la grande porte, on choisit sa carte : la deuxième se gagne en abattant le Léviathan, mais elle est indisponible dans la démo (`_cartes`, dans `godot/interface/interface.gd`).

**Le Léviathan** arrive au bout de 4 minutes, et le sol tremble 30 secondes avant. Quand on l'abat, le voyage continue et un autre arrive 3 minutes plus tard, avec un wagon de plus. Chaque Léviathan abattu multiplie le nombre d'ennemis, leurs points de vie et leurs dégâts : c'est exponentiel. Tout se règle dans `TBOSS`, `BOSS_PAUSE`, `BOSS_PV` et `PAR_BOSS`, dans `godot/jeu/reglages.gd`.

Quand le convoi est détruit, on perd ses wagons. On garde les pièces, les armes gagnées, les découvertes (22 en tout) et le record de survie. Les ennemis durcissent avec le temps et avec la distance (`danger`, `durete`, `force` et `foule`, dans `godot/jeu/partie.gd`), et une grosse attaque arrive toutes les minutes environ (`_patrouilles`, dans `godot/jeu/ennemis.gd`).

**Les trouvailles** : cache de pillards, citerne, radio, convoi abandonné, autel des os, coffre enterré. Elles sont décrites en haut de `godot/jeu/trouvailles.gd`.

**Les missions** se prennent en parlant aux gens du hub, et se font dans le désert : détruire, récupérer, ou transporter un wagon spécial. La mission est écrite en haut de l'écran, et le chemin est tracé sur la carte. Quand elle est réussie, la personne appelle par radio, et son arme rejoint tout de suite le convoi. Les missions et les endroits sont décrits dans `godot/jeu/lieux.gd`, leur déroulement dans `godot/jeu/missions.gd`, la carte dans `godot/jeu/carte.gd`. Le lance-missiles n'est pas proposé en aventure : il attend le navire militaire, dont la place est prête au sud du hub.

**Les ennemis** passent partout où le camion passe : ils suivent la même règle que lui (`godot/jeu/chemin.gd`). S'il y a deux chemins, une partie arrive par l'autre côté. Leur nombre en aventure se règle dans `_patrouilles`, dans `godot/jeu/ennemis.gd`.

**Les artilleurs** restent loin et tirent des obus par-dessus les falaises, à partir d'une minute et demie. Une flèche orange montre où ils sont, un cercle rouge où l'obus tombe. Si on tourne en rond au même endroit plus de 14 secondes, ils viennent plus tôt, plus nombreux, et visent mieux (`_surveille` et `_artilleurs`, dans `godot/jeu/ennemis.gd`).

**Le sang** gicle quand un ennemi meurt, tache le sol et le convoi, et s'efface petit à petit. Les couleurs sont dans `SANG`, dans `godot/jeu/reglages.gd`.

**La tempête de sable** dure 28 secondes. Elle cache la vue, sans toucher à la vitesse ni aux dégâts, et lave le sang du convoi.

| Dossier | Contenu |
| --- | --- |
| `godot/modeles/` | les modèles MagicaVoxel (`.vox`), lus directement par Godot |
| `godot/addons/vox/` | l'import des `.vox` |
| `godot/jeu/` | les règles : convoi, armes, éléments, ennemis, améliorations |
| `godot/rendu/` | l'affichage 3D |
| `godot/interface/` | menus, tableau de bord, sons |
| `godot/essais/` | parties jouées toutes seules pour vérifier que rien ne casse |

## L'atelier : assembler des briques

Dans Godot, l'onglet **Atelier** est en haut, à côté de 2D, 3D et Script. Tous les modèles du jeu y sont montés avec des briques. Une brique = un seul fichier MagicaVoxel : le tonneau des wagons, du kamikaze et du décor est le même `tonneau.vox`.

- **À gauche** : l'arbre des modèles (clique pour ouvrir), et dessous les pièces du modèle ouvert.
- **À droite** : les briques, rangées dans les mêmes dossiers que dans MagicaVoxel, et dessous les réglages de la pièce choisie.
- **Poser** : clique une brique, puis clique sur le modèle. Elle se colle à la face visée et se recopie de l'autre côté.
- **Déplacer** : tire une des trois flèches (rouge : côté, verte : avant/arrière, bleue : hauteur). Clique un arc pour tourner d'un quart de tour. Ctrl ou Maj + clic choisit plusieurs pièces.
- **Changer partout ou seulement ici** : une pièce qui vient d'un modèle commun est partagée. « Changer partout » la change sur tous, « Changer seulement ici » fait une exception.
- **Taille** : la même brique peut être posée plus grande ou plus petite.
- **Nouveau modèle** : il arrive dans « Mes modèles ». Clic droit dessus pour le supprimer.
- **Touches** : le bouton du même nom les montre toutes. Ctrl+S enregistre et refait les modèles concernés.

### Changer une brique dans MagicaVoxel

Le bouton **Relier à MagicaVoxel** crée une fois pour toutes un raccourci : dans MagicaVoxel, à droite, Project > DryProtocol montre les briques du projet. Ce sont les vrais fichiers, pas des copies.
Ouvre une brique, change-la, enregistre : tous les modèles qui s'en servent sont refaits (Godot doit être ouvert). Si tu agrandis la boîte, garde la pièce au milieu.

**Tailles impaires.** Chaque brique a une largeur et une profondeur impaires (9, 11, 35…) : il y a donc toujours une rangée de cubes pile au milieu. Fais pareil pour tes nouvelles briques. La hauteur est libre.

Tu peux aussi renommer ou déplacer un `.vox` d'un dossier à l'autre pendant que Godot est ouvert : les modèles suivent. Un `.vox` ajouté dans un dossier devient une nouvelle brique.

**Couleurs.** Toutes les briques ont la même palette, rangée par familles : gris, bruns, rouges, jaunes, verts, bleus, puis métaux et lumières. Les trois lignes du haut sont les couleurs de peinture : elles ont l'air normales, mais chaque modèle peut les changer (la tôle d'un wagon, son liseré, la finition dorée du niveau 5). Pour une partie qui ne doit jamais changer, prends une couleur plus bas. La liste est dans `godot/briques/palette.json`.

| Dossier | Contenu |
| --- | --- |
| `godot/briques/` | les briques, un `.vox` chacune : armes, véhicules, pièces, chargement, personnages, décor, butin, icônes, blocs |
| `godot/assemblages/` | la liste des pièces de chaque modèle. `_niveau3` et `_niveau5` sont le blindage commun aux 15 wagons |
| `godot/atelier/` | l'outil |

Ne retouche pas directement `godot/modeles/` : ces fichiers sont fabriqués par l'atelier. Si tu le fais quand même, l'atelier garde ta version et te demande avant de la remplacer.

    godot --headless --path godot --script res://atelier/assembler.gd     refait tout sans ouvrir l'éditeur
    godot --path godot res://essais/atelier.tscn                          essai automatique de l'atelier
    godot --headless --path godot --script res://essais/passage.gd        les ennemis arrivent-ils partout ? (-- etroit : passages serrés)
    godot --headless --path godot --script res://essais/defi.gd           mesure la difficulté
    godot --headless --path godot --script res://essais/rond.gd           mesure ce que gagne un joueur qui tourne en rond
    godot --path godot res://essais/fluide.tscn -- foule=70               mesure la fluidité avec beaucoup d'ennemis
    godot --path godot res://essais/manette.tscn                          joue du menu au désert, rien qu'à la manette
    python outils/generer.py              refait les 3 scènes MagicaVoxel et contrôle la symétrie et la largeur impaire de tous les modèles
    python outils/planche.py              une image avec plusieurs modèles côte à côte
    python outils/sons.py                 tous les sons
