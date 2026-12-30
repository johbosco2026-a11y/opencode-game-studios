# Game Concept: Beyond the Horizon — Seneca Slice

*Created: 2026-11-27*
*Status: Draft (concept gates passed; awaiting /design-review and concept-boundary /gate-check)*

---

## Elevator Pitch

> It's a compact general-aviation flight sim where you preflight, start, taxi, fly a traffic pattern and land a generic twin-engine aircraft with Seneca V-inspired semi-realistic handling in one fictional region, learning to read the machine well enough to catch a single engine failure before it becomes an emergency.

Ten-second test: a player should immediately understand "fly a small twin around one airport and land it, with a failure to handle."

---

## Core Identity

| Aspect | Detail |
| ---- | ---- |
| **Genre** | Flight simulator — general aviation, semi-realistic twin-engine, checkride/pattern-practice subgenre |
| **Platform** | PC (Steam / Epic first), Windows 10 Pro target hardware |
| **Target Audience** | Mid-core/hardcore GA flight-sim players who value systems legibility; Achievers and Explorers first |
| **Player Count** | Single-player |
| **Session Length** | 30–60 minutes (cold start through 3–5 circuits and debrief) |
| **Monetization** | Undecided; premium one-time purchase is the working assumption, not a locked decision |
| **Estimated Scope** | Large (12–18 months, team of 4–8 for full vision); current solo slice is a 6–8 week MVP followed by a 3–5 month vertical slice |
| **Comparable Titles** | Microsoft Flight Simulator GA/bush-trip segments, X-Plane GA, generic GA pattern-work trainers |

---

## Core Fantasy

You are alone in a small twin, in weather that does not care, with exactly enough information to fly well if you read it. The fantasy is **competence under indifferent conditions**: start the aircraft correctly, hold a stable pattern, notice asymmetry early, and recover cleanly. There is no combat, no unlock tree and no story in this slice — the reward is the feeling that the machine is responding because you understood it.

---

## Unique Hook

It is like a compact GA flight simulator, **AND ALSO** a repeatable traffic-pattern checkride with one injected engine-failure case. The same short circuit is played again and again, but the player's diagnosis time, smoothness and landing consistency are the score. The hook is systemic, not cosmetic: asymmetric thrust, trim and instrument indication all change the same loop.

---

## Player Experience Analysis (MDA Framework)

### Target Aesthetics (What the player FEELS)

| Aesthetic | Priority | How We Deliver It |
| ---- | ---- | ---- |
| **Sensation** (sensory pleasure) | 2 | Clean instrument glow, engine/prop audio layers, wind, readable stall warning, restrained VFX |
| **Fantasy** (make-believe, role-playing) | 3 | First-person cockpit identity as a competent GA pilot; fictional but coherent airport and region |
| **Narrative** (drama, story arc) | N/A | No campaign in this slice; the 14-leg campaign and film pipeline are explicitly out of scope |
| **Challenge** (obstacle course, mastery) | 1 | Pattern precision, checklist discipline, 15-second engine-out diagnosis, stable landing |
| **Fellowship** (social connection) | N/A | No multiplayer, ATC or live services |
| **Discovery** (exploration, secrets) | 4 | Learning the same airport and 20–40 km region through weather/time variation, not new maps |
| **Expression** (self-expression, creativity) | N/A | No building, customization or creation tools in the slice |
| **Submission** (relaxation, comfort zone) | 5 | Repetitive circuit rhythm, forgiving assists, quick reset after failure |

### Key Dynamics (Emergent player behaviors)

- Players will build a habitual instrument scan rather than stare outside.
- Players will pre-trim and configure earlier on later circuits to reduce workload.
- Players will anticipate asymmetry from sound/yaw before the annunciator becomes obvious.
- Players will replay the same circuit to beat their own diagnosis time and landing consistency.
- Players will experimenting with weather/time presets to understand how the same place changes.

### Core Mechanics (Systems we build)

