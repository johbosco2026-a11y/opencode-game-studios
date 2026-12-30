# ADR-0001: Keep Demo Game Content at the Repository Root, New Code in `src/`

## Status

Proposed

> **Who may move this to `Accepted`: the user, or `technical-director` on the
> user's explicit confirmation. No other agent, and no skill on its own.**
> Stated here because every consumer of this field enforces the *consequences*
> of acceptance (stories referencing a `Proposed` ADR are set `Blocked`; epics
> require `Accepted`), so something has to say who may produce it. `technical-director` is the role `coordination-rules.md`
> already escalates technical conflicts to, and an ADR is exactly that decision
> made durable.
>
> This does **not** relax the existing rule that `Status: Accepted` is never set
> without explicit user confirmation — it narrows *which agent* may set it once
> that confirmation exists. An agent that believes an ADR is ready says so and
> escalates; it does not edit this field.

## Date

2026-09-30

## Last Verified

2026-09-30

## Decision Makers

opencode (author), user (pending confirmation)

## Summary

CCGS maps the Godot code root to `src/`, but moving the official `3d/platformer`
demo's game content there would require rewriting 43 `res://` path strings
embedded inside 25 **binary** `.res` stage resources, which cannot be done by
length-preserving substitution without corrupting byte offsets. Phase 1
therefore keeps the demo's content at the repository root and confines `src/` to
newly written code, accepting a documented divergence from the CCGS layout in
exchange for a working, verifiable vertical slice.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 (`4.7.stable.custom_build.5b4e0cb0f`) |
| **Domain** | Core |
| **Layer** | Foundation |
| **Knowledge Risk** | MEDIUM — the binary `.res` format and `res://` reference encoding are near cutoff; the format claims below were verified against the installed 4.7 binary, not from documentation |
| **References Consulted** | `.claude/docs/directory-structure.md:22-45`, `docs/phase-1-sources.md`, direct byte inspection of `stage/**/*.res` |
| **Post-Cutoff APIs Used** | None. This decision depends on Godot's resource-path resolution and binary resource format, not on any API new in 4.7. |
| **Verification Required** | Every claim about the binary format was verified by reading the shipped files (below). Re-verify if the stage is ever re-imported or re-saved. |

> **Note**: The curated snapshots in `docs/engine-reference/godot/` are 4.6-era.
> This ADR deliberately does not cite them for a 4.7 claim; the evidence is the
> installed binary and the files in the repository.

> **`Layer` is Foundation** because the code root constrains where every future
> system, asset and test may be written. It must be settled before any epic or
> story is created, or story paths will be authored against a layout that later
> changes underneath them.

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | None |
| **Enables** | None currently. Future candidates: an asset-layout ADR if a real `assets/` directory is introduced, and a superseding ADR should the `.res` → `.tres` conversion be performed. |
| **Blocks** | None. This records a decision already implemented and verified; it is not a gate on new work. |
| **Ordering Note** | If a later phase performs the binary → text conversion, this ADR is **superseded**, not amended, and the replacement must state the new canonical locations. |

## Context

### Problem Statement

`.claude/docs/directory-structure.md:28-30` assigns Godot the code root `src/`
and separately requires `project.godot` at the repository root. It notes that
Godot imposes no build constraint here, unlike Unity's `Assets/` or Unreal's
`Source/<Module>/` — so for Godot, `src/` is a convention rather than a
compiler requirement.

The Phase 1 plan was to adopt the official Godot 4.7 `3d/platformer` demo
verbatim as the base of "Scavenger Protocol". That demo is a complete
third-person shooter, so adopting it unchanged delivers the whole Phase 1 loop
immediately. The question is whether its content can then be moved under `src/`
to match the CCGS layout, or whether it must stay where it is.

This had to be decided before any new code was written, because the answer
determines the `res://` prefix on every script path, scene path and resource
path in the project going forward.

### Current State

The demo content sits at the repository root: `game.tscn`, `player/`, `enemy/`,
`coin/`, `stage/`, `touch_screen_ui/`, plus audio and image assets. New systems
are being written under `src/`. The two coexist and the project runs.

### Constraints

