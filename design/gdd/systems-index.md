# Systems Index: Beyond the Horizon

> **Status**: Draft
> **Created**: 2026-11-27
> **Last Updated**: 2026-11-27
> **Source Concept**: design/gdd/game-concept.md

---

## Overview

Beyond the Horizon is a compact twin-engine GA simulator whose mechanical scope is a single, deeply reusable circuit: preflight → startup → taxi → takeoff → traffic-pattern circuit → landing → debrief. The 23 systems below cover deterministic simulation, flight dynamics, one airport and airspace, one scripted engine-out failure, readable instruments, scoring, replay, accessibility and the deferred cockpit/region/campaign layers. They serve five pillars: Believable Machine (failure diagnosis and recovery), One Place Flown Deep (one airport and 20–40 km region reused with variation), Failure Is Information (unique annunciation + diagnosis + checklist + replay), Frame-Budget Flying (1280x720, 60 fps, p95 ≤20 ms, 1% low ≥50 fps, ≤3.5 GB VRAM) and Evidence Before Scope (IDs, acceptance criteria, timestamped artifacts). PR-SCOPE revised the MVP from 17 systems to 11 so a solo developer can prove the 30-minute core loop in 6–8 weeks; Vertical Slice holds 10 systems, Alpha adds no new systems, and Full Vision holds 2 systems for a separate 4–8 person team and a fresh gate.

---

## Systems Enumeration

| # | System Name | Category | Priority | Status | Design Doc | Depends On |
|---|-------------|----------|----------|--------|------------|------------|
| 1 | Input & Control Mapping (inferred) | Core | MVP | Designed (pending review) | [design/gdd/input-control-mapping.md](design/gdd/input-control-mapping.md) | — |
| 2 | Deterministic Simulation Core (inferred) | Core | MVP | Not Started | — | — |
| 3 | Performance Budget & Capture (inferred) | Core | MVP | Not Started | — | — |
| 4 | Test & QA Automation (inferred) | Core | MVP | Not Started | — | 2, 3 |
| 5 | Flight Dynamics | Gameplay | MVP | Not Started | — | 1, 2, 6 |
| 6 | Aircraft Configuration & State (inferred) | Core | MVP | Not Started | — | 1, 2 |
| 7 | Mission State Machine & Circuit Flow | Core | MVP | Not Started | — | 2, 5, 6, 9, 11 |
| 8 | World Streaming & LOD (inferred) | Core | Vertical Slice | Not Started | — | 2, 9 |
| 9 | Airport & Airspace Authoring (inferred) | Core | MVP | Not Started | — | — |
| 10 | Engine-Out Failure & Diagnostics | Gameplay | MVP | Not Started | — | 2, 5, 6, 7 |
| 11 | Weather & Time of Day | Gameplay | MVP | Not Started | — | 2 |
| 12 | Checklist & Onboarding Guidance (inferred) | Meta | Vertical Slice | Not Started | — | 6, 7, 10, 18 |
| 13 | Scoring, Debrief & Logbook | Progression | Vertical Slice | Not Started | — | 2, 7, 10, 14 |
| 14 | Replay & Checkpoint Recovery (inferred) | Persistence | Vertical Slice | Not Started | — | 1, 2, 5, 7, 10, 11 |
| 15 | Instruments, HUD & Annunciators | UI | MVP | Not Started | — | 5, 6, 10, 18 |
| 16 | Audio Feedback | Audio | Vertical Slice | Not Started | — | 5, 6, 10 |
| 17 | Menus, Pause & Settings (inferred) | UI | Vertical Slice | Not Started | — | 2, 7, 18 |
| 18 | Accessibility & UI Scaling (inferred) | UI | Vertical Slice | Not Started | — | — |
| 19 | Cockpit Interactivity & Camera Modes | Gameplay | Vertical Slice | Not Started | — | 1, 6, 15, 18 |
| 20 | Aircraft Systems Depth | Gameplay | Vertical Slice | Not Started | — | 5, 6, 10 |
| 21 | Full Region Variation | Core | Vertical Slice | Not Started | — | 8, 9, 11 |
| 22 | Campaign & Episode Structure | Narrative | Full Vision | Not Started | — | 7, 9, 13, 14 |
| 23 | Narrative & Cinematic Render Pipeline | Narrative | Full Vision | Not Started | — | 3, 8, 18, 22 |