1. Analytic semi-realistic flight model: lift/drag, stall, trim, flaps, gear, two engines, basic asymmetric thrust and one engine-failure case.
2. Mission/state machine: preflight → startup → taxi → takeoff → pattern leg → landing → debrief, with one failure injection.
3. Instruments and HUD: readable primary flight data, annunciators, engine indications, checklist prompts.
4. Deterministic weather/time and save/load: fixed-step simulation state, seed, tick, RNG state and replay input.
5. Performance/budget system: streaming/LOD rules and perf capture with average, p95 and 1% low frame time plus VRAM measurement.

---

## Player Motivation Profile

### Primary Psychological Needs Served

| Need | How This Game Satisfies It | Strength |
| ---- | ---- | ---- |
| **Autonomy** (freedom, meaningful choice) | Player chooses configuration, when to inject the failure, and whether to repeat or end the session; no scripted branch tree | Supporting |
| **Competence** (mastery, skill growth) | Measurable improvement in scan discipline, trim use, 15-second diagnosis and landing repeatability | Core |
| **Relatedness** (connection, belonging) | Minimal in slice; a logbook/debrief gives a sense of personal continuity, not social connection | Minimal |

### Player Type Appeal (Bartle Taxonomy)

- [x] **Achievers** (goal completion, collection, progression) — How: pass/fail circuits, diagnosis times, clean landings and debrief scores.
- [x] **Explorers** (discovery, understanding systems, finding secrets) — How: learning how weather, time and configuration change one familiar aircraft and region.
- [ ] **Socializers** (relationships, cooperation, community) — How: excluded; no multiplayer, ATC or live services.
- [ ] **Killers/Competitors** (domination, PvP, leaderboards) — How: excluded; no PvP or leaderboards in the slice.

### Flow State Design

- **Onboarding curve**: first 10 minutes teach startup, taxi and straight-and-level flight through guided checklist prompts before any failure is injected.
- **Difficulty scaling**: player opts into the engine-out case; weather/time presets add workload without adding new airports or systems.
- **Feedback clarity**: distinct annunciator, audio alert, instrument indication and yaw/asymmetry give redundant evidence of failure; debrief states diagnosis time and outcome.
- **Recovery from failure**: instant replay/reset to a pre-failure checkpoint; failure is educational and low-punishment, with a 15-second diagnosis target rather than a hard fail.

---

## Core Loop

### Moment-to-Moment (30 seconds)

The player scans instruments, holds attitude with gentle control input, adjusts trim and throttle, and listens to engine/prop sound. The repeated action is not "press a button" but "keep the aircraft stable while the state changes"; it must feel satisfying through control response, audio feedback and readable instruments.

### Short-Term (5–15 minutes)

One complete pattern leg or failure drill: configure flaps/gear, hold altitude and heading, manage the engine-out indication, and land or go around. The "one more circuit" pull comes from a short, scored debrief and the desire to improve the last diagnosis or landing.

### Session-Level (30–120 minutes)

Cold start → taxi → takeoff → 3–5 traffic-pattern circuits with one injected failure → shutdown and debrief. Natural stopping points are after any full circuit or at shutdown; the hook back is the next small improvement in smoothness and diagnosis time.

### Long-Term Progression

No unlocks or meta progression in the slice. Growth is the player's own skill: smoother circuits, shorter checklist time, earlier failure recognition, more consistent landings. A logbook may record runs, but it does not grant power.

### Retention Hooks

- **Curiosity**: what the next weather/time preset or failure injection will feel like in the same aircraft and airport.
- **Investment**: a debrief/logbook history the player does not want to break.
- **Social**: none in the slice by design.
- **Mastery**: diagnosis time, stable approach and repeatable landings.

---

## Game Pillars

### Pillar 1: Believable Machine

Semi-realistic twin handling with legible cause and effect.

*Design test*: if we are debating between a more mathematically exact model and a model that clearly teaches asymmetric thrust and recovery, choose the one that teaches; pass/fail = a checklist-trained pilot identifies the failed engine within 15 seconds and recovers to controlled flight.

### Pillar 2: One Place, Flown Deep

