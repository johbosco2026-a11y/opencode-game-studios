# Input & Control Mapping

> **Status**: In Review
> **Author**: User + agents (full design mode)
> **Last Updated**: 2026-11-27
> **Last Verified**: 2026-11-27 — full read-back, structure check, and CD-GDD-ALIGN re-gate completed; Godot 4.7 API details still require binary/ClassDB verification
> **Implements Pillar**: Believable Machine (primary); Failure Is Information and Evidence Before Scope (supporting)
> **Feature ID**: `F-INPUT-001` — architecture traceability IDs derive from it as `TR-input-control-mapping-NNN`
> **Creative Director Review (CD-GDD-ALIGN)**: APPROVED 2026-11-27 — pillar alignment confirmed after scope/tone/HUD, latency/digest, evidence-hook, art-grammar, and ownership revisions

> **Evidence Hooks**
>
> | Hook | Covers | Retained artifact path(s) | Owner | Gate |
> |------|--------|---------------------------|-------|------|
> | `EV-MAPPING` | Mapping, arbitration, state transitions, edge cases, config audit | `tests/unit/input/` (one `test_*.gd` per rule group); fixtures `tests/fixtures/input/`; audit `production/qa/evidence/input-config/audit-[YYYY-MM-DD].md` | qa-tester (author) → qa-lead (verdict) | BLOCKING |
> | `EV-DIGEST` | Deterministic digest golden vectors and per-field sensitivity | `tests/unit/input/test_action_snapshot_digest.gd`; `tests/fixtures/input/digest_vectors.json`; results `production/qa/evidence/input-digest/digest-results-[YYYY-MM-DD].md` | qa-tester (author) → qa-lead (verdict) | BLOCKING |
> | `EV-LATENCY` | 10-minute latency and input-layer cost capture | `production/qa/evidence/input-latency/[YYYY-MM-DD]-latency.csv` and `[YYYY-MM-DD]-latency-report.md` | performance-analyst (capture) → qa-lead (verdict) | BLOCKING |
> | `EV-PLAYTEST` | Drill, rebinding UI, scaling, conflict/unbound states | `production/qa/evidence/input-playtest/[YYYY-MM-DD]-drill-notes.md`, `[YYYY-MM-DD]-drill-start.png`, `[YYYY-MM-DD]-binding-states.png` | qa-tester (run), game-designer (design sign-off) → qa-lead (verdict) | BLOCKING |
> | `EV-ENGINE` | Godot 4.7 + SDL3 input API verification | `production/qa/evidence/input-engine-verification/[YYYY-MM-DD]-godot-47-report.md` | godot-specialist (author) → qa-lead (verdict) | BLOCKING |

An acceptance criterion tagged `[EV-*]` has no PASS until the named artifact exists at its path and cites feature ID `F-INPUT-001`.

## Summary

Input & Control Mapping is the stable action layer between the player's keyboard, mouse, and partial gamepad input and every system that needs to know what the player intended. It makes controls predictable and remappable, keeps failure drills repeatable, and prevents each cockpit, camera, and flight system from inventing its own input rules. It exists so a trained action can become muscle memory: the player reads the machine and acts, rather than thinking about key bindings.

> **Quick reference** — Layer: `Foundation` · Priority: `MVP` · Key deps: `None upstream; consumed by Flight Dynamics, Aircraft Configuration & State, Replay & Checkpoint Recovery, Cockpit Interactivity & Camera Modes`

## Overview

Input & Control Mapping is the deterministic action layer between player hardware and every gameplay system that reads intent. It translates keyboard, mouse, and partial gamepad input into named, remappable commands such as throttle changes, pitch/roll/yaw inputs, cockpit selection, camera changes, pause, and checklist navigation; gameplay systems consume those commands rather than reading raw key or button events. The player experiences this system indirectly: when it works, controls feel predictable, rebindings are respected, and a failure drill can be repeated with identical inputs. Without it, input handling would be scattered across flight dynamics, cockpit, camera, and UI code, making rebinding, replay, accessibility, and bug reproduction unreliable.

Provisional assumption: downstream systems will consume this action contract; their GDDs have not been authored yet, so the exact action names and ownership handoff remain provisional until those sections are designed.

## Player Fantasy

The player fantasy is **the calibrated hand**: after a failure annunciates, the pilot's eye goes to the gauge and the hand goes to the exact control without a moment of translation. Under **CALIBRATED COCKPIT**, the system's emotional job is quiet competence — controls are known, trustworthy, and physically legible, and the mapping layer disappears behind the machine during flight. Binding and device status exist, but they belong to preflight, pause, or the binding panel; during a drill the player reads the annunciation, the gauge, and the control, not a live binding or device readout.

The anchor moment is an engine failure during the pattern: the player sees a unique annunciation, identifies the failed engine within 15 seconds, selects the correct power control, and recovers with a clean, repeatable sequence. The player-facing tone is flight-deck/checklist language: **select, set, verify, hold, center, confirm**. The binding panel exists as a preflight placard/checklist surface for setting and verifying controls; storage tiers are implementation detail, not player-facing identity or self-expression.

Anti-reference: an arcade RGB keybinding dashboard that blinks, glows, and invites constant tweaking. This system must feel like a preflighted aircraft placard — engraved, calm, and unmissable when something is wrong — not like a settings wizard. The binding panel can be opened deliberately before flight or from pause; it never follows the pilot into the pattern.

## Detailed Design

### Core Rules

1. **The system owns raw input.** OS input events enter this system first. Gameplay, cockpit, camera, and flight systems consume named action states only. UI rebinding and debug tooling may use an explicit raw-event tap owned by this system; no other gameplay code reads raw keyboard, mouse, or gamepad state.

2. **Actions are stable IDs.** Every command has an immutable action ID such as `flight.pitch`, `power.throttle_1`, `cockpit.activate`, `camera.cycle`, `ui.accept`, or `session.pause`. Action IDs are versioned with the action schema; renaming an action requires a schema version bump and a migration rule. `bindings_version` counts binding commits; the action schema version is a separate serialized field. Both participate in the digest.

3. **Action taxonomy and consumer gate.** The action set is tiered; a listed ID is a contract ID, not a feature commitment. Every Active ID is gated on the named consumer below; every Deferred ID is a candidate only and is not bound, shipped, or hashed until promoted.

   | Tier | Action IDs | Required consuming system | Status |
   |------|------------|---------------------------|--------|
   | MVP — flight control | `flight.pitch`, `flight.roll`, `flight.yaw`, `flight.ground_steer`, `flight.brake_main` | #5 Flight Dynamics via `InputSnapshot.flight.*` before integration | Active |
   | MVP — aircraft state | `flight.parking_brake.toggle`, `power.start_1/2`, `power.stop_1/2`, `power.throttle_1/2`, `power.feather_1/2` | #6 Aircraft Configuration & State via `queue_command(action_id, value, tick)`; `power.feather_1/2` also serves #10 Engine-Out Failure & Diagnostics recovery contract | Active |
   | MVP — HUD/session loop | `ui.focus_next`, `ui.focus_prev`, `ui.accept`, `ui.cancel`, `session.pause`, `session.restart_checkpoint` | `ui.*` for minimal guidance/circuit acknowledgment in #7 Mission State Machine & Circuit Flow, rendered by #15 Instruments, HUD & Annunciators; `session.pause` by #2 Deterministic Simulation Core; `session.restart_checkpoint` by #7 for MVP circuit reset and by #14 in Vertical Slice | Active |
   | Deferred — cockpit/camera | `cockpit.focus_next`, `cockpit.focus_prev`, `cockpit.activate`, `cockpit.adjust_inc`, `cockpit.adjust_dec`, `cockpit.release`, `cockpit.hover_select`, `cockpit.quick_lights`, `cockpit.quick_avionics`, `camera.cycle`, `camera.center`, `camera.look_x`, `camera.look_y`, `camera.zoom` | #19 Cockpit Interactivity & Camera Modes; pointer buttons may also be consumed by #17 Menus, Pause & Settings | Vertical Slice only; not in MVP schema |
   | Deferred — aircraft systems depth | `flight.brake_left`, `flight.brake_right`, `flight.trim_elevator`, `flight.trim_rudder`, `flight.trim_aileron`, `power.mixture_1/2`, `power.prop_1/2`, `power.fuel_pump_1/2.toggle`, `power.magneto_1/2.cycle` | #20 Aircraft Systems Depth through #6 Aircraft Configuration & State and #5 Flight Dynamics | Vertical Slice only; not in MVP schema |
   | Deferred — replay/debrief/settings depth | `session.checkpoint_save`, `session.replay_toggle`, `session.replay_play_pause`, `session.replay_step_fwd`, `session.replay_step_back`, `session.quit`, `ui.up`, `ui.down`, `ui.left`, `ui.right`, `ui.scroll_up`, `ui.scroll_down`, `ui.pointer_primary`, `ui.pointer_secondary` | #14 Replay & Checkpoint Recovery, #13 Scoring, Debrief & Logbook, and #17 Menus, Pause & Settings | Vertical Slice/Alpha only; not in MVP schema |

   Engine `1` and `2` controls remain distinct; there is no implicit engine-sync action in MVP. No action may be added to Active without a named consumer GDD/tier and a `bindings_version` bump; promotion from Deferred is a schema change and starts a new replay segment.