---

## Categories

| Category | Description | Typical Systems |
|----------|-------------|-----------------|
| **Core** | Foundation systems everything depends on | Input mapping, deterministic sim, perf contract, QA harness, aircraft state, mission phases, streaming, airport artifact, region variation |
| **Gameplay** | The systems that make the game fun | Flight dynamics, engine-out failure, weather/time, cockpit interactivity, aircraft systems depth |
| **Progression** | How the player grows over time | Scoring, debrief, logbook |
| **Persistence** | Save state and continuity | Replay, checkpoint recovery |
| **UI** | Player-facing information displays | Instruments/HUD, menus/pause/settings, accessibility |
| **Audio** | Sound and music systems | Engine, stall, annunciator and ambient audio |
| **Narrative** | Story and dialogue delivery | Campaign/episode structure, cinematic render pipeline |
| **Meta** | Systems outside the core game loop | Checklist and onboarding guidance |

---

## Priority Tiers

| Tier | Definition | Target Milestone | Design Urgency |
|------|------------|------------------|----------------|
| **MVP** | Required to answer "is the 30-minute circuit fun?" with one airport, one complete circuit, one failure, one weather preset and timestamped evidence. 11 systems. | First playable prototype, 6–8 weeks solo | Design FIRST |
| **Vertical Slice** | Required for one polished circuit with cockpit detail, full aircraft depth, full region and redundant cueing. 10 systems. | Vertical slice / demo, 3–5 months solo | Design SECOND |
| **Alpha** | No new systems; all MVP/VS systems present in rough form with hardened evidence and accessibility. | Alpha milestone, 6–9 months solo | Design THIRD |
| **Full Vision** | 14-leg campaign and cinematic pipeline; separate 4–8 person team and fresh gate. 2 systems. | Beta / Release, 12–18 months | Design as needed |

> **Creative Director Note (MVP)**: CD-SYSTEMS returned **CONCERNS (QUALIFIED)** — proceed to GDD authoring only with these MVP handoff contracts explicit. **MVP guidance is pillar-critical but unowned:** minimal preflight/startup/taxi/recovery guidance is assigned to #7 Mission State Machine & Circuit Flow and displayed by #15 Instruments, HUD & Annunciators; #12 Checklist & Onboarding Guidance expands it in Vertical Slice. Acceptance: a tester can cold-start and recover without external docs. **MVP feedback/save loop is implicit:** minimum pass/fail, diagnosis-time result and circuit reset/snapshot are assigned to #7/#2/#6/#10/#15; #13 Scoring, Debrief & Logbook and #14 Replay & Checkpoint Recovery consume the same contract in Vertical Slice. Acceptance: a timestamped MVP playtest shows 15-second diagnosis and a repeatable circuit without pulling VS systems forward. **The #18-before-#15 exception needs a hard baseline:** #18 Accessibility & UI Scaling is a prerequisite for #15 and #10 alerts — redundant shape + text + color, plain-language/captioned alert, and 100/125/150% legibility at 1280×720.

---

## Dependency Map

Systems are sorted by dependency order — design and build from top to bottom. Systems at the top are foundations; systems at the bottom are wrappers.

### Foundation Layer (no dependencies)

1. **Input & Control Mapping** — action mapping contract; all interactive and cockpit systems route through it.
2. **Deterministic Simulation Core** — owns fixed-timestep simulation and the authoritative game-flow state machine.
3. **Performance Budget & Capture** — design-time ADR contract and tool API; does not become a runtime dependency of content systems.
4. **Airport & Airspace Authoring** — versioned, data-only exported artifact; no editor tooling at runtime.
5. **Accessibility & UI Scaling** — standalone presentation-wide contract; HUD, menus, cockpit, cinematics and checklists consume it.