One fictional airport and 20–40 km of surrounding region, replayed until the player knows it.

*Design test*: if we are debating adding a second airport or real-world terrain, choose variation inside the existing place; pass/fail = every slice mission reuses the same airport and region, varying only weather, time, failure injection and pattern task.

### Pillar 3: Failure Is Information

Engine-out and weather challenges must be readable, never hidden gotchas.

*Design test*: if we are debating a subtler indication versus a redundant one, choose the redundant cue that teaches; pass/fail = each injected failure has a unique annunciation, diagnosis step, recovery checklist and replay/debrief, and a tester can name it and the required action within 15 seconds.

### Pillar 4: Frame-Budget Flying

Every visual and simulation choice must fit the target hardware.

*Design test*: if we are debating higher visual fidelity versus streaming/LOD, choose the budget-safe option; pass/fail = 1280×720, 60 fps average, p95 ≤ 20 ms, 1% low ≥ 50 fps and ≤ 3.5 GB measured VRAM on i7-6920HQ + Quadro M2000M, with a perf capture artifact and documented tile/texture/mesh budgets.

### Pillar 5: Evidence Before Scope

Nothing enters the slice without verification.

*Design test*: if we are debating a larger unverified feature versus a smaller verified one, choose the smaller; pass/fail = every feature has an ID, acceptance criteria, and at least one automated test, smoke result or timestamped playtest artifact; no artifact means no ship.

### Anti-Pillars (What This Game Is NOT)

- **NOT study-level simulation**: a certified systems depth would compromise Believable Machine and the solo timeline.
- **NOT global or real-world terrain**: photogrammetry, real geodata and dozens of airports would compromise One Place, Flown Deep and Frame-Budget Flying.
- **NOT a narrative campaign or film pipeline in this slice**: the 14-leg campaign and Movie Maker workflow are out of scope and would compromise Evidence Before Scope.
- **NOT live/multiplayer/VR/ATC/yoke-pedals**: online services and specialty hardware would compromise Frame-Budget Flying and the current scope fence.

---

## Visual Identity Anchor

**Selected direction: CALIBRATED COCKPIT**

One-line visual rule: **every visual choice is subordinate to reading the machine's state.**

Supporting visual principles:

1. **Legibility over realism** — if a realistic instrument or material is harder to read under load, simplify it; design test = the player can identify attitude, airspeed, altitude, heading and failure state in one scan.
2. **Saturation is information, never decoration** — color is reserved for caution, fault and checklist state; design test = removing color would remove meaning, not just mood.
3. **Faults leave visible evidence** — each failure has a persistent visual trace in the machine; design test = the player can point to what changed after the debrief.

Color philosophy: restrained, non-photoreal desaturated graphite and green-grey, amber for caution, red for fault, cool low-intensity instrument glow; saturated accents only for cause, consequence and checklist state.

---

## Inspiration and References

| Reference | What We Take From It | What We Do Differently | Why It Matters |
| ---- | ---- | ---- | ---- |
| Microsoft Flight Simulator (GA / bush trips) | Pleasure of competent GA flying, cockpit presence, audio layering | One fictional compact region, no global terrain, no live weather or traffic | Validates the mass appeal of approachable GA flight |
| X-Plane GA | Systems seriousness and instrument credibility | Analytic semi-realistic model with hard time-box, not study-level depth | Validates that systems depth sustains long sessions |
| Bush-trip / checkride style scenarios | Short, repeatable missions with concrete completion criteria | Failure injection and debrief scoring instead of point-to-point touring | Validates the compact session structure |

**Non-game inspirations**: POH/checklist discipline, traffic-pattern training, and instrument-scan teaching methods. The source `BEYOND_THE_HORIZON_REBUILD_PLAN.md` contributes the tone of "accessible hardcore" and the long-term ferry-flight context, but its 14-leg campaign and film pipeline are deliberately deferred.

---

## Target Player Profile