4. **Binding source precedence.** The active binding for an action comes from the highest populated tier: runtime override for tests/debug, user profile, default profile, then platform fallback. A lower tier is inert for that action, not additive. User-vs-default conflicts resolve silently in favor of the user; same-tier collisions enter the Conflict state.

5. **Physical input matching.** A binding is identified by device class, device generation, physical code, modifier mask, and direction. Keyboard bindings use physical keys so non-US layouts do not silently displace controls; displayed labels may use layout-aware text. Modifiers use exact matching with the largest matching modifier mask winning; `Shift+E` does not also fire a plain `E` binding.

6. **Context priority.** When ambiguous input could drive multiple actions, the active-context priority is: reserved rebinding cancel, rebind capture, UI modal, session/global, cockpit, power, flight, camera. Priority is data, not binding insertion order. `Escape` and gamepad `Start` are reserved as rebind cancel and cannot be rebound.

7. **Digital arbitration.** Multiple controls bound to one digital action are ORed. Only one pressed event per action edge is emitted, and aggregation is order-independent. One physical control may not bind to two exclusive actions in the same active context; that is a conflict, not a hidden priority win.

8. **Analog arbitration.** For one analog action, the binding with the largest absolute normalized value wins; ties break by device priority `Keyboard > Mouse > Gamepad`, then by lowest canonical control ID. Keyboard and gamepad values are never summed into one axis. Mouse wheel emits discrete notches only, never a continuous flight axis; mouse position is normalized viewport space and mouse delta is available only to `camera.look_x/y` while pointer-captured.

9. **Fixed-tick snapshots.** One immutable `InputSnapshot` is produced per fixed simulation tick, default 60 Hz. OS callbacks append timestamped events to a pending buffer only. At tick start the system sorts events by timestamp/device/code/modifier/event type, applies them to held sets, polls axes and pointer once, resolves conflicts, quantizes analog values, then freezes the snapshot. Events after the boundary belong to the next tick. The snapshot contains tick, action schema version, context mask, per-action held/just-pressed/just-released/value/source, pointer state, `bindings_version`, device generations, focus bit, and checksum.

10. **Quantization before hashing.** Analog values are normalized with the deadzone rule, passed through the response curve and optional fixed-tick smoothing, quantized to 15-bit signed integers in `[-32767, 32767]`, and only then hashed or recorded. Raw floats are never used for replay digests because they drift across devices and builds.

11. **Consumers receive snapshots, not mutable state.** Each consumer receives a read-only snapshot view with its own edge cursor. A one-shot press is consumed once per consumer; no consumer can mutate the shared snapshot. Replay/checkpoint can replace the live source with recorded snapshots, but live device input is blocked during replay injection.

12. **Rebinding is atomic and outside the drill.** Rebinding captures one input at a time, overlays or suspends the simulation, and commits at the next tick boundary with before/after displayed together. No rebinding affordance is reachable during an active failure drill. Reserved cancel or a 5-second timeout aborts with no change.

13. **Navigation cannot be removed.** Every active UI context must retain at least one focus-move action, accept, and cancel. A clear operation that would remove all navigation paths is rejected with an explicit `UNBOUND/CONFLICT` explanation.

14. **No touch and partial gamepad.** Touch input is rejected at the binding layer and touch-to-mouse/mouse-to-touch emulation is disabled in project settings. Gamepad support in MVP is limited to the Active taxonomy: flight basics/main brake/parking brake, throttle/start/stop/feather increment-decrement, and HUD focus/accept/cancel. Camera look and fine cockpit pointer selection are deferred with #19; fine cockpit pointer selection is keyboard/mouse-only when introduced.

15. **Verification gate.** Godot 4.7 input APIs, focus separation, input buffering, and SDL3 gamepad identity must be verified against the installed binary before implementation is considered architecture-ready. The GDD specifies behavior; it does not lock an unverified API.

16. **Unscaled UI/session pulses versus the digest.** Local UI/session pulses such as hover/focus highlight, rebind listening/cancel feedback, conflict/unbound status refresh, and pause-banner display are consumed immediately on the unscaled channel, are not held across ticks, and never enter `InputSnapshot`, `pulse_mask`, or the replay digest. A pulse that changes authoritative state — focused `ui.accept`/`ui.cancel`, a `session.pause` resume press, `session.restart_checkpoint`, checkpoint/replay commands, `session.quit`, or a binding commit/revert — is latched by Input once as a tick-stamped command and emitted in `pulse_mask` of the first fixed tick that applies it; the digest changes only at that tick. While gameplay ticks are frozen, the unscaled path may emit a tick-stamped `session.pause` resume request/authorization for #2, but it does not clear the freeze, set game-flow state, or resume gameplay. #2 Deterministic Simulation Core owns the authoritative pause/resume latch and applies it on the first fixed tick it runs. Non-state pulses are discarded after use; all other authoritative latches are applied on their first fixed tick, never replayed as stale raw edges. No unscaled pulse may mutate gameplay, aircraft, mission, replay, or game-flow state directly.

### States and Transitions

| State | Entry Condition | Exit Condition | Behavior |
|-------|----------------|----------------|----------|
| Input Active | Default on session start; valid rebinding commit; conflict resolved; resume from Suspended | `request_rebind` → Rebinding; pause/focus loss/modal UI → Suspended; same-tier conflict → Conflict | Produces full gameplay + UI/session snapshots. Gameplay axes, edges, and commands are live. |
| Rebinding | Pilot opens binding panel and focuses a row; conflict resolution chooses an action | Valid non-reserved event → commit at next tick → Input Active; duplicate → Conflict; reserved cancel/timeout → Input Active with no change | Captures the first valid input only. Gameplay inputs remain neutral; simulation is overlaid/suspended. Shows listening, before/after, and displaced binding text. |
| Suspended | Pause, window focus loss, modal UI, or explicit scene-tree suspend | Resume condition clears → Input Active; new same-tier conflict → Conflict | Gameplay axes are zero and edges cleared. UI/session pulses continue on an unscaled channel. The first resumed tick suppresses `just_pressed` until each held key is released. Pre-resume queued gameplay events are dropped. |
| Conflict | One control is bound to two exclusive actions, same-tier collision is committed, or required navigation is removed | Resolve action → Rebinding; revert defaults → Input Active; cancel → Suspended or Input Active according to origin | Gameplay inputs are neutral and a safe retained map is shown for UI/session. Conflict markers persist until resolved and are never timeout-cleared. |