### Core Layer (depends on foundation)

1. **Test & QA Automation** — depends on: 2, 3; consumes test-driver interfaces from 5, 6, 7, 10 and 14.
2. **Aircraft Configuration & State** — depends on: 1, 2; immutable config plus mutable runtime state, with #5 as physics writer and #10 as narrow fault-flag command writer.
3. **World Streaming & LOD** — depends on: 2, 9; budget enforced by #4 as an ADR, not a runtime dependency.
4. **Weather & Time of Day** — depends on: 2; fixed/controlled preset, deterministic and snapshot-capable; budget enforced by #4.
5. **Flight Dynamics** — depends on: 1, 2, 6; advances aircraft physics and publishes read-only snapshots.

### Feature Layer (depends on core)

1. **Mission State Machine & Circuit Flow** — depends on: 2, 5, 6, 9, 11; mission phase consumes the authoritative game-flow state from #2.
2. **Engine-Out Failure & Diagnostics** — depends on: 2, 5, 6, 7; fault flags live in #6, #10 only injects/orchestrates and snapshots through #2, diagnostics render in #15.
3. **Replay & Checkpoint Recovery** — depends on: 1, 2, 5, 7, 10, 11; snapshot includes aircraft state, fault state and weather/time.
4. **Scoring, Debrief & Logbook** — depends on: 2, 7, 10, 14; debrief reads diagnosis time and recovery result from the replay contract.
5. **Aircraft Systems Depth** — depends on: 5, 6, 10; deferred gear/flaps/trim and multiple failure types.

### Presentation Layer (depends on features)

1. **Instruments, HUD & Annunciators** — depends on: 5, 6, 10, 18; basic readouts need only #5/#6, failure annunciators need #10, all use the #18 baseline.
2. **Audio Feedback** — depends on: 5, 6, 10; MVP basic alert lives in #10, full adaptive audio is Vertical Slice.
3. **Menus, Pause & Settings** — depends on: 2, 7, 18; consumes #2 game-flow authority and #7 mission phase, never a second authority.
4. **Checklist & Onboarding Guidance** — depends on: 6, 7, 10, 18; reads aircraft/mission/fault state, #15 only decides where guidance renders.
5. **Cockpit Interactivity & Camera Modes** — depends on: 1, 6, 15, 18; no raw input bindings outside #1.

### Polish Layer (depends on everything)

1. **Full Region Variation** — depends on: 8, 9, 11; budget enforced by #4; reused airport and region with weather/time variation only.
2. **Campaign & Episode Structure** — depends on: 7, 9, 13, 14; 14 legs reuse the same place.
3. **Narrative & Cinematic Render Pipeline** — depends on: 3, 8, 18, 22; capture API from #3, accessibility from #18, separate team and re-gate.

### Boundary Contracts

- **No cycles found.** Airport↔Streaming is broken by #9 as a versioned data-only artifact. Menus↔Accessibility is broken by #18 as a standalone contract.
- **State ownership:** #6 holds immutable config and mutable runtime state; #5 advances physics; #10 sets fault flags through a narrow command API; consumers receive read-only snapshots.
- **Game-flow ownership:** #2 owns pause/resume/quit/game-flow; #7 owns mission phase; #17 consumes both and introduces no second authority.
- **Snapshot completeness:** #14 captures #6 aircraft state, #10 fault state and #11 weather/time; debrief cannot diverge from replay.
- **Budget enforcement:** #3 is an ADR/tool contract enforced by #4; #11, #8 and #21 do not depend on it at runtime.

---

## Recommended Design Order

Combining dependency sort and priority tiers. Each system's GDD should be completed and reviewed before starting the next, though independent systems at the same layer can be designed in parallel. Effort estimates: S = 1 session, M = 2–3 sessions, L = 4+ sessions; a session is one focused design conversation producing a complete GDD.