- **Technical.** The stage contains 25 binary `.res` resources — 18 under
  `stage/meshes/`, 7 under `stage/collision/` — all carrying the `RSRC` magic
  bytes. Verified: all 25 of 25, and 43 embedded `res://` references across all
  25 files. Each reference is a self-path plus a pointer to
  `res://stage/tile_material.tres`.
- **Technical.** Godot's binary resource format is length-prefixed. Any
  substitution that changes a string's length shifts every subsequent byte
  offset in the file. `res://stage/...` → `res://src/stage/...` is longer, so a
  naive find-and-replace corrupts the file rather than moving it.
- **Technical.** `project.godot` must be at the repository root. This is
  independent of the code root and is not in dispute.
- **Technical.** `tests/` is the Godot test root, and is unaffected.
- **Compatibility.** The scene is known-good and already boots, imports and runs
  600 frames with no errors. Any conversion risks regressing a working scene
  during Phase 1.
- **Resource.** The correct conversion is a scripted or editor-driven re-save of
  every mesh — real work, with a real chance of losing mesh or collision data
  that no automated check would catch.

### Requirements

- The vertical slice must boot, import and run without errors under Godot 4.7.
- New code must be written somewhere the CCGS tooling recognises as the code
  root, so skills and subagents find it.
- No regression in the adopted demo's working behaviour.
- The divergence must be documented, not silently absorbed.

## Decision

Game content imported from the official demo **stays at the repository root**.
All newly written systems go in `src/`. The four `.tres` files already at
`stage/` stay where they are. The divergence is documented here and in
`docs/phase-1-sources.md`, and is revisited only if CCGS layout compliance later
outweighs the conversion cost.

Concretely:

```text
opencode-game-studios/
├── project.godot              # Root, per CCGS requirement
├── project.yaml
├── game.tscn                  # Demo content — root
├── player/                    # Demo content — root
├── enemy/                     # Demo content — root
├── coin/                      # Demo content — root
│   └── ...
├── stage/                     # Demo content — root; 25 binary .res, 4 .tres
│   └── ...
├── touch_screen_ui/           # Demo content — root
├── src/                       # NEW CODE — the CCGS code root
│   ├── combat/                # hurt_box, hit_box, projectile, player_combat
│   ├── weapons/               # gun_config, weapon, *.tres
│   ├── feedback/              # damage_indicator, camera_shake
│   ├── spawning/              # enemy_spawner
│   └── ui/                    # health_bar, combat_hud
├── tests/                     # Godot test root, per CCGS requirement
│   └── unit/
└── docs/
    ├── architecture/adr-0001-game-content-layout.md
    └── phase-1-sources.md
```

New code inside `src/` references demo content by its real path — for example
`src/ui/combat_hud.tscn` points at `NodePath("../Player")`, and
`src/weapons/service_rifle.tres` loads `res://player/bullet/bullet.tscn`. No
`res://src/...` prefix appears in any content path.

### Architecture

```text
  NEW CODE (src/)                     DEMO CONTENT (root)
  ─────────────────                   ──────────────────
  CombatHUD  ──reads──▶  Player ──▶ HurtBox      (layer 2)
      │                     │
      │                     └──▶ Combat ──▶ Weapon ──▶ GunConfig
      │                                                   │
      │                                                   ▼
      └──reads──▶  EnemySpawner              player/bullet/bullet.tscn
                        │                          │
                        ▼                          ▼
                 enemy.tscn ──▶ HurtBox (layer 3) ──▶ HitBox
                                      ▲
                         43 embedded res:// refs inside
                         25 binary stage/*.res  ← NOT repathed
```

### Key Interfaces

The layout is a contract about **paths**, not about APIs. What other systems may
rely on:

```gdscript
# Content is addressed from the project root, never through src/.
const BULLET_SCENE := "res://player/bullet/bullet.tscn"

# New code lives under src/ and is addressed with the prefix.
const PLAYER_COMBAT := "res://src/combat/player_combat.gd"

# A scene under src/ reaching demo content uses a relative NodePath.
@export var player_path: NodePath          # e.g. NodePath("../Player")

# A test loading either kind of content uses the same absolute form.
var player_scene: PackedScene = load("res://player/player.tscn")
var hud_scene:    PackedScene = load("res://src/ui/combat_hud.tscn")
```