All state transitions take effect at the next fixed-tick boundary for authoritative state. Local UI feedback may render on the unscaled channel under Core Rule 16; a resume input on that channel is only a request/authorization to #2, and #2's authoritative pause/resume latch takes effect on the first fixed tick it runs. No transition can split a snapshot or change a binding schema without incrementing `bindings_version`.

### Interactions with Other Systems

| System | Data Flow | Interface | Owner |
|--------|-----------|-----------|-------|
| 5 Flight Dynamics (downstream, hard) | `InputSnapshot.flight.*` → `apply_controls(action_state, tick)` before physics integration | Immutable snapshot view; quantized axis values; per-consumer edge cursor | Input owns mapping, deadzone, quantization, and conflict resolution. Flight Dynamics owns aerodynamic interpretation, trim integration, and ground-steering curve. |
| 6 Aircraft Configuration & State (downstream, hard) | `power.*`, `cockpit.*`, discrete `flight.*` → `queue_command(action_id, value, tick)`; rejections return as UI/debrief events | Command queue with action ID, value, tick, and source generation | Input owns command identity and debounce. Aircraft Configuration owns legality, interlocks, per-engine state, and failure response. |
| 7 Mission State Machine & Circuit Flow (downstream, MVP hard for UI loop) | `ui.focus_next/prev`, `ui.accept`, `ui.cancel`, `session.restart_checkpoint` → guidance acknowledgment and circuit reset | Named action commands with tick and source generation | Input owns action identity; #7 owns circuit state and reset authorization. |
| 10 Engine-Out Failure & Diagnostics (downstream, MVP hard for recovery input) | `power.feather_1/2` → recovery action path | Command ID per engine with tick | Input owns command identity; #10 owns failure flags, diagnosis rules, and recovery legality. |
| 14 Replay & Checkpoint Recovery (downstream, hard for replay/checkpoint) | `InputSnapshot` stream → recorder keyed by tick; playback injects identical snapshots into a virtual source | Versioned snapshot stream with checksum, schema version, and device generations | Input owns the canonical snapshot format and digest. Replay owns storage, seek, checkpoint boundaries, and replay injection. |
| 15 Instruments, HUD & Annunciators (downstream, MVP hard for guidance display) | Minimal guidance/circuit acknowledgment actions → rendered prompts and readouts | Named UI action commands; text/status strings | Input owns action state; #15 owns display layout and annunciation rules. |
| 19 Cockpit Interactivity & Camera Modes (downstream, hard for those features) | `cockpit.*`, `ui.*`, normalized pointer coordinates, `camera.*` → focus/hit-test/mode controller | Named action verbs plus pointer/button state; no raw device events | Input owns pointer normalization and action verbs. Cockpit/Camera owns the focus ring, click targets, hover state, and mode transitions. |
| 13, 17, 20 (downstream, deferred) | Replay/debrief/settings and aircraft-depth actions activate when those systems are promoted | Schema promotion with consumer gate | Input owns schema versioning; target systems own legality and presentation. |
| 18 Accessibility & UI Scaling (rule dependency) | Shape + text + color baseline, captions, and 100/125/150% legibility at 1280×720 constrain binding UI feedback | UI requirement contract | Input owns binding status text and state; #18 owns the scaling/accessibility standard. |

Hard dependencies are required for the target feature to function. Bidirectional consistency with downstream GDDs is provisional because those documents do not exist yet.

## Formulas

### gamepad_deadzone_normalized_value

The `gamepad_deadzone_normalized_value` formula is defined as:

`gamepad_deadzone_normalized_value = quantize(smooth(smoothing_alpha, curve(curve_exponent, deadzone_correct(raw)), tick))`

`corrected_axis = sign(axis) * max(0, abs(axis) - deadzone) / (1 - deadzone)` is the per-axis baseline for 1D axes/triggers and table values. For a 2D stick, use radial scaling instead when `radius > deadzone`: `k = (radius - deadzone) / ((1 - deadzone) * radius)`, giving `(corrected_x, corrected_y) = (raw_x * k, raw_y * k)` and preserving direction. If `radius <= deadzone`, the corrected pair is `(0, 0)`. The two corrections are alternatives; do not apply both to the same sample.
`curved = sign(corrected) * abs(corrected) ^ curve_exponent`
`smoothed[k] = smoothed[k-1] + smoothing_alpha * (curved[k] - smoothed[k-1])`
`quantized = clamp(round(smoothed * 32767), -32767, 32767)`

**Variables:**

| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| raw | float | -1.0 to 1.0 (axes), 0.0 to 1.0 (triggers) | device | Raw axis or trigger sample before correction |
| deadzone | float | 0.05 to 0.35; default 0.18 for sticks, 0.10 for triggers | data file | Dead-band below which input is treated as zero |
| radius | float | 0.0 to 1.414 | calculated | Hypotenuse of a 2D stick sample |
| scale | float | 0.0 to 1.0 | calculated | Radial correction factor `k = (radius - deadzone) / ((1 - deadzone) * radius)` |
| curve_exponent | float | 0.5 to 2.0; default 1.0 | data file | Response curve exponent; 1.0 is linear |
| smoothing_alpha | float | 0.0 to 1.0; default 1.0 | data file | Fixed-tick smoothing factor; 1.0 disables smoothing |
| quantized | int | -32767 to 32767 | calculated | Final fixed-point action value stored in snapshots |

**Output Range:** `quantized` is `-32767` to `32767`; digital binds contribute `0` or `32767`. A stick inside the deadzone produces exactly `0`.
**Example:** With `deadzone = 0.20`, `curve_exponent = 1.0`, `smoothing_alpha = 1.0`, and `(raw_x, raw_y) = (0.45, 0.10)`, the radius is approximately `0.46098`, which is greater than the deadzone, so radial scaling applies: `k ≈ 0.70767`, `(corrected_x, corrected_y) ≈ (0.31845, 0.07077)`, which quantizes to approximately `(10435, 2319)` with the 32767 scale. The per-axis baseline would be `(0.3125, 0)`, but it is used for 1D/table checks only and is not the 2D stick result because it would discard the y component and change direction.

### action_snapshot_digest

The `action_snapshot_digest` formula is defined as:

`action_snapshot_digest = FNV1a64(LE_bytes(tick, action_schema_version, bindings_version, device_generations, focus_bit, quantized_action_values, edge_masks, pulse_mask))`

**Variables:**

| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| tick | uint32 | 0 to 4294967295 | calculated | Fixed simulation tick number |
| action_schema_version | uint16 | 0 to 65535 | calculated | Version of the action ID schema and migration rule |
| bindings_version | uint16 | 0 to 65535 | calculated | Version incremented on any binding commit |
| device_generations | uint8 array | 0 to 255 per device | device | Generation tag that changes on device hotplug |
| focus_bit | bool | true/false | calculated | Whether the application owns input focus |
| quantized_action_values | int16 array | -32767 to 32767 | calculated | Per-action fixed-point values after arbitration |
| edge_masks | uint64 | bit field | calculated | Just-pressed and just-released bits |
| pulse_mask | uint64 | bit field | calculated | Digest-bound one-tick authoritative UI/session pulse bits; unscaled local UI/session feedback pulses are excluded |
| digest | uint64 | hexadecimal | calculated | Canonical replay/checkpoint checksum |

**Output Range:** `digest` is a 64-bit value. Identical snapshots must produce an identical digest; any change to serialized tick, action schema version, bindings version, device generation, focus, value, edge, or digest-bound pulse must produce a different digest with overwhelming probability. Unscaled local UI pulses do not change the digest.
**Example:** Reference vector `V1` serializes core fields for tick `1800`, `PITCH = -8192`, `THROTTLE_UP = 32767`, and a `PAUSE` digest-bound edge mask `0x0000000000000004`; its computed digest is pinned in `tests/fixtures/input/digest_vectors.json` rather than hardcoded in prose. Production vector `V2` adds action schema version, bindings version, device generations, and focus, and must reproduce its fixture-pinned result byte-for-byte.

### input_to_response_latency_budget

The `input_to_response_latency_budget` formula is defined as:

`input_to_response_latency_budget = (L_avg, L_max)`

`L_avg = poll_interval/2 + mapping_time + normalization_time + sample_phase_wait + simulation_time + present_time`
`L_max = poll_interval + mapping_time + normalization_time + tick_interval + simulation_time + present_time`

`L` prices fixed-tick gameplay paths only: OS event → mapping → normalization/quantization → snapshot digest → simulation → present. Unscaled UI/session feedback uses `L_ui = ui_dispatch_time + render_wait`, never claims the gameplay budget, and does not enter the digest unless it changes authoritative state under Core Rule 16.

**Variables:**

| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| poll_interval | float ms | 1.0 to 8.0 | device | Device polling period; keyboard/mouse 1 ms, gamepad 8 ms |
| mapping_time | float ms | 0.1 to 0.5 | calculated | Remap lookup and conflict resolution; budget 0.2 ms |
| normalization_time | float ms | 0.1 to 0.3 | calculated | Deadzone, quantization, and digest; budget 0.2 ms |
| sample_phase_wait | float ms | 0.0 to tick_interval | calculated | Time from event arrival to next fixed-tick boundary |
| simulation_time | float ms | 1.0 to 4.0 | calculated | Dynamics step compute; budget 2.0 ms |
| present_time | float ms | 0.0 to 16.7 | calculated | Render/present latency at 60 fps |
| tick_interval | float ms | 8.3 to 33.3 | data file | Fixed tick period; default 16.7 ms at 60 Hz |
| ui_dispatch_time | float ms | 0.1 to 8.0 | calculated | Unscaled routing/validation for local UI/session feedback |
| render_wait | float ms | 0.0 to 16.7 | calculated | Wait to the next presented frame at 60 Hz |

**Output Range:** At 60 Hz (frame/tick = 16.7 ms) the hierarchy is:

| Tier | Path | Target | Ceiling | Scope |
|------|------|--------|---------|-------|
| U0 Local feedback | `L_ui`; unscaled, no snapshot/digest | ≤8.0 ms p95 | ≤16.7 ms (1 frame) | UI hover/focus, rebind listening/cancel, conflict/unbound markers, pause banner |
| G1 Critical gameplay | `L_avg`/`L_max` with digest | `L_p99 ≤33.3 ms` (2 frames) | `L_max ≤50.0 ms` (3 frames, hard) | Flight attitude/steer/brake and power controls used in failure drill; input-layer cost ≤0.5 ms p95 |
| G2 Standard gameplay | `L_avg`/`L_max` with digest | `L_p99 ≤50.0 ms` (3 frames) | ≤83.3 ms (5 frames, hard) | Parking brake, startup/shutdown power, promoted secondary controls |
| S1 Status text | `L_ui`; unscaled | ≤50.0 ms (3 frames) | ≤83.3 ms (5 frames) | Binding prompt and non-authoritative status text |
| S2 Atomic apply | next tick boundary + render | ≤83.3 ms (5 frames) | ≤100.0 ms (6 frames) | Binding commits, restore defaults; version/digest segment boundary |
| S3 Session flow | unscaled request/authorization only; authoritative game-flow latch owned by #2 and applied on the first fixed tick it runs | ≤100.0 ms (6 frames) | ≤150.0 ms (9 frames) | Pause/quit/save/checkpoint/replay commands; local ack may use U0 |

No tier may borrow a looser ceiling from another tier; if one pulse triggers both feedback and gameplay, both tier budgets apply. At these limits, the input layer consumes at most `0.05 s` of the 15-second failure-identification budget for critical gameplay.
**Example:** Mouse with a 1 ms poll gives `0.5 + 0.2 + 0.2 + 8.3 + 2.0 + 16.7 = 27.9 ms` typical-average latency, not a G1 PASS by itself: G1 is `p99 ≤33.3 ms`, and the `[EV-LATENCY]` critical-input capture criterion is the authority for PASS/FAIL. A gamepad worst-case estimate with a 16.7 ms wait gives `43.8 ms`, under the G1 hard ceiling; tick-boundary alignment or a 120 Hz simulation tick reduces this to roughly `35.4 ms` worst-case estimate and `31.4 ms` typical-average. These numbers do not apply to U0/S tiers.

## Edge Cases

- **If two controls are bound to one action**: OR digital presses and choose the largest absolute analog value, using the lowest canonical control ID on ties. This preserves one edge per action and keeps replay digests order-independent.
- **If one physical control is bound to two exclusive actions in the same context**: enter Conflict, show both action rows with the specific input named, and retain the last safe map for UI/session only. Silent priority resolution would make the same hardware mean different things across sessions.
- **If opposite directions of one signed axis are pressed together**: resolve to zero for digital pairs and subtract with clamp for analog pairs. An ambiguous opposing command must produce one value, not two competing values.
- **If a binding would remove the last focus-move, accept, or cancel in an active UI context**: reject the clear, keep the previous binding, and display `UNBOUND` plus the required-action reason. Removing navigation would trap the player in a menu.
- **If the window loses focus**: neutralize all held actions, emit one fall edge per previously held action, set the focus bit false, and ignore new events until refocus. Stuck keys would drift aircraft controls and desynchronize replay.
- **If a gamepad disconnects**: zero its axes and buttons, increment its device generation, re-resolve affected actions to keyboard fallback where defined, and stamp the generation in the snapshot header. Device indices can be reused after hotplug.
- **If a rebinding commits while the simulation is running**: defer to the next fixed-tick boundary, increment `bindings_version`, neutralize affected actions, and start a new replay segment. A mid-frame mapping change would make the digest inconsistent with the bindings that produced it.
- **If press and release for one action arrive in the same sampling window**: resolve from the final state at the snapshot boundary, emit a fall edge only if the previous snapshot was held, and record a one-tick pulse only when the pulse is digest-bound under Core Rule 16; otherwise consume it on the unscaled UI channel and discard it after use. The snapshot is authoritative; sub-tick chatter must not create phantom edges.
- **If multiple consumers read the same snapshot**: give each consumer a read-only view and an independent edge cursor. Shared mutable state would make behavior order-dependent and allow one-shot actions to be consumed twice.
- **If the game is paused or suspended**: freeze gameplay ticks and the digest stream, keep UI/session on an unscaled channel, and drop pre-resume queued events. Otherwise pause-time input would accumulate into a false burst or shift replay alignment.
- **If a touch event arrives**: ignore it and log once per session in diagnostics. Touch is out of scope and must not leak through emulation.
- **If an unknown device class or event type arrives**: ignore it, do not bind it, and record a throttled diagnostic. Unknown input must never enter replay hashes or conflict state.
- **If Godot 4.7 differs from 4.6-era docs for `just_pressed`, InputMap mutation, deadzones, accumulated input, focus routing, or device IDs**: treat the behavior as unresolved, route all reads through the single adapter, record the engine version in diagnostics, and block architecture sign-off until verified. API drift must not leak into replay determinism.

## Dependencies

| System | Direction | Nature of Dependency |
|--------|-----------|---------------------|
| 5 Flight Dynamics | 5 depends on this | Hard: consumes `InputSnapshot.flight.*` as quantized action state before integration |
| 6 Aircraft Configuration & State | 6 depends on this | Hard: consumes command IDs for power, cockpit, and discrete flight actions |
| 7 Mission State Machine & Circuit Flow | 7 depends on this | Hard for MVP guidance/circuit acknowledgment: consumes UI accept/cancel/focus and circuit reset commands |
| 10 Engine-Out Failure & Diagnostics | 10 depends on this | Hard for MVP recovery input: consumes per-engine feather command IDs |
| 14 Replay & Checkpoint Recovery | 14 depends on this | Hard for replay/checkpoint: consumes versioned snapshot stream and checksums |
| 15 Instruments, HUD & Annunciators | 15 depends on this | Hard for MVP guidance display: consumes UI action state to render minimal prompts |
| 19 Cockpit Interactivity & Camera Modes | 19 depends on this | Hard for cockpit/camera: consumes named action verbs and normalized pointer state; no raw bindings outside this system |
| 13, 17, 20 | They depend on this when promoted | Deferred schema consumers for debrief, settings, menus, pointer buttons, and aircraft systems depth |
| 18 Accessibility & UI Scaling | This references 18's rule contract | Rule dependency: binding UI feedback must satisfy redundant shape/text/color and 100/125/150% legibility at 1280×720 |
| 2 Deterministic Simulation Core | Provisional alignment only | Rule/ownership alignment: #2 owns pause/resume/quit/game-flow and the authoritative fixed-tick latch; Input supplies action snapshots plus unscaled session requests/authorizations only. A resume request/authorization never clears the freeze itself and takes effect only when #2 applies the latch on the first fixed tick it runs; fixed-tick rate and physics-frame semantics must align with snapshot cadence |