| Order | System | Priority | Layer | Agent(s) | Est. Effort |
|-------|--------|----------|-------|----------|-------------|
| 1 | 1 Input & Control Mapping | MVP | Foundation | godot-specialist | S |
| 2 | 2 Deterministic Simulation Core | MVP | Foundation | godot-gdscript-specialist, technical-director | L |
| 3 | 3 Performance Budget & Capture | MVP | Foundation | performance-analyst, technical-director | M |
| 4 | 4 Test & QA Automation | MVP | Core | qa-engineer, godot-gdscript-specialist | M |
| 5 | 9 Airport & Airspace Authoring | MVP | Foundation | level-designer, environment-artist | M |
| 6 | 18 Accessibility & UI Scaling | Vertical Slice | Foundation | ux-designer | M |
| 7 | 6 Aircraft Configuration & State | MVP | Core | godot-gdscript-specialist, technical-director | L |
| 8 | 5 Flight Dynamics | MVP | Core | flight-systems, godot-gdscript-specialist | L |
| 9 | 7 Mission State Machine & Circuit Flow | MVP | Feature | game-designer, godot-gdscript-specialist | L |
| 10 | 10 Engine-Out Failure & Diagnostics | MVP | Feature | flight-systems, godot-gdscript-specialist | L |
| 11 | 11 Weather & Time of Day | MVP | Core | technical-artist, godot-shader-specialist | M |
| 12 | 15 Instruments, HUD & Annunciators | MVP | Presentation | ux-designer, godot-specialist | L |
| 13 | 8 World Streaming & LOD | Vertical Slice | Core | technical-artist, performance-analyst | L |
| 14 | 14 Replay & Checkpoint Recovery | Vertical Slice | Feature | godot-gdscript-specialist | L |
| 15 | 13 Scoring, Debrief & Logbook | Vertical Slice | Feature | game-designer | M |
| 16 | 16 Audio Feedback | Vertical Slice | Presentation | sound-designer, godot-specialist | M |
| 17 | 12 Checklist & Onboarding Guidance | Vertical Slice | Presentation | ux-designer, game-designer | M |
| 18 | 17 Menus, Pause & Settings | Vertical Slice | Presentation | ux-designer, godot-specialist | S |
| 19 | 19 Cockpit Interactivity & Camera Modes | Vertical Slice | Presentation | godot-specialist, ux-designer | L |
| 20 | 20 Aircraft Systems Depth | Vertical Slice | Feature | flight-systems, godot-gdscript-specialist | L |
| 21 | 21 Full Region Variation | Vertical Slice | Polish | technical-artist, level-designer | L |
| 22 | 22 Campaign & Episode Structure | Full Vision | Polish | game-designer, narrative-designer | L |
| 23 | 23 Narrative & Cinematic Render Pipeline | Full Vision | Polish | technical-director, cinematic-artist | L |

Dependency exception: #18 is Vertical Slice but designed at order 6 because MVP HUD (#15) consumes its baseline contract. MVP minimum audio alert lives in #10; #16 is the full Vertical Slice audio system.

---

## Circular Dependencies

- **None found.**
- **Airport ↔ Streaming:** resolved by #9 as a versioned data-only exported artifact consumed by #8; no editor tooling at runtime.
- **Menus ↔ Accessibility:** resolved by #18 as a standalone presentation-wide contract consumed by #17, #15, #19 and #23.
- **Failure state ↔ Flight dynamics:** resolved by putting fault flags in #6; #10 injects/orchestrates only; #5 reads snapshots and never depends on #10.
- **Checklist ↔ HUD:** resolved by #12 reading #6/#7/#10 state and #15 deciding where guidance renders.
- **Performance budget ↔ Content:** resolved by #3 as an ADR/tool contract enforced by #4, not a runtime dependency of #11/#8/#21.

---

## High-Risk Systems

