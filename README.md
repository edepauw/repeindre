# Peinture Fraîche (titre provisoire)

Un vieil immeuble vide de 100 étages, 400 pièces, plus de 215 millions de cm² de murs. Tu as un pinceau.

Jeu Godot 4.7 (GDScript, Forward+). Tout est généré en code : géométrie, textures (shaders), sons et musique. Aucun asset externe.

## Lancer

- Double-clic sur `lancer.bat` pour jouer.
- Double-clic sur `editeur.bat` pour ouvrir le projet dans l'éditeur Godot.

Godot 4.7.2 est installé dans `C:\Users\e.depauw\Tools\Godot_v4.7.2\`.

## Contrôles

| Action | Touche |
|---|---|
| Se déplacer | ZQSD (ou WASD) |
| Courir / sauter | Maj / Espace |
| Peindre | Clic gauche maintenu |
| Interagir (portes, magasins, ascenseur, objets) | E |
| Changer d'outil | 1 à 5, molette |
| Changer de couleur | C / X |
| Bombe de peinture | B |
| Lampe torche | F |
| Pause | Échap |
| Menu de debug | F1 |

## La boucle

1. Acheter la peinture à la droguerie, en face de l'immeuble.
2. Acheter une clé chez le concierge, dans le hall.
3. Prendre l'ascenseur, ouvrir une porte, peindre (un seul passage suffit, payé au cm²).
4. Améliorer : largeur d'outil, vitesse, hauteur (escabeau, échelle, échafaudage), transport, rendement, tarif, apprentis, monte-charge, bombes.
5. Acheter l'accès aux étages suivants chez le concierge.

Mystère : des traces de pas bleues apparaissent de temps en temps, le bouton 101 de l'ascenseur s'allume au fil des étages. Qui vit au 101 ?

## Organisation

- `scripts/core` : état du jeu, économie, sauvegarde (`game.gd`), équilibrage (`balance.gd`), plan de l'immeuble (`building_layout.gd`).
- `scripts/world` : rue et façade (`city.gd`), étages (`floor_level.gd`), pièces et peinture (`paint_room.gd`), surprises, fin.
- `scripts/player` : joueur à la première personne.
- `scripts/ui` : HUD, magasins, ascenseur, menus.
- `scripts/audio` : sons et musique synthétisés.
- `shaders` : murs peints (masque), façade qui s'allume, sols, décalques.

Toutes les valeurs d'économie sont dans `scripts/core/balance.gd`.

## Tests

Test automatique de la boucle complète (sans fenêtre) :

```powershell
& "C:\Users\e.depauw\Tools\Godot_v4.7.2\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -- --shot=smoke
```

Captures d'écran sans son, fenêtre hors écran : `--audio-driver Dummy --position 6000,6000 -- --shot=room --out=captures\room.png` (scènes : `menu`, `street`, `lobby`, `room`, `shop`, `elevator`, `high`, `ending`).