Two invariants a future contributor must not break:

1. **No `res://src/` prefix on a content path.** `src/` is where code lives, not
   a prefix that content paths acquire.
2. **No string-level rewriting inside a binary `.res`.** The stage meshes are
   moved only by re-saving them as resources, never by patching bytes.

### Implementation Guidelines

- Write new gameplay systems under `src/<domain>/`, keeping the existing
  grouping (`combat/`, `weapons/`, `feedback/`, `spawning/`, `ui/`).
- Reference demo content with its real root-relative path.
- When a new `.tscn` under `src/` needs a demo node, use a relative `NodePath`
  so the scene is not coupled to where it is instantiated.
- Do not add new content to the root without a stated reason. The root is
  "adopted demo plus what must sit beside it", not a general dumping ground.
- If a new `.res` is ever added, check whether text `.tres` is possible. The
  restriction here is inherited, not a preference.

## Alternatives Considered

### Alternative 1: Move all content into `src/` via binary path substitution

- **Description**: Find-and-replace `res://stage/` with `res://src/stage/`
  inside all 25 binary `.res` files, then move the content directories.
- **Pros**: Full CCGS layout compliance immediately. One-time cost.
- **Cons**: Every substitution is length-changing, so Godot's length-prefixed
  binary format is corrupted — offsets after each replaced string are wrong.
  The files would need `res://stage/` → same-length padding, which is not
  achievable for a longer path. This is not a hard problem, it is an
  incorrect approach.
- **Estimated Effort**: Low, but the result does not load.
- **Rejection Reason**: Corrupts all 25 stage meshes. Length-preserving
  substitution cannot express a longer path.

### Alternative 2: Convert `.res` to `.tres` first, then move

- **Description**: Re-save all 25 meshes as text `.tres`, which makes the
  references editable, then repath and move.
- **Pros**: Produces a layout-compliant, diff-friendly, human-editable stage. The
  right end state.
- **Cons**: Requires opening and re-saving 25 meshes — a scripted or
  editor-driven pass with genuine risk of silently altering mesh or collision
  data. It also changes a known-good scene during the phase whose whole purpose
  is to prove the loop works.
- **Estimated Effort**: High — hours of editor work plus regression checking,
  against a 26-check suite and a boot test that would catch breakage only if the
  meshes fail loudly.
- **Rejection Reason**: Correct, but wrong phase. Defer until the slice is
  proven and there is appetite for the regression risk.

### Alternative 3: Rebuild the stage from scratch under `src/`

- **Description**: Author a new level rather than adopting the demo's.
- **Pros**: Full layout compliance with no conversion risk, since nothing binary
  is inherited.
- **Cons**: Discards the demo's tested arena, skybox and GridMap, and delays the
  vertical slice behind level authoring. Reimplements a known-good asset.
- **Estimated Effort**: Very high.
- **Rejection Reason**: The demo's stage is not the problem; its storage format
  is. Rebuilding trades a solved problem for an unsolved one.

### Alternative 4: Adopt the demo wholesale and abandon the CCGS layout

- **Description**: Keep everything at the root, including all new code.
- **Pros**: Simplest possible layout; no path prefixes anywhere.
- **Cons**: CCGS skills and subagents resolve the code root from
  `engine.name`, so new code written at the root would not be found by the
  tooling that is supposed to route work to it. `src/CLAUDE.md`, which carries
  the coding standards this project is being held to, would apply to nothing.
- **Estimated Effort**: Low.
- **Rejection Reason**: Preserves the tooling contract at the cost of the
  layout convention. The reverse of this ADR trades the wrong thing.

## Consequences

### Positive

- The vertical slice runs on a known-good scene; Phase 1 delivers a working loop
  rather than a conversion project.
- New code sits in the CCGS code root, so `src/CLAUDE.md` standards, skill
  routing and the `tests/` convention all apply to it normally.
- The binary stage assets are never patched, so the risk of silent mesh
  corruption is zero.
- The divergence is recorded, so the next contributor inherits a decision with a
  reason rather than an inconsistency to rediscover.

### Negative

- CCGS layout compliance is incomplete by design, and
  `.claude/docs/directory-structure.md` will read as violated to anyone reading
  it cold.
