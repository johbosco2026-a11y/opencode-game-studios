# Phase 1 Vertical Slice — Sources and Provenance

Status: **vertical slice loop complete and verified** (2026-09-30)

## What Phase 1 is

Prove one complete loop in Godot 4.7: spawn, move, aim, shoot, take damage, die,
respawn, collect. Everything else is deferred.

## Engine

- Godot `4.7.stable.custom_build.5b4e0cb0f` at
  `C:\Godot\bin\godot.windows.editor.x86_64.console.exe`
- GDScript, Forward+, Jolt Physics, 120 Hz physics tick, 22.0 gravity
- Not on `PATH` — invoke by absolute path, or use the `commands.run` /
  `commands.test` entries in `project.yaml`

## Primary source: official `3d/platformer` demo

- Archive: `godot-demo-projects-4.7-6ad6167.zip` →
  `godot-demo-projects-4.7-6ad6167/3d/platformer/`
- Staging copy: `C:\Users\Admin\Documents\kangawa\claude\_scratch\platformer`
- License: CC-BY, Godot Engine contributors. Upstream README preserved at
  `docs/provenance/platformer-3d-demo-README.md`.
- Asset Library: <https://godotengine.org/asset-library/asset/2748>

This demo is **already a complete third-person shooter**. It was chosen over
writing a controller from scratch because it supplies a proven
`CharacterBody3D` controller, a spring-arm follow camera, a hitscan-free bullet
projectile, a patrolling enemy with a health bar, an arena stage, and six sound
effects — i.e. the entire Phase 1 loop, already working.

### Lifted as-is, then modified for combat