| Attribute | Detail |
| ---- | ---- |
| **Age range** | 20–55, skewing toward players who already know GA terminology |
| **Gaming experience** | Mid-core to hardcore; comfortable with keyboards, instrument panels and checklists |
| **Time availability** | 30–60 minute weeknight sessions, longer weekend pattern marathons |
| **Platform preference** | Desktop PC, Windows, keyboard + mouse primary, optional gamepad |
| **Current games they play** | MSFS GA/bush trips, X-Plane GA, smaller GA trainers |
| **What they're looking for** | A compact, repeatable aircraft to master without a 100-hour learning curve |
| **What would turn them away** | Study-level systems depth, opaque failure cues, global-terrain scope, VR-only design, live-service requirements |

---

## Technical Considerations

| Consideration | Assessment |
| ---- | ---- |
| **Recommended Engine** | Godot 4.7 / GDScript, Forward+ with Jolt, already configured in `project.yaml`; verify all APIs against the installed 4.7 binary because reference snapshots are 4.6-era |
| **Key Technical Challenges** | Flight-model tuning time-box; 4 GB VRAM terrain/cloud streaming; deterministic save/load with weather/time/RNG; redundant 15-second engine-out cueing; no main scene yet |
| **Art Style** | 3D stylized-realistic, instrument-first, readable cockpit and low-detail fictional region; generic twin-engine stand-in, not a licensed Seneca mesh |
| **Art Pipeline Complexity** | Medium — one aircraft, one cockpit, one airport kit, procedural terrain and shader clouds; no characters or cinematic assets in slice |
| **Audio Needs** | Moderate/adaptive — engine/propeller loops by RPM and load, wind, stall warning, annunciator tones, cockpit/external mix; accessibility captions |
| **Networking** | None |
| **Content Volume** | One airport, 20–40 km region, 3–5 pattern circuits per session, one weather preset and one time-of-day control, one engine-failure case |
| **Procedural Systems** | Deterministic weather/time, procedural terrain tiles and LOD, fixed-step replay/save state |

---

## Risks and Open Questions

### Design Risks

- The pattern loop may feel repetitive unless diagnosis time and landing consistency provide a strong self-score.
- A generic twin stand-in may reduce the emotional pull of the Seneca V reference; mitigate with handling fidelity and honest fictional branding.
- Failure cues may become either too obvious (no diagnosis) or too subtle (gotcha); the 15-second playtest gate resolves this.

### Technical Risks

- Forward+ plus terrain/cloud streaming on a Quadro M2000M 4 GB GPU may miss 720p60, p95 and VRAM budgets; run a 5–7 day perf/environment spike early.
- Installed Godot 4.7 custom build is ahead of 4.6-era reference docs; treat ClassDB/`--doctool` and installed binary as authority.
- Save/load determinism is unproven; snapshot seed, sim tick, RNG state, weather/time and replay input, with golden replay tests.
- Analytic flight model can become a rabbit hole; time-box with acceptance metrics and no new subsystems without spike evidence.

### Market Risks

- Niche audience; GA sim players are a small but committed segment.
- Genre saturated by MSFS/X-Plane; the compact checkride hook and low hardware floor are the differentiators.
- Trademark risk if the aircraft is branded as a Seneca/Piper product; ship as a fictional twin in the slice.

### Scope Risks

- Solo developer with full rigor creates documentation and gate overhead; use minimal viable ADR/gate artifacts and defer noncritical docs.
- Cockpit interactivity, gear/flaps/trim, extra circuits, weather/time and full-region detail are deferred from MVP to vertical slice to prevent 6–8 week slip.

### Open Questions

- What is the single engine-out warning contract (exact annunciator, audio and instrument set)? Resolve with a 2–3 day cue-legibility playtest.
- Forward+ vs Mobile/Compatibility renderer on target hardware? Resolve with the perf/environment spike.
- Who owns the engine-out case in production? Assign to the flight-systems owner at `/map-systems`.
- Should the logbook persist across sessions? Decide at `/design-system` for save/load.

---

## MVP Definition

The MVP answers one question: **is a compact, self-scored pattern loop with a legible engine-out case fun for 30 minutes?**