No upstream GDD is a hard prerequisite. Downstream dependencies are provisional until their GDDs exist; this system defines the expected contract for them.

## Tuning Knobs

| Parameter | Current Value | Safe Range | Effect of Increase | Effect of Decrease |
|-----------|--------------|------------|-------------------|-------------------|
| Stick deadzone | 0.18 | 0.05–0.35 | Less accidental drift; more lost fine control | More precision; more accidental small inputs |
| Trigger deadzone | 0.10 | 0.00–0.25 | Avoids accidental trigger taps | Faster response; noise and drift become visible |
| Response curve exponent | 1.0 | 0.5–2.0 | Finer center control, faster approach to full | Coarser center, more linear/arcade response |
| Smoothing alpha | 1.0 (off) | 0.0–1.0 | More smoothing but adds lag and replay complexity | Crisper response; more raw device noise |
| Fixed tick rate | 60 Hz | 30–120 Hz | Lower sample-phase latency; higher update cost; changes replay timelines | Lower CPU cost; higher latency and coarser edges |
| Quantization scale | 32767 | Fixed protocol invariant | Higher precision but wider snapshots | Lower precision; cannot go below protocol floor without migration |
| Digest algorithm | FNV-1a 64 | Fixed protocol invariant | Different algorithm requires replay migration | Same |
| Hold counter cap | 65535 ticks | Fixed cap | None | None |
| Rebind timeout | 5 seconds | 3–10 seconds | More time to capture; longer accidental suspension | Faster recovery; more accidental aborts |
| Conflict debounce | 2 ticks | 0–10 ticks | Fewer false conflicts; slower conflict feedback | Immediate feedback; more transient chatter |
| Pulse window | 1 tick | Fixed at 1 for determinism | Would create multi-tick duplicate edges | Would lose UI pulses |
| Mapping time budget | 0.2 ms | 0.1–0.5 ms cap | More headroom but slower input | Faster input; may miss conflict resolution at high action counts |
| Normalization time budget | 0.2 ms | 0.1–0.3 ms cap | More headroom but slower input | Faster input; may miss digest/deadzone work |
| Local UI feedback target / ceiling | 8.0 / 16.7 ms | 4.0–8.0 / 16.7 ms | Faster local feedback | Slower local feedback; may feel laggy |
| Critical gameplay p99 target | 33.3 ms | 16.7–33.3 ms | Looser feel target | Tighter target; may be impossible on target hardware |
| Critical gameplay hard ceiling | 50.0 ms | 33.3–50.0 ms | More spike tolerance | Fewer tolerated spikes; may fail on target hardware |
| Standard gameplay target / ceiling | 50.0 / 83.3 ms | 33.3–50.0 / 50.0–83.3 ms | Looser secondary-control response | Tighter response; may miss slower hardware |
| Status/binding text target / ceiling | 50.0 / 83.3 ms | 33.3–50.0 / 50.0–83.3 ms | Looser text feedback | Tighter text feedback; no gameplay effect |
| Binding/session apply target / ceiling | 83.3 / 100.0 ms | 50.0–83.3 / 83.3–100.0 ms | More time for atomic commit | Faster commit; risk at tick boundary |
| Session/menu command target / ceiling | 100.0 / 150.0 ms | 50.0–100.0 / 83.3–150.0 ms | Looser flow feedback | Tighter flow feedback; no direct gameplay authority |
| Context priority order | Reserved cancel → rebind → UI modal → session → cockpit → power → flight → camera | Data-defined order | Changes which ambiguous action wins | Same |
| Device priority | Keyboard > Mouse > Gamepad for ties | Data-defined order | Changes analog tie resolution | Same |

Protocol invariants (`quantization scale`, `digest algorithm`, `pulse window`, `hold counter cap`) are not balance knobs and require a replay schema migration to change.

## Visual/Audio Requirements

| Event | Visual Feedback | Audio Feedback | Priority |
|-------|----------------|---------------|----------|
| Rebind success | Cyan circle containing `✓` + `NOM`, steady outline; `BOUND — [action] ← [device/input]` on the action row and summary. Cyan focus brackets clear on commit. | Optional 40–60 ms dry accept tick at −18 to −24 dBFS; silence is acceptable when the row visibly commits. | Medium |
| Duplicate binding | Red filled square containing `✕` + `FAULT` in the row gutter, solid emphasis with a measured severity bar; `CONFLICT — [input] used by [action A] and [action B]` on every affected row. Persistent until resolved. | None; buzzers would collide with annunciator timbres and add fatigue. | High |
| Unbound action | Amber diamond containing `!` + `CAUT` with dashed outline on the hollow keycap; `UNBOUND — [action] has no input`. Persistent in row and list. | None; absence cannot be played. | High |
| Active device switch | Cyan selection rail/tab on the active device; `ACTIVE DEVICE — [device]` plus input source on rows. Forced fallback adds amber diamond containing `!` + `CAUT — FALLBACK`. | One neutral 60–80 ms tick on completed switch only; no cue for detection or attempt. | Medium |
| Paused/suspended input | Graphite/deep-shadow pause surface with one cyan selection rail; `INPUT PAUSED — [reason] — no capture / resume: [input]`. Keep fault/caution markers visible. No flight-HUD banner. | None; duck the sim bed over ≤150 ms and restore on resume. | High |
| Restore defaults | Cyan circle containing `✓` + `NOM`, steady outline; `DEFAULTS RESTORED — [n] bindings reset`; then show any remaining unbound or conflict states with their own markers. | None. | Medium |
| Listening for input | Cyan focus brackets `[ ]` with slow ≤1.2 Hz pulse; `PRESS INPUT… 5s`; stop animation after 3 seconds. | None. | Medium |

All status uses redundant shape + text + color; text is authoritative. Nominal/saved = steady cyan circle containing `✓` + `NOM`; caution = amber diamond containing `!` + `CAUT` with dashed outline; fault = red filled square containing `✕` + `FAULT` with solid emphasis and measured severity bar. Green-grey is inactive structure/secondary metadata only; cyan is nominal/selection/listening; amber is caution/unbound/fallback; red is confirmed fault/conflict only, including required-navigation removal. Panels use graphite/deep shadow with instrument-white text. No decorative glow, particles, 3D LEDs, hover-only tooltip, or color-only meaning; approved steady low glow on nominal/focus and icon-local pulses stay backups, never sole cues. Lead with short code words and wrap detail below so rows remain legible at 100%, 125%, and 150% at 1280×720.

## Game Feel

### Feel Reference

**Cessna placard + Garmin G5**: engraved legends, positive detents, one-step calm affirmation, instrument typography, muted green/amber. The borrowed quality is that every state is readable at a glance and every confirmation is firm but quiet. Anti-reference: arcade key-configuration screens with blinking red `KEY IN USE`, neon RGB glow, strobe alerts, “press any key” accepting multiples, modal stacks, punitive error beeps, or touch-style floating pills.

### Input Responsiveness