The `player/`, `enemy/`, `game.tscn` and `player/bullet/` files listed below were
lifted unchanged and have since been edited to add the hit/hurt contract. See
[Second source](#second-source-tutorial_library-upgrade-patterns) for what each
change was and why.

| Path | Contents |
|---|---|
| `game.tscn` | Main scene: stage, player, 4 enemies, 72 coins, touch UI, spawner, HUD |
| `player/` | `player.gd`, `player.tscn`, `player.glb`, follow camera, bullet, 2 sounds |
| `enemy/` | `enemy.gd`, `enemy.tscn`, `enemy.glb`, 3 sounds |
| `coin/` | `coin.gd`, `coin.tscn`, material, sound |
| `stage/` | GridMap level, `grid_map.scn`, materials, skybox shader, 18 + 7 binary mesh resources, 4 `.tres` |
| `touch_screen_ui/` | Virtual joystick (add-on by Marco Fazio Random) |
| root | `particle.webp`, `particle_material.tres`, `default_bus_layout.tres`, `icon.webp` |

`player.glb` (animations: `idle`, `run`, `walk`, `jump`, `falling`, `shooting`,
`shooting_standing`, `RESET`) and `enemy.glb` (`idle`, `walk`, `impact`, `RESET`)
are the robot characters. `screenshots/` holds the upstream screenshot.

## Why the game content sits at the repo root, not in `src/`

Recorded formally as `docs/architecture/adr-0001-game-content-layout.md`
(`Status: Proposed` — the user or `technical-director` moves it to `Accepted`).
The short version:

CCGS maps the Godot code root to `src/`, and `project.godot` must be at the repo
root. Unlike Unity and Unreal, Godot imposes no build constraint on the code root
— `res://` resolves anywhere under the project root — so `src/` is a convention
here, not a compiler requirement. The blocker is the demo's storage format.

The 25 stage mesh files under `stage/collision/` and `stage/meshes/` are
**binary** `.res` resources (verified: 25 of 25 carry the `RSRC` magic). Each
embeds absolute `res://` strings — a self-path plus
`res://stage/tile_material.tres`. Godot's binary format is length-prefixed, so a
longer replacement path shifts byte offsets and corrupts the file. Confirmed: 43
embedded references across 25 `.res` files, all of which would need rewriting.

The four `.tres` files already at the stage root (`tiles.tres`,
`tile_material.tres`, `collision/box.tres`, `collision/trunk.tres`) are text and
were not a factor.

Repathing the binary meshes requires re-saving each in the editor, which is real
work with real regression risk on a known-good scene. Phase 1 therefore keeps
content at the repo root — the same layout as every official Godot demo — and
`src/` remains free for new code. The correct fix is a scripted binary→text
(`.res`→`.tres`) conversion in a later phase; that supersedes the ADR rather
than amending it.

## Second source: `tutorial_library` upgrade patterns

- Location: `C:\Users\Admin\Documents\tutorial_library`
- Upgraded in place: the weapon/reload model, the hit/hurt damage contract, the
  damage indicator, the camera shake, the health bar, and the enemy spawner.
  Rejected in place: the third-person camera and the virtual joystick, since the
  demo already ships a spring-arm follow camera and a joystick add-on, and
  replacing working systems with tutorial versions is a regression risk with no
  Phase 1 benefit.

| `src/` path | Origin | Notes |
|---|---|---|
| `combat/hurt_box.gd` | hit/hurt box pattern | Health, i-frames, `hurt`/`died` |
| `combat/hit_box.gd` | hit/hurt box pattern | Added `auto_apply` for enemy bodies |
| `combat/projectile.gd` | weapon pattern | Replaces the demo's `bullet.gd` |
| `combat/player_combat.gd` | `3D/create_gun` | Replaces the inline shooting in `player.gd` |
| `weapons/gun_config.gd` | `3D/cooldown_and_reload` | All weapon values are data |
| `weapons/weapon.gd` | `3D/create_gun` | Magazine, reload, hitscan fallback |
| `weapons/*.tres` | new | `service_rifle`, `heavy_cannon` |
| `feedback/damage_indicator.gd` | damage indicator | Floating damage numbers |
| `feedback/camera_shake.gd` | camera shake | Applied to the demo's camera |
| `spawning/enemy_spawner.gd` | `3D/enemy_spawner` | Waves, added to `game.tscn` |
| `ui/health_bar.gd` | health bar | Signal-driven, survives a revive |
| `ui/combat_hud.gd` + `.tscn` | new | Health, ammo and wave readout |

### Integration decisions

- The demo's enemy death path is preserved. `enemy.gd` still detects a physical
  `Projectile` contact and applies the ragdoll spin; the new `HurtBox` only adds
  health and damage numbers, and routes a lethal hit into the same
  `_queue_death` / `_apply_death` pair. One hit still kills, so the demo's feel
  is unchanged.
- The death is split in two because a `HurtBox` signal arrives between physics
  steps, where no `PhysicsDirectBodyState3D` exists. `_queue_death` records the
  spin; `_apply_death` writes it, called from `_integrate_forces`.
- Enemies die to `max_health = 1` with `invulnerability_time = 0.0`, since the
  demo had no enemy health at all.
- The player is given 100 health with 0.5 s i-frames, a downed state that
  suspends input, and a 1 s respawn at the start position. Falling off the map
  now routes through the same `respawn()`, which is what the demo's
  `reset_position` did.
- `player/bullet/bullet.gd` is kept at its original path, reduced to a documented
  subclass of `Projectile`, so existing references still resolve. The scene gains
  a `HitBox` child and the demo's two physics spheres are left in place, so
  projectiles still collide with the world and still kill enemies by contact.
- The `reload` action is bound to `R`, not right mouse: right mouse is the
  demo's existing shoot binding, so sharing it made every shot a reload request.

### Collision layers

Player and enemy damageables are on different layers, because an enemy's body and
its own `HurtBox` occupy the same space. Shared layers would have made an enemy
damage itself on spawn.

| Layer | Value | Used by | Detected by |
|---|---|---|---|
| 1 | 1 | level, props, coins (demo default) | player, enemies, bullets |
| 2 | 2 | `player/HurtBox` | enemy `HitBox`, bullet `HitBox` |
| 3 | 4 | `enemy/HurtBox` | bullet `HitBox` only |

The enemy's `HitBox` masks layer 2 only, so it reaches the player and not its own
`HurtBox`. The bullet's `HitBox` masks layers 2 and 3, so one scene serves both
sides; the shooter is excluded at runtime by `Weapon._spawn_projectile`, which
walks up to the shooting `CollisionObject3D` and adds a collision exception.

## Verification performed

```
godot --headless --path . --import          # exit 0
godot --headless --path . --script res://tests/unit/test_combat_systems.gd
                                             # exit 0, 26 checks, 0 failures
godot --headless --path . --quit-after 600  # exit 0, game boots and runs 600 frames
.claude/scripts/project-coherence.sh        # 6 checked, 0 differs
```

The unit suite covers the HurtBox contract (damage, i-frames, death, heal,
revive), the HitBox contract including `auto_apply`, `GunConfig` loading,
magazine/reload/cooldown, `Projectile` expiry and config propagation, the
`EnemySpawner` wave lifecycle, the camera shake, the health bar, the HUD, the
collision-layer separation above, and scene-level wiring for both `player.tscn`
and `enemy.tscn`.

The only runtime output is a benign end-of-run warning (`8 ObjectDB instances
were leaked at exit`, `1 resources still in use at exit`, the resource being
`res://enemy/robot_walk.wav`) caused by `--quit-after` tearing the process down
mid-frame. No parse errors, no missing resources.

## Not yet done

- No `assets/` directory; game content is inline at the root.
- `docs/architecture/adr-0001-game-content-layout.md` is `Status: Proposed`. It
  records the layout decision, and the user or `technical-director` must move it
  to `Accepted` — no agent may do so on its own.
- `docs/registry/architecture.yaml` now has 3 state-ownership entries, 3
  interface contracts, 3 API decisions and 5 forbidden patterns, all pointing at
  ADR-0001. That is more than a layout ADR strictly owns: the health, damage and
  collision-layer contracts belong to a future combat-system ADR, which should
  take ownership of those entries and leave ADR-0001 referencing them.
- `docs/architecture/tr-registry.yaml` is still empty; there is no GDD yet, so
  ADR-0001 declares itself foundational.
- Cloud/local generative assets unavailable: GPU is Quadro M2000M (4 GB) vs the
  ~12 GB `godogen_assets` wants, and no API keys are set.
