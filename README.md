# Game 1

Graybox prototype of a horror roguelike. Godot 4.8, GDScript, placeholder boxes only.

Open `project.godot` in Godot 4.8 and press F5. Everything is played with the mouse.

## A run

Three maps, each a board of 8 steps and a boss. The squad, its wounds and the bag carry over from map to map.
Health only comes back from items and story cards. Dead characters drop weapon and armor; their abilities are gone.

## Where things are

| File | What it holds |
| --- | --- |
| `scripts/db.gd` | All content and numbers: maps, archetypes, characters, weapons, armor, items, abilities, monsters, story cards, recipes |
| `scripts/run.gd` | One run: map layout, squad, bag, rewards, difficulty (`threat`) |
| `scripts/battle.gd` | Combat rules, without graphics |
| `scripts/battle_view.gd`, `map_board.gd`, `camp.gd`, `main.gd` | Screens |
| `scripts/autoplay.gd` | Plays runs by itself and prints balance numbers |

## Keys when run from the editor

F test fight, B boss fight, 1 easy fight, 2 hopeless fight, M map, C squad screen, E survivor card, R rewards,
N skip to the end of the current map, T autoplay report, A auto-plan, Space start or play the round.
