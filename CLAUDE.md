# CLAUDE.md

**Bezerk**: a top-down 2D twin-stick shooter in Godot 4.7. You move with one stick (WASD) and shoot with the other (the arrow keys); robots spawn round the edge of the arena and come for you. The game design is in `design.md`, the premise in `story.md`.

## Environment

- Windows 11. Godot binaries are in the repo root (git-ignored): `Godot_v4.7.2-stable_win64.exe` (editor) and `Godot_v4.7.2-stable_win64_console.exe` (use this one for checks). The project was made in 4.2/4.3 and moved to 4.7.2 on 2026-12-15.
- **Scratch files go in `tmp/`** (the user's rule): probe scripts, screenshots, logs, patch files. It's git-ignored and has a `.gdignore` (Godot doesn't import it); never use a folder outside the repo. **Reusable tool scripts live in `tools/`** (kept in git, out of the build): `tools/apply.pl TARGET PATCH` applies `@@@OLD`/`@@@NEW`/`@@@END` blocks.
- Git: commit only when the user asks. **Every commit updates `CHANGELOG.md`** (the user's rule): move what the commit does into it, in the player's terms, and commit it too.

## Commands

```sh
# Import / parse check (run after adding a class_name script)
./Godot_v4.7.2-stable_win64_console.exe --headless --path . --import 2>&1 | grep -iE "error|warn"

# Gameplay checks: moving, aiming and firing (the crosshair), a shooty bot hit twice dies and drops a
# health pickup, a boom bot next to you lights its fuse and its explosion hurts you, healing is capped,
# dying pauses the game. Exit 1 on failure. Takes a few seconds.
./Godot_v4.7.2-stable_win64_console.exe --headless --path . -s tests/sim.gd > tmp/sim_out.txt 2>&1

# Windows build: the sim, then build\windows\Bezerk.<stamp>.exe
powershell -File build.ps1          # -SkipTests to skip the sim
```

Writing sim checks:
- The sim instances `level/gameboard.tscn` itself and **stops its spawn `Timer`**, then places enemies with `spawn(path, at)` (which sets `target`). Add a section per feature, `await` it from `_run()`.
- Bullets, pickups and dropped loot are added to `root`, not the gameboard: count them with `count_in_root(script_path)`.
- The player's fire rate is wall-clock time (`last_shot` vs `Time.get_unix_time_from_system()`): set `dude.last_shot = 0.0` before a shot you want to happen now.
- Fire timers by hand (`timer.timeout.emit()`) rather than waiting them out.

## Code layout

- `level/gameboard.tscn` / `gameboard.gd`: the main scene. The `TileMap` (walls, in group `navigation`), `MyDude`, a `NavigationRegion2D`, the spawn `Timer` and `Spawn` path (`%SpawnFollow`: each tick a random enemy from `enemies` at a random point on it, targeting the player), the FPS label.
- `script/TileMap.gd`: walls react to bullets: `handle_projectile` swaps the hit tile's atlas coords to (7, 0) (damaged) unless it's (2, 0). Uses the deprecated `TileMap` node (layer 0).
- `player/my_dude.gd`: the player (`CharacterBody2D`): `ui_left/right/up/down` move, `ui_shoot_*` aim and fire `projectile/bullet.tscn` every `shoot_speed` seconds; `Crosshair` 150 px out along the aim. `handle_projectile({"damage": n})` (negative heals, capped at `max_health`); at 0 health the tree pauses.
- `enemy/shooty_bot.gd`: follows you on its `NavigationAgent2D` (slows to 100 within 200 px), turret aims at you and fires enemy bullets on its `ShootingTimer`; on death its `LootTable` drops (tier 1 at 100%).
- `enemy/boom_bot.gd`: follows you; its `DetectionBox` starts `%ExplodeTimer`; the blast hurts every body in `%HurtBox` by 100 minus the distance (at least 2).
- `projectile/bullet.gd` (`MTDProjectile`): moves straight, calls `handle_projectile({"damage": 25, "collision": c})` on what it hits, then frees itself. `set_enemy_projectile()` switches its layers to hit the player instead of enemies.
- `pickups/health_pickup.gd`: heals 25 on touch. `shared/loot_table.gd` (`LootTable`): `drop(pos)` rolls `tier_1_drop_chance`.
- `ui/HealthBar.gd` (`MTDBar`): a ProgressBar, `set_by_current_and_max()`. `ui/Calibrate.gd`: a stick-calibration screen (shows each stick's extremes).
- Anything that takes damage has `handle_projectile(dict)`: that's the damage interface.

Physics layers (`project.godot`): 1 walls, 2 player, 3 enemies, 4 projectiles, 5 enemy projectiles, 6 pickups.

## Assets

- Art is the user's own Aseprite files in `asset/` (`.ase` sources beside the exported `.png`s; the `.ase` files are left out of the build). Any third-party art or sound must be free or free with attribution, one folder each with an `ATTRIBUTION.txt` (the `find-models` / `find-sounds` skills).
