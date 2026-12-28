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

## Modifier un modèle

Ouvre le `.vox` dans MagicaVoxel et enregistre par-dessus : Godot le recharge tout seul.
Le générateur n'écrase jamais un modèle retouché à la main (sauf avec `--force`).

    python outils/generer.py              tous les modèles, avec contrôle de symétrie
    python outils/sons.py                 tous les sons
    node outils/donnees_vers_godot.js     reprend les réglages de js/donnees.js