**Core hypothesis**: Players find a 3–5 circuit session with one injected single-engine failure intrinsically satisfying because diagnosis and landing consistency give immediate, readable feedback.

**Required for MVP**:

1. Placeholder generic twin-aircraft exterior and simple cockpit/HUD view.
2. One fictional airport with runway, taxiway and pattern altitude; minimal surrounding terrain.
3. One complete taxi → takeoff → pattern → landing circuit with pass/fail criteria and saved state.
4. Basic instruments and annunciators with one engine-failure case and a 15-second diagnosis contract.
5. One weather preset and time-of-day control.
6. One automated gdUnit4 test, one smoke run, one perf capture with p95/1% low and VRAM, and one documented playtest note.

**Explicitly NOT in MVP** (defer to vertical slice):

- Detailed interactive cockpit and chase camera.
- Gear/flaps/trim depth and multiple failure types.
- Additional circuits, weather/time variation and full 20–40 km region detail.
- Campaign, film pipeline, ATC, multiplayer, VR and specialty hardware.

### Scope Tiers (if budget/time shrinks)

| Tier | Content | Features | Timeline |
| ---- | ---- | ---- | ---- |
| **MVP** | One airport, one placeholder twin, one circuit | Core loop, HUD instruments, one engine-out case, save/load, test/smoke/perf/playtest | 6–8 weeks (target, open-ended timeline) |
| **Vertical Slice** | One fictional airport + 20–40 km region, 3–5 circuits | Cockpit + chase cameras, gear/flaps/trim, one failure with debrief, perf capture, documented playtest | 3–5 months |
| **Alpha** | Full slice region with weather/time variants | All slice systems rough, replay/debrief, accessibility pass, full test suite | 6–9 months |
| **Full Vision** | 14-leg episodic ferry-flight campaign + film pipeline | Hero legs, story systems, cutscenes/render pipeline; separate team and re-gate | 12–18 months, team of 4–8 |

---

## Next Steps

- [x] `/start` — project identity, stage and modes configured.
- [x] `/setup-engine` — Godot 4.7 configured with version-aware reference docs.
- [x] `/test-setup` — gdUnit4 6.2.3 installed, example test passing, CI workflow created.
- [x] `/design-review design/gdd/game-concept.md` — returned NOT ASSESSED because a concept doc is not a GDD; use `/design-review` on per-system GDDs later.
- [x] Discuss vision with the `creative-director` agent for pillar refinement — CD-PILLARS APPROVED after revision.
- [x] `/art-bible` — `design/art/art-bible.md` complete and AD-ART-BIBLE APPROVED 2026-11-27; CALIBRATED COCKPIT was the seed anchor.
- [ ] `/map-systems` — decompose into flight dynamics, world streaming/LOD, weather/time, terrain and airport authoring, input, audio, HUD/instruments, save/load, test strategy; assign engine-out ownership.
- [ ] `/gate-check` at the concept boundary.
- [ ] `/design-system [system-name]` — author GDDs in dependency order.
- [ ] `/review-all-gdds` — cross-review before technical design.
- [ ] `/gate-check` at the systems boundary.
- [ ] `/create-architecture` → `docs/architecture/architecture.md`.
- [ ] `/architecture-decision` ×N — one ADR per Required ADR, including coordinate system, streaming/LOD, flight-model fidelity, weather/time, terrain provenance, input, audio, UI/HUD, save/load and testing strategy.
- [ ] `/create-control-manifest` and `/architecture-review` — bootstrap TR registry and Requirements Traceability Matrix.
- [ ] `/gate-check` at the technical boundary.
- [ ] `/ux-design` for main menu, flight HUD and pause menu.
- [ ] `/vertical-slice` → `prototypes/seneca-slice/REPORT.md`.
- [ ] `/playtest-report` with retained evidence under `production/qa/evidence`.
- [ ] `/create-epics`, `/create-stories`, `/sprint-plan`.
- [ ] `/gate-check` at the pre-production boundary.