| Action / feedback | Latency tier | Target (ms) | Ceiling (ms) | Frame budget at 60 fps | Notes |
|-------------------|--------------|-------------|--------------|------------------------|-------|
| UI hover/focus highlight | U0 Local feedback | 8.0 | 16.7 | ≤1 frame | Unscaled; local renderer only; no snapshot/digest |
| Rebind capture acknowledge | U0 Local feedback | 8.0 | 16.7 | ≤1 frame | Listening-state confirmation only; gameplay inputs remain neutral; commit still occurs at tick boundary |
| Duplicate-binding fault marker recompute | U0 Local feedback | 8.0 | 16.7 | ≤1 frame | Red filled square/`✕` marker only; safe retained map stays live; gameplay suppression applies at next tick |
| Critical flight/power input | G1 Critical gameplay | 33.3 p99 | 50.0 hard | ≤2 frames, ≤3 hard | `flight.pitch/roll/yaw/ground_steer/brake_main`, `power.throttle_1/2`, `power.feather_1/2` during failure drill; snapshot + digest + sim + present |
| Secondary/startup controls | G2 Standard gameplay | 50.0 p99 | 83.3 hard | ≤3 frames, ≤5 hard | `flight.parking_brake.toggle`, `power.start_1/2`, `power.stop_1/2`; promoted trim/mixture/prop/fuel/magneto enter this tier in Vertical Slice |
| On-screen binding prompt | S1 Status text | 50.0 | 83.3 | ≤3 frames, ≤5 hard | Text-first; unscaled; may render before tick |
| Restore defaults apply | S2 Atomic apply | 83.3 | 100.0 | ≤5 frames, ≤6 hard | Commit at next tick boundary; increment `bindings_version` and start replay segment |
| System/menu commands | S3 Session flow | 100.0 | 150.0 | ≤6 frames, ≤9 hard | Pause ack may use U0; authoritative transition at next tick; quit/save/checkpoint/replay depth deferred except MVP `session.restart_checkpoint` circuit reset |

### Animation Feel Targets

| Animation | Startup Frames | Active Frames | Recovery Frames | Feel Goal | Notes |
|-----------|---------------|--------------|----------------|-----------|-------|
| Binding row state change | 0 | 1 | 0 | Immediate placard-like state change | No tween; text and shape appear together |
| Rebinding listen indicator | 0 | 1 | 0 | Calm bracket state | Brackets appear immediately; slow pulse starts after 180 ms and stops after 3 s, then the bracket remains steady through the remaining 5 s listening window |
| Fault marker appearance (duplicate binding) | 0 | 1 | 0 | Unmissable but non-startling | Red filled square/`✕` marker persists until resolution; no flashing |
| Restore defaults result | 0 | 1 | 0 | Firm confirmation | Shows remaining unbound/conflict states immediately |

### Impact Moments

| Impact Type | Duration (ms) | Effect Description | Configurable? |
|-------------|--------------|-------------------|---------------|
| Hit-stop | 0 | None — freezing input would corrupt feel and determinism | No |
| Screen shake | 0 | None — input errors are status, not impacts | No |
| Camera impact | 0 | None | No |
| Controller rumble | 0 | None — rumble could be confused with aircraft faults | No |
| Time-scale slowdown | 0 | None — would violate fixed-tick determinism | No |

### Weight and Responsiveness Profile

- **Weight**: Light and reactive at the action layer; the aircraft provides the inertia, not the input system.
- **Player control**: High control outside active failure drills; the pilot can cancel rebinds, restore defaults, and see conflicts without leaving preflight, pause, or binding surfaces. During an active failure drill, no rebinding panel, row, prompt, or binding affordance is reachable; the controls stay focused on the aircraft and recovery sequence.
- **Snap quality**: Crisp and binary for digital actions; smooth but quantized and deterministic for analog actions.
- **Acceleration model**: No input-owned acceleration. Deadzone correction and optional fixed-tick smoothing are explicit tuning knobs, defaulting to off for simulation feel.
- **Failure texture**: Fair and readable. Errors never punish; they name the exact action/device and persist until resolved.

### Feel Acceptance Criteria

- [ ] In a five-tester playtest, no more than one tester volunteers “floaty”, “slippery”, “unresponsive”, “flashy”, or “gamey” for controls or binding feedback; results retained under `EV-PLAYTEST`.
- [ ] In UI-tree and screenshot captures of an active engine-out drill, no rebinding panel, row, prompt, or binding affordance is present.
- [ ] At 60 fps with `EV-LATENCY` evidence, critical flight inputs meet G1 targets and testers do not report needing to press a key twice.
- [ ] Captured binding-state screenshots show persistent red filled square/`✕` fault and amber diamond/`!` caution markers with no blinking or punitive sound; any audio event matches the Visual/Audio table.
- [ ] At 100%, 125%, and 150% scale at 1280×720, binding text is unclipped with color removed from the capture.

## UI Requirements

| Information | Display Location | Update Frequency | Condition |
|-------------|-----------------|-----------------|-----------|
| Current bindings (`ACTION — SPACE [KB]`) | Binding panel rows; preflight check and pause-overlay control reference only. Never flight HUD. | On commit, device change, or conflict change | Preflight, pause, or binding panel; hidden during flight unless the pilot opens a pause/binding surface |
| Active input device (`KEYBOARD`, `MOUSE`, `GAMEPAD (partial)`) | Binding panel header and preflight/pause device summary only. Never flight HUD corner. | On first valid event or focus change | Read on preflight, pause, or binding surfaces; flight HUD shows aircraft state only |
| Conflict warning (`CONFLICT · <action> · DEVICE <name> · MODE <x>`) | Binding row gutter plus sticky footer in preflight/pause/binding panel. Never flight HUD. | On conflict detection and resolution | State is Conflict; persists until resolved |
| Unbound action | Binding row gutter and binding list in preflight/pause/binding panel. Never flight HUD. | On clear, migration, or restore | Action has no binding or required navigation was removed |
| Restore defaults (`RESTORE DEFAULTS · [n] changed`) | Panel footer, never flight HUD | On diff count change | Binding differs from default |
| Paused/suspended input banner | Pause overlay / suspended-input surface only; no flight-HUD banner | On suspend/resume | State is Suspended; includes reason and resume input |
| Device fallback marker | Device summary on preflight/pause/binding surfaces and affected binding rows. Never flight-HUD badge. | On device loss or arbitration change | Forced fallback occurred; surfaced only in preflight, pause, or binding panel |

The rebinding UI is a UX surface and should receive a dedicated `design/ux/[screen].md` spec before epics are written. Input-device, binding, conflict, unbound, fallback, and pause status appear only in preflight, pause, or binding surfaces; none is drawn in the flight HUD while input is accepted.

## Cross-References

| This Document References | Target GDD | Specific Element Referenced | Nature |
|--------------------------|-----------|----------------------------|--------|
| `InputSnapshot.flight.*` handed to flight controls | `design/gdd/flight-dynamics.md` | `apply_controls(action_state, tick)` contract | Ownership handoff |
| Power/cockpit/discrete flight action commands | `design/gdd/aircraft-configuration-state.md` | `queue_command(action_id, value, tick)` | Ownership handoff |
| Minimal UI/circuit acknowledgment and circuit reset | `design/gdd/mission-state-machine-circuit-flow.md` | Guidance acknowledgment and `session.restart_checkpoint` reset | Ownership handoff |
| Per-engine feather command for recovery | `design/gdd/engine-out-failure-diagnostics.md` | `power.feather_1/2` recovery contract | Ownership handoff |
| Versioned snapshot stream and checksums | `design/gdd/replay-checkpoint-recovery.md` | Snapshot recorder and replay injection source | Ownership handoff |
| Minimal guidance prompts rendered to HUD | `design/gdd/instruments-hud-annunciators.md` | UI action state to text/status readout | Ownership handoff |
| Named cockpit/camera action verbs and normalized pointer state | `design/gdd/cockpit-interactivity-camera-modes.md` | Focus/hit-test/mode controller inputs | Ownership handoff |
| Deferred debrief, settings, and aircraft-depth actions | `design/gdd/scoring-debrief-logbook.md`, `design/gdd/menus-pause-settings.md`, `design/gdd/aircraft-systems-depth.md` | Deferred action promotion contracts | Ownership handoff |
| Redundant shape + text + color; 100/125/150% at 1280×720 | `design/gdd/accessibility-ui-scaling.md` | Accessibility and UI scaling baseline | Rule dependency |
| Fixed simulation tick cadence alignment | `design/gdd/deterministic-simulation-core.md` | Fixed tick rate and physics-frame semantics | Rule dependency |

