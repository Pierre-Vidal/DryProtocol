# DryProtocol (Convoi Furie)

Un camion de guerre, une file de remorques armées, et tout le désert à tes trousses.

- `index.html`, `js/`, `style.css` : la version web d'origine.
- `godot/` : la version Godot 4.2 en voxel 3D. Ouvre `godot/project.godot` et lance avec F5.
- `outils/` : ce qui fabrique les modèles, les sons et les réglages.

## Version Godot

Le mode principal est converti : 16 remorques à 5 niveaux, combos, ennemis, événements, Léviathan, mode sans fin, option physique.
Pas encore convertis : aventure, zombies, tutoriel, carnet des combos (leurs modèles sont déjà faits).

Commandes : Q et D, flèches ou souris pour tourner, Espace ou clic pour la nitro, S pour freiner, Échap pour la pause, M pour le son, F11 pour le plein écran.

| Dossier | Contenu |
| --- | --- |
| `godot/modeles/` | les modèles MagicaVoxel (`.vox`), lus directement par Godot |
| `godot/addons/vox/` | l'import des `.vox` |
| `godot/jeu/` | les règles : convoi, armes, éléments, ennemis, améliorations |
| `godot/rendu/` | l'affichage 3D |
| `godot/interface/` | menus, tableau de bord, sons |
| `godot/essais/` | parties jouées toutes seules pour vérifier que rien ne casse |

## L'atelier : assembler des briques

Dans Godot, l'onglet **Atelier** est en haut, à côté de 2D, 3D et Script. Le camion, les 16 wagons, les tourelles et les wagons du Léviathan y sont montés avec des briques (châssis, roues, canons, pics, lumières...).

- **Poser** : clique une brique à gauche, puis clique sur le modèle. Elle se colle à la face visée et se recopie de l'autre côté.
- **Déplacer** : tire la pièce, ou flèches et Page haut/bas. R, T, Y tournent, M coupe la symétrie, Suppr enlève, Ctrl+Z annule.
- **Changer partout ou seulement ici** : une pièce qui vient de la base est partagée. « Changer partout » la change sur tous les wagons, « Changer seulement ici » fait une exception.
- **Modifier** ouvre la brique dans MagicaVoxel. Enregistre par-dessus : tous les modèles qui l'utilisent sont refaits. Si tu agrandis la boîte, garde la pièce au milieu.
- **Variante** copie une brique sous un autre nom, pour la changer sans toucher aux autres modèles.
- **Ctrl+S** enregistre et refait les modèles concernés.

Ajouter une brique : pose un `.vox` dans un dossier de `godot/briques/`. Les couleurs violette et verte des briques prennent la couleur et le liseré du modèle.

| Dossier | Contenu |
| --- | --- |
| `godot/briques/` | les briques, un petit `.vox` chacune |
| `godot/assemblages/` | la liste des pièces de chaque modèle. `_niveau3` et `_niveau5` sont le blindage commun aux 16 wagons |
| `godot/atelier/` | l'outil |

Ne retouche pas directement `godot/modeles/wagons/...` : ces fichiers sont fabriqués par l'atelier. Si tu le fais quand même, l'atelier garde ta version et te demande avant de la remplacer.

    godot --headless --path godot --script res://atelier/assembler.gd     refait tout sans ouvrir l'éditeur
    godot --path godot res://essais/atelier.tscn                          essai automatique de l'atelier

## Les autres modèles

Ennemis, zombies, décor, objets et icônes ne sont pas en briques. Ouvre le `.vox` dans MagicaVoxel et enregistre par-dessus : Godot le recharge tout seul.
Le générateur n'écrase jamais un modèle retouché à la main (sauf avec `--force`).

    python outils/generer.py              ces modèles, avec contrôle de symétrie
    python outils/briques.py              recrée les briques et assemblages qui manquent, sans toucher aux autres
    python outils/sons.py                 tous les sons
    node outils/donnees_vers_godot.js     reprend les réglages de js/donnees.js
