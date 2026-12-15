# Bezerk: game design

## Core loop

Robots keep arriving from the edge of the arena. Move, aim, and shoot them before they reach you; pick up the health they drop; survive as long as you can.

## Controls

| Action | Keyboard | Gamepad |
| --- | --- | --- |
| Move | W A S D | Left stick / d-pad |
| Aim and fire | Arrow keys | Right stick |

Aiming fires automatically, one bullet every 0.5 s, and shows a crosshair in the direction you're aiming.

## The player

- 200 health, shown on a bar over you. Moves at 300 px/s.
- Bullets do 25 damage. At 0 health the game stops.

## Robots

- **Shooty bot**: 50 health (two hits). Chases you along the navigation mesh at 250 px/s, slowing to 100 within 200 px; its turret tracks you and fires bullets back. Always drops a health pickup when destroyed.
- **Boom bot**: 50 health. Chases you at 150 px/s; when it gets close it lights a fuse and explodes, doing 100 damage minus the distance in pixels (at least 2) to everything nearby.
- One of the two spawns at a random point on the arena's edge each time the spawn timer fires.

## Pickups

- **Health**: heals 25, never past your maximum.

## The arena

A tile map of walls. Bullets scar the wall tiles they hit.

## Not yet

- A score, waves or difficulty ramp; a title screen, game over screen and restart.
- A pause menu with a volume slider (every game needs one), and sound.
- Tier 2 loot.