| System | Risk Type | Risk Description | Mitigation |
|--------|-----------|-----------------|------------|
| 5 Flight Dynamics | Technical / Design | Analytic twin-engine model can become a rabbit hole; must feel legible without study-level complexity. | Time-box with acceptance metrics: 15-second failed-engine recognition, repeatable circuits, no uncapped iterations. |
| 6 Aircraft Configuration & State | Technical | Highest fan-in; merging immutable config and mutable runtime state risks a hidden global mutable singleton. | Explicit writer authority (#5 physics, #10 narrow fault command), read-only snapshots and #14 snapshot contract. |
| 10 Engine-Out Failure & Diagnostics | Technical / Scope | Fan-in 6 and single-team owner create bus-factor risk; fault state must not duplicate in #5/#6. | Fault flags in #6, #10 orchestration only, diagnostics in #15; playtest 15-second diagnosis and recovery. |
| 8 World Streaming & LOD | Technical | Forward+ streaming on Quadro M2000M 4 GB may miss p95 ≤20 ms and VRAM limits. | Run a 5–7 day perf/environment spike; keep MVP one-airport static scene; defer full streaming to VS. |
| 11 Weather & Time of Day | Technical | Clouds/lighting can break determinism, replay and budget. | Fixed/controlled preset, seeded state, snapshot through #14, budget enforced by #4. |
| 14 Replay & Checkpoint Recovery | Technical | Missing fault/weather state makes debrief diverge from play. | Golden replay tests with #6 + #10 + #11 in the snapshot contract. |
| 3 Performance Budget & Capture | Technical | p95/1% low/VRAM are easy to claim and hard to evidence. | PresentMon + engine CSV artifacts; #4 enforcement; timestamped evidence in `production/qa/evidence/`. |
| 13 Scoring, Debrief & Logbook | Design | Repetitive circuit needs meaningful self-score or the 30-minute loop loses purpose. | Playtest scoring clarity; derive from diagnosis time, recovery, pattern tolerances and landings. |
| 21 Full Region Variation | Scope | Breadth expander that can violate One Place Flown Deep. | Keep after VS validation; variation only weather/time/failure/pattern task, not new airports. |
| 22 Campaign & Episode Structure | Scope | 14 legs need content production and narrative ownership beyond solo slice. | Separate 4–8 person team and fresh PR-SCOPE gate. |
| 23 Narrative & Cinematic Render Pipeline | Scope / Technical | Film pipeline can consume perf/VRAM budget and distract from calibrated cockpit readability. | Separate team/re-gate; #3 capture API and #18 accessibility baseline mandatory. |

---

## Progress Tracker

| Metric | Count |
|--------|-------|
| Total systems identified | 23 |
| Design docs started | 1 |
| Design docs reviewed | 0 |
| Design docs approved | 0 |
| MVP systems designed | 1/11 |
| Vertical Slice systems designed | 0/10 |

---

## Next Steps

- [x] Review and approve the system enumeration.
- [x] Review and approve the dependency ordering.
- [x] Review and approve the priority tiers after PR-SCOPE adjustment.
- [x] Run `CD-SYSTEMS` gate on this systems index.
- [x] Design 1 Input & Control Mapping; GDD complete with `CD-GDD-ALIGN APPROVED`.
- [ ] Design remaining MVP-tier systems first, starting with 2 Deterministic Simulation Core.
- [ ] Run `/design-review design/gdd/input-control-mapping.md` in a fresh session before treating #1 as approved.
- [ ] Run `/consistency-check` after #1 review and before designing #2.
- [ ] Run `/ux-design` for binding panel, preflight, and pause control surfaces before epics (#1 UX flag).
- [ ] Run `/asset-spec system:input-control-mapping` after art bible approval (#1 Visual/Audio flag).
- [ ] Run `/design-review` on each completed GDD.
- [ ] Run `/gate-check technical-setup` when MVP systems are designed.
- [ ] Validate the highest-risk systems with `/vertical-slice` before committing to Production.