- Two content locations coexist. A contributor must know which is which before
  adding a file.
- Relative `NodePath`s from `src/` scenes into root content couple those scenes
  to where they are instantiated.
- `.res` files stay unmergeable in version control — binary, with no usable
  diff.

### Neutral

- `project.godot` at the root is unaffected; it was never in question.
- `tests/` location is unaffected.
- The Godot engine is indifferent: `res://` resolves anywhere under the project
  root, so nothing about the build changes.

## Risks

| Risk | Probability | Impact | Mitigation |
|------|------------|--------|-----------|
| A contributor adds new content to the root by default, deepening the split | Medium | Low | This ADR plus `docs/phase-1-sources.md` state the rule; `src/CLAUDE.md` keeps drawing new code to `src/` |
| The stage is later re-saved by the editor, changing the binary files | Low | Medium | The files are never opened for edit in Phase 1; re-verify the 25-file/43-reference count if the stage is touched |
| A skill assumes content lives in `src/` and misroutes work | Medium | Medium | Documented divergence; new code *is* in `src/`, which is the case that matters for routing |
| The binary format claim is wrong and the conversion was needlessly deferred | Low | High | Claims verified by byte inspection (25/25 `RSRC` magic, 43 references), not from memory; re-verify before acting on it |
| Stage meshes become unmergeable once the repo is under version control | High | Low | Already true today; orthogonal to this decision and resolved by `.gitattributes`, not by layout |

## Performance Implications

No performance claim is made. This decision changes file paths only; the
imported asset set, the scene graph and the physics configuration are
byte-identical to the demo's. Frame time, memory and load time are unaffected,
and no budget is claimed here.

## Migration Plan

Already implemented and verified. The migration happened during Phase 1
assembly; this ADR records it.

1. **Content placed at the root.** The demo was extracted to a scratch directory
   and copied in unmodified, then a root `project.godot` was authored with main
   scene `res://game.tscn`, Jolt physics, Forward+ and 120 Hz. New systems were
   written under `src/` from the start, so no content was ever moved twice.
2. **Combat systems integrated in place.** `player/`, `enemy/` and
   `player/bullet/` were edited where they sit, rather than copied to `src/`
   first. This is the practice this decision sanctions: modify adopted content
   at the root, write new code in `src/`.
3. **Verified.** Import exits 0; `tests/unit/test_combat_systems.gd` passes 26
   checks; the main scene runs 600 frames with no errors;
   `project-coherence.sh` reports 6 checked, 0 differing.

**Rollback plan**: None needed — this is the current state, and reverting would
mean re-deciding. If a future phase performs the `.res` → `.tres` conversion,
write a superseding ADR rather than editing this one.

## Validation Criteria

- [x] `godot --headless --path . --import` exits 0 with no parse errors
- [x] `godot --headless --path . --script res://tests/unit/test_combat_systems.gd` exits 0, 26 checks, 0 failures
- [x] `godot --headless --path . --quit-after 600` exits 0 with no script errors
- [x] `.claude/scripts/project-coherence.sh` reports 6 checked, 0 differing
- [x] New code is under `src/`; no gameplay system sits at the root
- [x] No `res://src/` prefix appears on any content path
- [x] The 25 stage `.res` files are byte-unchanged from the pristine extraction
- [ ] **Outstanding:** a human has played the built game and confirmed the loop
      feels correct. The suite proves wiring and state, not feel.

## GDD Requirements Addressed

Foundational — no GDD requirement. Enables: every gameplay system, since all of
them must be written at paths this decision fixes; constrains: all content
addressing, all `res://` paths, and all future asset work.

## Related

- `docs/phase-1-sources.md` — the same decision in narrative form, with the
  integration decisions and verification output.
- `.claude/docs/directory-structure.md:22-45` — the CCGS rule this ADR diverges
  from, and why Godot does not enforce it.
- `src/CLAUDE.md` — coding standards that apply to the code root this ADR
  reserves for new work.
- Code: `src/combat/`, `src/weapons/`, `src/feedback/`, `src/spawning/`,
  `src/ui/`, `player/player.gd`, `enemy/enemy.gd`, `game.tscn`.