All referenced target GDDs are undesigned at the time of authoring; rows define expected contracts rather than confirmed values.

## Acceptance Criteria

- **GIVEN** a default-profile binding for `flight.pitch` and an instrumented consumer adapter counting raw OS events, **WHEN** the pilot presses the bound physical key during one fixed tick, **THEN** the next `InputSnapshot` contains the quantized `flight.pitch` value from that binding and the adapter's raw-event counter is unchanged. `[EV-MAPPING]`
- **GIVEN** a static scan of gameplay scripts, **WHEN** the raw-input audit runs, **THEN** no raw `InputEvent` or direct `Input.is_*` polling exists outside the owned adapter and rebinding/debug tap. `[EV-MAPPING]`
- **GIVEN** runtime override, user, default, and platform fallback tiers each binding a different physical control for `flight.pitch`, **WHEN** the session starts, **THEN** the runtime override wins; **GIVEN** the override is removed, **WHEN** the session restarts, **THEN** the user binding wins, default and fallback contribute no binding or edge, and no Conflict state is entered for the user/default disagreement. `[EV-MAPPING]`
- **GIVEN** a committed action rename, **WHEN** a snapshot recorded under the previous schema is replayed, **THEN** the migration rule maps old ID to new and the digest is reproducible under the incremented schema version; with no migration rule the replay is rejected with an explicit schema error. `[EV-DIGEST]`
- **GIVEN** the action manifest with a `consuming_system` column, **WHEN** the MVP action set is validated, **THEN** every Active action ID names a consuming downstream system and no Deferred action appears in the MVP schema. `[EV-MAPPING]`
- **GIVEN** two distinct physical controls bound to digital action `ui.accept`, **WHEN** both are pressed in each order across two otherwise identical ticks, **THEN** each tick emits exactly one just-pressed edge with identical digest-relevant edge masks, and releases emit no edge unless the action was held in the prior snapshot. `[EV-MAPPING, EV-DIGEST]`
- **GIVEN** one physical control committed to two exclusive actions in the same active context, **WHEN** the commit lands at a tick boundary, **THEN** the state becomes Conflict, both rows name that input, gameplay values are neutral in the next snapshot, the last safe map stays live for UI/session, and markers persist across any number of tick boundaries without timeout clearing. `[EV-MAPPING, EV-PLAYTEST]`
- **GIVEN** keyboard and gamepad bindings for one analog action with different normalized values, **WHEN** both are active in a tick, **THEN** only the larger absolute value is written and no sum is formed; **GIVEN** keyboard, mouse, and gamepad bindings quantizing to the same value, **WHEN** arbitration runs, **THEN** keyboard wins; **GIVEN** a mouse/gamepad tie, **WHEN** arbitration runs, **THEN** mouse wins; **GIVEN** two gamepad controls tied, **WHEN** arbitration runs, **THEN** the lowest canonical control ID wins. `[EV-MAPPING]`
- **GIVEN** `E` and `Shift+E` bindings to different actions, **WHEN** `Shift+E` is pressed, **THEN** only the `Shift+E` action gets a pressed edge; **GIVEN** a non-US physical layout, **WHEN** the bound physical key is pressed, **THEN** the same action ID is produced and the displayed label uses layout-aware text. `[EV-MAPPING, EV-PLAYTEST]`
- **GIVEN** one physical input mapped in two active contexts, **WHEN** arbitration runs, **THEN** the higher context wins per the data-defined order (reserved cancel → rebind → UI modal → session → cockpit → power → flight → camera) regardless of insertion order, and reordering the data changes the winner without a code edit. `[EV-MAPPING]`
- **GIVEN** a reserved-cancel attempt or five seconds elapsed in listening state, **WHEN** `Escape`, gamepad `Start`, or the timeout occurs, **THEN** no binding or `bindings_version` changes and the row returns to Input Active showing the prior binding. `[EV-PLAYTEST]`
- **GIVEN** any rebinding row, **WHEN** the pilot attempts to bind `Escape` or gamepad `Start`, **THEN** the capture is rejected with the reserved-input reason. `[EV-PLAYTEST]`
- **GIVEN** deadzone 0.20, curve exponent 1.0, smoothing alpha 1.0, and `(raw_x, raw_y) = (0.45, 0.10)`, **WHEN** normalization and quantization run, **THEN** the pair matches the documented `(0.31845, 0.07077)` radial result within one quantization step; **GIVEN** radius ≤ deadzone, **WHEN** sampled, **THEN** the quantized pair is exactly `(0, 0)`; **GIVEN** `raw = 1.0`, **WHEN** quantized, **THEN** the value is `32767`. `[EV-MAPPING]`
- **GIVEN** deadzone 0.18 and raw 0.5, **WHEN** curve exponents 0.5, 1.0, and 2.0 are applied, **THEN** outputs are monotonically ordered with 1.0 equal to the linear baseline; **GIVEN** smoothing alpha 1.0, **WHEN** identical samples repeat, **THEN** no smoothing lag is introduced. `[EV-MAPPING]`
- **GIVEN** a mouse wheel event during sampling, **WHEN** the snapshot is built, **THEN** it contributes discrete notch counts only and never a continuous flight axis. `[EV-MAPPING]`
- **GIVEN** mouse delta while pointer is not captured, **WHEN** the snapshot is built, **THEN** `camera.look_x/y` receives no delta; **GIVEN** pointer capture is active, **WHEN** mouse delta occurs, **THEN** normalized delta reaches the deferred camera action only when promoted. `[EV-MAPPING]`
- **GIVEN** events timestamped before and after a tick boundary, **WHEN** the snapshot is frozen, **THEN** it contains only the pre-boundary event, includes tick, action schema version, context mask, per-action held/edge/value/source, pointer state, `bindings_version`, device generations, focus bit, and checksum, and each axis and pointer is polled exactly once. `[EV-MAPPING, EV-DIGEST]`
- **GIVEN** digest vector `V1` with the core fields pinned in `tests/fixtures/input/digest_vectors.json`, **WHEN** `action_snapshot_digest` is computed, **THEN** the result matches that fixture; **GIVEN** production vector `V2` with every formula field present, **WHEN** recomputed, **THEN** both results are identical and equal the value pinned in the fixture. `[EV-DIGEST]`
- **GIVEN** a baseline snapshot, **WHEN** exactly one serialized digest field is mutated at a time — tick, action schema version, `bindings_version`, any device-generation byte, `focus_bit`, any quantized value, `edge_masks`, or `pulse_mask` — **THEN** each mutation changes the digest; **GIVEN** a mutation of context mask, pointer coordinates, or per-action source, **WHEN** the digest is recomputed, **THEN** it is unchanged. `[EV-DIGEST]`
- **GIVEN** a UI/session action with press and release in one sampling window and no prior held state, **WHEN** the snapshot is built, **THEN** no just-pressed or just-released edge is emitted, its pulse bit is set for one tick only if digest-bound under Core Rule 16, and the next snapshot clears it; **GIVEN** the prior snapshot was held, **WHEN** the same pair arrives, **THEN** exactly one just-released edge is emitted. `[EV-MAPPING]`
- **GIVEN** a baseline fixed tick and its `InputSnapshot`/digest with no authoritative pulse, **WHEN** each local unscaled pulse is emitted — UI hover/focus highlight, rebind listening/cancel feedback, conflict/unbound status refresh, or pause-banner display — **THEN** that tick's snapshot matches the baseline field-for-field in every field, including unchanged `pulse_mask` and `edge_masks`, and the digest is unchanged. `[EV-MAPPING, EV-DIGEST]`
- **GIVEN** a baseline snapshot stream and one authoritative state-changing pulse latched between fixed ticks — focused `ui.accept`, `session.pause` resume, `session.restart_checkpoint`, checkpoint/replay command, `session.quit`, or binding commit/revert — **WHEN** the first fixed tick applies that latch, **THEN** that tick's `pulse_mask` contains exactly its one tick-stamped bit, no earlier or later tick carries the bit, and the digest changes only at that tick. `[EV-MAPPING, EV-DIGEST]`
- **GIVEN** three held actions with application focus, **WHEN** the window loses focus, **THEN** the next snapshot sets `focus_bit` false, zeroes those axes, emits exactly one just-released edge per action, and ignores events until refocus; **GIVEN** a key still physically held at refocus, **WHEN** the first resumed tick is built, **THEN** no just-pressed edge appears until that control is released and pressed again. `[EV-MAPPING]`
- **GIVEN** a gamepad bound to `flight.pitch`, **WHEN** it disconnects and its generation increments, **THEN** its axis and button values are zero, the new generation appears in the snapshot header and digest input, and `flight.pitch` resolves to its configured keyboard fallback if one exists. `[EV-MAPPING, EV-DIGEST]`
- **GIVEN** both directions of one signed action pressed together, **WHEN** the snapshot is built, **THEN** digital pairs quantize to exactly `0`; **GIVEN** both analog directions non-zero, **WHEN** arbitrated, **THEN** the value is their clamped difference. `[EV-MAPPING]`
- **GIVEN** a rebinding row capturing one input while the simulation runs, **WHEN** a valid non-reserved event arrives, **THEN** no second input is captured, the commit lands at the next tick boundary with before/after text visible, `bindings_version` increments, affected actions are neutral in that snapshot, and the recorder starts a new replay segment keyed to the new version. `[EV-PLAYTEST, EV-DIGEST]`
- **GIVEN** an active engine-out failure drill with annunciation visible, **WHEN** the active UI tree and flight HUD are captured, **THEN** no rebinding panel, row, prompt, or binding affordance is present in the tree or retained screenshot. `[EV-PLAYTEST]`
- **GIVEN** an active UI context, **WHEN** the last focus-move, last accept, and last cancel bindings are each submitted for clearing, **THEN** every clear is rejected, each previous binding remains, and the status text names `UNBOUND` or `CONFLICT` with the required-action reason. `[EV-PLAYTEST, EV-MAPPING]`
- **GIVEN** pause, focus loss, modal UI, or explicit scene-tree suspend, **WHEN** Suspended is entered, **THEN** gameplay axes are 0 and edges cleared in every suspended snapshot, UI/session pulses continue on the unscaled channel, pre-resume queued events are dropped, and the first resumed tick emits no `just_pressed` until each held control is released. `[EV-MAPPING]`
- **GIVEN** an event from an unknown device class or event type, **WHEN** the adapter processes it, **THEN** it is not bound and contributes no edge, value, digest byte, or conflict marker, with one throttled diagnostic per event class. `[EV-MAPPING]`
- **GIVEN** touch-to-mouse emulation disabled in project settings and a synthetic touch event injected, **WHEN** the adapter processes it, **THEN** no binding, edge, value, or digest field changes and diagnostics contain exactly one touch-rejected entry for that session. `[EV-MAPPING]`
- **GIVEN** the partial-gamepad subset, **WHEN** flight basics, power inc/dec, UI nav, accept/cancel, and camera look are supplied by gamepad, **THEN** each yields the same quantized values as its keyboard binding; **GIVEN** only a gamepad is connected, **WHEN** fine cockpit pointer selection is requested, **THEN** no pointer-select action is produced. `[EV-PLAYTEST]`
- **GIVEN** a consumer receives a one-shot action, **WHEN** another consumer reads the same snapshot, **THEN** both see the action once through their own edge cursor and neither can mutate it. `[EV-MAPPING]`
- **GIVEN** a golden recorded snapshot stream injected as the live source, **WHEN** physical device events occur during replay, **THEN** no snapshot field or digest changes and the recorded bytes match the golden fixture byte-for-byte. `[EV-DIGEST]`
- **GIVEN** target hardware `i7-6920HQ + Quadro M2000M` at 1280×720 with a 60 Hz fixed tick and a probe timestamping event arrival, snapshot freeze, and present, **WHEN** a 10-minute scripted capture runs, **THEN** `mapping_time + normalization_time` p95 ≤ 0.5 ms, input-to-response p99 ≤ 33.3 ms, no sample > 50 ms, and total input-layer cost stays within 0.05 s of the 15-second diagnosis budget. `[EV-LATENCY]`
- **GIVEN** each Game Feel responsiveness row, **WHEN** its action class is exercised under the probe, **THEN** hover/focus ≤ 16 ms, capture/conflict/critical flight ≤ 50 ms, binding prompt ≤ 83 ms, secondary/restore ≤ 100 ms, and system/menu ≤ 150 ms ceiling, with each value retained in the `EV-LATENCY` capture. `[EV-LATENCY]`
- **GIVEN** the binding panel at 100%, 125%, and 150% scale at 1280×720, **WHEN** conflict, unbound, listening, paused, and saved states are rendered, **THEN** no status string is clipped, every state has a distinct shape and text string with color removed from the capture, and text meets the #18 minimum size and contrast baseline. `[EV-PLAYTEST]`
- **GIVEN** each Visual/Audio event row, **WHEN** the event is triggered, **THEN** the exact status string and marker from the table appear; for events whose audio column is `None`, **THEN** no event-specific sound plays and, for suspended input, the sim bed ducks over ≤150 ms and restores on resume. `[EV-PLAYTEST]`
- **GIVEN** the installed Godot 4.7 binary and SDL3 gamepad backend, **WHEN** architecture sign-off is requested, **THEN** the `EV-ENGINE` report records engine build hash, focus routing, `InputMap` mutation and edge clearing, deadzone semantics, accumulated-input/buffering settings, and SDL3 device identity/hotplug, each item PASS/FAIL with qa-lead sign-off. `[EV-ENGINE]`
- **GIVEN** the tuning-knob table and a config audit, **WHEN** implementation reads any knob, **THEN** the value resolves from data config, with only quantization scale 32767, FNV-1a 64 digest algorithm, pulse window 1 tick, and hold counter cap 65535 hardcoded. `[EV-MAPPING]`

## Open Questions

| Question | Owner | Deadline | Resolution |
|----------|-------|----------|-----------|
| Do Godot 4.7 custom-build APIs preserve 4.6-era `Input`, `InputMap`, focus, and buffering behavior? | godot-specialist | Before architecture-review | Unresolved; verification checklist recorded in Detailed Design rule 15 |
| Should gameplay bindings use physical key identity or logical keycode for non-US layouts? | game-designer + ux-designer | Before UX spec | Provisional: physical key for gameplay, layout-aware text for display |
| Which exact partial-gamepad subset ships in MVP? | game-designer + gameplay-programmer | Before vertical slice | Provisional: flight basics, power inc/dec, UI nav, accept/cancel |
| What fixed tick rate will the deterministic simulation core adopt? | systems-designer + #2 owner | When #2 GDD is authored | Provisional: 60 Hz, with 30–120 Hz safe range |
| What replay schema version and device-generation fields will #14 persist? | #14 owner | When #14 GDD is authored | Provisional snapshot contract defined here |
| What exact values will production digest vectors `V1`/`V2` pin for schema version, device generations, and focus? | qa-lead + #14 owner | Before `EV-DIGEST` lock | Unresolved; fixture is authoritative once generated |
| When will `design/gdd/accessibility-ui-scaling.md` publish the minimum size/contrast baseline? | #18 owner | Before binding-panel UX spec | Unresolved; AC cites the future baseline |
