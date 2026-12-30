# Art Bible: Beyond the Horizon — Seneca Slice

> **Status**: Approved
> **Owned By**: art-director
> **Last Updated**: 2026-11-27
> **Art Director Sign-Off (AD-ART-BIBLE)**: APPROVED 2026-11-27

`/art-bible` writes these nine sections in this order and replaces each
section's `[To be designed]` line as that section is approved. A section still
holding its placeholder is incomplete; a later run fills only those.

## 1. Visual Identity Statement

**Visual rule**: Calibrated cockpit — every visual choice is subordinate to reading the machine's state.

**Supporting principles**:

- **State before surface** (serves Pillar 1, Believable Machine): when realism and legibility are ambiguous, choose the higher-contrast cue that makes cause and effect readable over the more faithful texture.
- **Color is telemetry** (serves Pillar 3, Failure Is Information): when saturation could be decorative or diagnostic, choose the desaturated graphite/green-grey baseline where amber means caution, red means fault, cool glow means instruments, and the fault state leaves visible evidence.
- **Familiar place, measured detail** (serves Pillars 2, 4 and 5): when added regional detail is ambiguous, choose the repeatable landmark and material grammar that reads at 1280×720/60fps with p95 ≤20ms, 1% low ≥50fps, ≤3.5GB VRAM, and timestamped screenshot evidence.

## 2. Mood & Atmosphere

Energy scale: 0–5. Lighting changes with the sortie; telemetry colour never changes with exposure.

| State | Exact emotional target | Lighting character | Atmospheric descriptors | Energy | Mood-carrying element |
|---|---|---|---|---|---|
| Preflight / startup | Quiet readiness; precise anticipation; no urgency | 05:20 dawn; 4200 K low sun / 7000 K sky fill; moderate world contrast, high panel contrast | Cool, hushed, methodical, clean, low-haze | 1/5 | Sequential cool-cyan annunciator wake-up sweep across the panel |
| Taxi | Controlled patience; spatial confidence | 05:50 early morning; 4400 K sun / 7000 K shadow; medium contrast with 2500 K sodium apron pools (non-semantic world light) | Grounded, damp, deliberate, close-scale, sodium-warm | 2/5 | Taxiway centreline and blue-white edge lights converging under the nose |
| Normal pattern circuit | Alert flow; competent routine | 10:30; 6000–6500 K daylight; high readable contrast, soft cloud fill | Open, rhythmic, sunlit, layered, wind-clean | 3/5 | Runway threshold aligned with a steady cyan nominal telemetry band |
| Engine-out emergency | Urgent clarity without panic; decision focus | 10:35; 5800 K key / 7200 K shadow; high local contrast, world materials/lights authored ~20% lower chroma for this preset, alerts ungraded — no full-screen desaturation post FX | Sharp, smoke-veined, tense, evidence-stained, claustrophobic | 5/5 | Latched red engine-out annunciator with amber cascade and visible vibration/soot |
| Landing / debrief | Release into accountable calm | 18:10 dusk; 2500 K sodium runway/apron pools / 7000–7500 K sky fill; medium contrast, warm-edged | Settled, warm-edged, precise, reflective, grounded | 1/5 | Debrief trace line ending at the touchdown point |
| Menus / pause | Suspended control; readable calm | Non-diegetic; fixed 5600 K UI; low-contrast world behind scrim, high-contrast panel | Still, archival, dimensional, unhurried, calibrated | 0/5 | Frozen instrument cluster behind a graphite scrim with one cyan selection rail |

## 3. Shape Language

All principles serve the calibrated cockpit: when realism and legibility collide, the higher-contrast state cue wins.

- **Character silhouette philosophy**: no player character in the cockpit; the camera is the seat, with control reach, sightlines and instrument response implying presence — never hands, body or reflections. Generic ground crew and vehicles are low-specificity green-grey/graphite silhouettes; desaturated ochre/sodium safety trim and rotating beacons appear only for real-world clearance or hazard lighting, never semantic amber `#E3A33A`. The body never outranks the machine (Pillars 1 and 2).
- **Airport geometry**: repeatable landmarks carry orientation — threshold bars, centreline, taxiway signs, blue-white edge lights (world navigation lighting, not semantic cyan), windsock, hangar ridges, tower. Forms stay orthogonal, unbranded and readable at 1280×720 so the player knows where they are before reading fine detail (Pillars 2 and 4).
- **Terrain geometry**: broad fields, low ridges, roads and water lines as low-frequency shapes; no high-frequency noise, flicker or decorative clutter. The horizon stays level and legible as a stable reference plane for aircraft state (Pillars 2 and 5).
- **Aircraft geometry**: canopy rails, instrument bezels, wing, nacelle and control-surface silhouettes are simplified and measured; damage, smoke, vibration and heat distortion read as state evidence, not texture spectacle (Pillars 1, 3 and 4).
- **UI shape grammar**: 12 px grid, 2 px strokes, 4 px radii, monospace numerals, fixed alignment to cockpit sightlines. Circle/`✓` = nominal, diamond/`!` = caution, filled square/`✕` = fault. No skeuomorphic chrome (Pillars 1, 3 and 5).
- **Hero vs supporting shapes**: hero shapes are state-critical — annunciators, attitude cue, engine/fault evidence, runway threshold, centreline. Supporting shapes are quieter masses — seats, hangars, terrain patches, vehicle bodies, panel screws. Hierarchy is assigned by machine meaning, not scene size (Pillars 1, 3 and 5).
- **Evidence gate**: every geometry/material/UI reference plate is timestamped `YYYY-MM-DDTHH:MMZ | build | state | area | GPU` and must pass 1280×720/60fps, p95 ≤20 ms, 1% low ≥50 fps, ≤3.5 GB VRAM. Choices that fail are simplified, not hidden with post FX (Pillars 4 and 5).

## 4. Color System

| Role | Approx. hex | Use |
|---|---|---|
| Baseline graphite | `#2C3133` | Cockpit structure, tarmac shadow, UI panels |
| Green-grey | `#6E7A6F` | Terrain, hangars, ground-vehicle bodies; neutral world base |
| Deep shadow | `#111618` | Negative space, outlines, pause scrim, fault backing |
| Instrument white | `#D7E1DE` | Labels, numerals, runway paint, primary neutral |
| Instrument cyan | `#8FD7D2` | Cool instrument glow, nominal telemetry, selection rail only — never world lighting |
| Caution amber | `#E3A33A` | Semantic advisories and active hazards only; world hi-vis/sodium uses desaturated ochre/sodium, not this hex |
| Fault red | `#D94A3A` | Faults, latched annunciators, regulated hazard/boundary lights |

**Semantic usage**: the baseline stays desaturated graphite/green-grey. Cyan is live/nominal instrument light; white is readable fact. Amber means caution only; red means fault or active hazard only. Faults leave visible evidence — latched red UI, amber residual halo, smoke/soot/vibration trace — persisting until acknowledgement/debrief. Semantic amber/red are never decoration; static matte safety trim and sodium apron lighting are non-semantic world materials/lights in desaturated ochre/sodium. Fault-state world desaturation is authored into the preset's materials and light rig, not applied as a full-screen post effect.

**Per-area/time colour temperature rules**:

| Area | Rule |
|---|---|
| Cockpit UI | All times: fixed 5600 K equivalent, high contrast, no world grade |
| Cockpit structure | Day: 5600–6500 K neutral; dusk/night: 4300–5000 K warm pool + 7000 K cool fill |
| Airport / apron | Dawn: 3800–4500 K key / 7000 K fill, with dawn-residual 2200–2700 K non-semantic sodium pools permitted only before 06:00; day: 5600–6500 K; dusk/night: 2200–2700 K non-semantic sodium pools + 6500–7500 K LEDs |
| Terrain | Dawn/dusk: 4000–4800 K key / 7500 K fill; day: ~6000 K; overcast: ~7000 K, lower contrast |
| Runway / approach | Threshold white ~5600 K; edge/taxi blue-white 7000–8000 K as non-semantic world navigation lighting (never instrument cyan `#8FD7D2`); red only for hazard/boundary/fault |

**UI palette and divergence**: UI uses deep shadow/graphite panels, instrument-white type, cyan nominal state, amber caution, red fault. It diverges from the world by being flat, ungraded and ~10–15% higher in luminance/chroma; no fog, exposure or sun tint affects alerts. World amber sources never imply caution unless tied to an active operational state, and world blue-white navigation lighting never implies nominal telemetry.

**Colourblind safety**: hue is never the sole carrier. Nominal = cyan + circle/`✓` + steady low glow + soft confirm chirp; caution = amber + diamond/`!` + dashed outline + two-tone beep; fault = red + filled square/`✕` + pulsing bar + horn/voice + persistent world evidence. Maintain ≥4.5:1 text contrast and ≥3:1 graphic contrast; use luminance, shape, motion and sound as backups.

## 5. Character Design Direction

- **Player archetype**: no avatar. The camera *is* the seat; presence is implied through cockpit framing, control reach, sightlines and instrument response. Never add hands, body, reflection or cosmetic pilot identity. The generic twin-engine stand-in remains an aircraft-state object, not a character.
- **Ground crew**: generic, non-narrative figures identified by silhouette first — green-grey coveralls, graphite boots/caps, instrument-white bands, simple tools. No semantic cyan, amber `#E3A33A` or red; desaturated ochre/sodium only as small, matte, static safety trim. Roles are distinguished by pose and equipment, not personality: marshaller, tug driver, fuel/baggage handler, inspector.
- **Vehicles**: graphite chassis, green-grey panels, instrument-white numerals and striping. Readable box/wedge silhouettes, restrained motion, no hero detailing and no expressive “characters.”
- **Expression and pose**: faces stay below the detail threshold; neutral heads, no facial acting. Poses are functional and graphic — arms at clean 45/90-degree angles, marshalling wands visible, chocking/fuelling stances clear at a glance. No theatrical gestures.
- **LOD philosophy**: semantic, screen-space LOD. Cockpit instruments and flight-critical cues never degrade; crew and vehicles step from simple articulated shape to silhouette; terrain and props fade by pixel size before shimmer. LOD protects legibility and frame time, not hiding detail noise.

## 6. Environment Design Language

- **Architecture**: one fictional, modest regional airport built from plain volumes — low terminal, hangar, apron services, compact tower. Green-grey walls, graphite trim and flat roofs echo the wider 20–40 km region’s restrained geometry; no ornate landmark competes with approach, runway or taxiway reading.
- **Texture philosophy**: stylised PBR. PBR gives believable light response on metal, concrete and glass, while broad, baked, low-frequency albedo and minimal normal detail avoid noisy specular at 1280×720 and protect the VRAM/frame budget. No photographic grime.
- **Prop density — cockpit**: high functional density, near-zero decoration; every visible control supports state reading. **Apron**: medium density, clustered at service points with clear lanes. **Runway**: low density; markings, signs and lights are precise and uncluttered. **Terrain**: very low density; broad patches, sparse generic structures/trees, no micro-scatter that flickers.
- **Environmental storytelling**: operational state is told through placement — chocks, cones, hoses, tug alignment, baggage carts, windsock, open hangar door, service wear. No lore text, dramatic damage or character drama. Stories read in seconds and stay subordinate to aircraft state.
- **Legibility contract**: environments stay visually quieter than people and vehicles. Keep lower texture density and value contrast directly behind crew, give vehicles dark bases with white identifiers, and preserve white crew bands as the primary character signal. Characters and environment must never merge into the same mid-tone mass.

## 7. UI/HUD Visual Direction

**Conflict decision**: the UX P0/P1 revisions were adopted over the initial art-director draft. Stabilised readouts, distinct shape/symbol/text coding, a master fault latch with anchored callout, a non-diegetic menu baseline, and scaling/accessibility modes are now authoritative.

**Authoritative language per state**: flight = stabilised diegetic instruments; diagnosis = diegetic instruments plus anchored callouts; menus/pause/debrief = fully non-diegetic. The interface is the calibrated reading surface of the aircraft, not an overlay on it. Reference resolution is 1280×720 at 60 fps.

**Grid and stroke contract**: author on a 12 px grid with 2 px general strokes, 4 px radii on containers ≥24 px, and critical marks at ≥3 px stroke with ≥8 px tick spacing. Fixed alignment to cockpit sightlines and panel axes; no reflow below the 12 px minimum.

### 7.1 Diegetic vs Screen-Space HUD

- **Flight — diegetic, stabilised**: airspeed, altitude, attitude, heading, vertical speed, RPM, oil pressure/temperature, fuel flow and annunciators live on the physical panel. Numerals and critical marks are counter-rotated or screen-locked to screen-up with ≤2 px jitter; camera shake is suppressed on gauges. One central scan anchor is kept clear. Panels use graphite `#2C3133` and deep shadow `#111618`; inactive markings use green-grey `#6E7A6F`; active values use instrument white `#D7E1DE`. No grime, gloss or glow that competes with numerals.
- **Diagnosis — anchored callouts**: screen-space UI appears only for information with no physical dial — the engine-out diagnosis window, short action callouts, control reminders and compact nav guidance. It sits in fixed side rails and lower sightline margins, never over primary instruments. A master caution/fault indicator latches with shape and audio until acknowledged; faults are listed newest-first with timestamps. Callouts are anchored to the offending instrument with a tag/leader line, not a separate checklist lookup. Plain-language label + code + 1–2 guided steps replaces codes-only instrumentation; irrelevant gauges dim to focus attention.
- **Menus/pause/debrief — non-diegetic**: centred in a 5% safe area on an opaque graphite/deep-shadow backdrop, independent of cockpit geometry. Body text ≥16 px, headings ≥24 px, hit targets ≥24 px (44 px for gamepad), visible focus ring, ≥4.5:1 text contrast. Use a sans UI face rather than instrument mono.

### 7.2 Typography and Read Hierarchy

Use two voices:

- **Panel Mono**: numerals, values, codes, distances and times. Monospace, tabular figures, slash-zero, flagged `1`, unambiguous forms; pad values to fixed digit counts and align decimals. Prose labels are not mono.
- **Panel Sans**: labels, annunciator text, callouts and checklist verbs. Condensed technical sans with plain industrial personality — stencil/gauge printing, never decorative, futuristic or handwritten.

At 1280×720: primary flight/engine numerals 22–24 px (absolute floor 18 px); secondary readouts 16–18 px; labels and micro-annotations 12–13 px uppercase with wide tracking; fault callouts 18–20 px medium weight paired with icon and text label. Units are always present where ambiguity is possible. No italics, long prose, animated text reflow or wandering centred critical values. Green-grey is restricted to inactive structure and secondary metadata.

### 7.3 Iconography and State Grammar

Icons are mechanical, geometric and built from the panel grammar: 12 px grid, 2 px general strokes, 4 px radii on containers ≥24 px, flat fills, no gradients or bevels, sizes limited to 12 / 16 / 24 px.

- **Nominal**: circle containing `✓` + `NOM`, cyan `#8FD7D2`, steady outline.
- **Caution**: diamond containing `!` + `CAUT`, amber `#E3A33A`, dashed/hatched emphasis indicating trend or approaching limit.
- **Fault**: filled square containing `✕` + `FAULT`, red `#D94A3A`, solid emphasis with a measured severity bar; red is only for confirmed failure or required immediate action.

Colour is never the sole carrier; shape, symbol, text label, position and sound are co-located on the same element. Fixed reading order is icon left, value centre, label right. Critical text targets roughly 7:1 against its backing; adjacent status colours are separated by luminance as well as hue.

### 7.4 UI Animation Feel

Motion is relay-and-instrument motion: immediate state latch, then a small exact settle. Critical state changes appear on the same frame the machine enters that state; supporting transitions take 100–200 ms with linear or soft ease-out and never exceed 300 ms. No spring, bounce, squash, parallax, screen shake or celebratory flourish.

Needles, bars and segmented indicators update smoothly at 60 fps but quantise to the grid where possible; numeric values hold between stable cadence updates. Caution blink is ≤1.2 Hz; fault pulse is ≤1.6 Hz, limited to the icon/bar and immediate annunciator region — never full screen or full panel, never above 3 Hz. A persistent static fault badge remains after recognition so state survives reduced-motion mode.

Engine-out sequence: 0–1 s fault latch with icon, `FAULT` and affected system; 1–4 s relevant instrument gains a fixed 2 px outline or leader line; 4–15 s checklist advances in short verb-object steps, one highlighted row at a time; after recognition the pulse may reduce to a steady bar. At any frozen frame the player can identify state, affected system and next action without waiting for animation.

### 7.5 Accessibility and Colourblind Backups

- Redundant coding is on-element: shape, symbol, text, position and sound accompany every colour. Caution is left-weighted/labelled; fault is centre/master-latched/labelled; nominal is steady and labelled.
- Distinct learnable earcons per severity, captioned/subtitled alerts, and no audio-only information.
- Reduced-motion preset: pulsing bars become steady bars; blinking cautions become static diamond + `!` + `CAUT`.
- High-contrast preset: increase backing opacity and white text prominence while preserving grid, strokes, state shapes and labels.
- Resolution-independent scaling at 100 / 125 / 150% with anchored reflow; adjustable stroke width; optional fully non-diegetic HUD fallback; DPI-independent layout.
- Diagnosis timer uses segmented ticks plus numeric seconds and a state label, never hue alone. Validate at native 720p; symbols, ticks and status badges must remain discriminable without editor zoom.

## 8. Asset Standards

**Conflict decision**: the performance-analyst budgets are authoritative. The art-director's higher 4096² / 1.8M-triangle / 1200-draw-call proposal is rejected for the target hardware; its file-format, naming and trade-off framing is retained only where compatible. The calibrated cockpit is the reference for scale, contrast and readability, and cockpit-visible assets receive priority over distant scenery.

### 8.1 File Formats

| Use | Approved format | Rule |
|---|---|---|
| DCC source | `.blend` preferred; equivalent source kept internally | Editable master, not shipped to Godot. |
| Mesh delivery | `.glb` primary; `.gltf + .bin` for streamed assets | No final `.fbx`, `.obj` or `.dae`. |
| Texture masters | `.png`, 8-bit preferred; 16-bit only where banding is visible | Kept outside the runtime path. |
| Runtime textures | `.ktx2` / Godot VRAM-compressed import | BC7 for colour/emission, BC5 for normals, BC1/BC4 for masks where acceptable. |
| Materials | `.tres` StandardMaterial3D / ORMMaterial3D | Authored in Godot, not imported from DCC node materials. |
| Shaders | `.gdshader` | Approved stylised PBR variants only; per-asset bespoke shaders require review. |
| UI / instrument graphics | `.svg` source, baked `.png`/`.ktx2` atlas | Text baked at final resolution or uses an approved font. |
| Fonts | `.ttf` / `.otf` | No system-font dependencies. |
| Collisions | Godot collision shapes or `COL_` proxy meshes inside `.glb` | Collision geometry is never rendered. |

### 8.2 Naming Convention

Use `SEN_<Scope>_<Asset>_<Part>_<Variant>_<Map>_<LOD>_vNN.ext`.

- **Scope**: `COCKPIT`, `AC`, `APT`, `TER`, `GSE`, `PROP`, `VEG`, `UI`
- **Map**: `ALB`, `NRM`, `ORM`, `EMI`, `MSK`, `LIV`
- **LOD**: `LOD0`, `LOD1`, `LOD2`, `LOD3`, `BILLBOARD`
- Tokens use `TitleCase`, separated by `_`; no spaces, no `final`, no `new`.
- Versions start at `v01` and increment only on delivery-worthy changes.
- Material slots use `MAT_<Scope>_<Asset>_<Surface>`, e.g. `MAT_COCKPIT_PanelGraphite`.
- Collision proxies use `COL_<Asset>_<Part>`; LOD nodes use `LOD0_<Asset>`, `LOD1_<Asset>`, etc.
- Examples: `SEN_COCKPIT_MainPanel_LeftGlareshield_ALB_LOD0_v03.ktx2`, `SEN_AC_TwinA_LeftNacelle_FanCowl_NRM_LOD1_v01.ktx2`, `SEN_APT_TerminalA_Shell_ORM_LOD2_v02.ktx2`.

### 8.3 Texture Standards and Resolution Tiers

Style is **stylised PBR**: broad low-frequency albedo, readable colour blocking, minimal normal detail. Normals support seams, panel breaks and silhouette bevels only — no dense noise or micro-detail that disappears at 1280×720.

| Tier | Max resolution | Max sets | Typical maps | Use |
|---|---:|---:|---|---|
| T0 Hero | 1024² (one 2048² panel atlas only with sign-off) | 12 | albedo + BC5 normal + packed ORM | Instrument faces, glareshield, livery hero. |
| T1 Primary | 1024² | 80 | albedo + normal + ORM | Terminal/hangar, runway-taxiway decal atlas, terrain splat tile. |
| T2 Secondary | 512² | 200 | albedo + ORM (+ normal only if silhouette reads) | Vehicles, crew, cockpit trim, signage. |
| T3 Detail | 256² | 400 | tiled albedo/normal | Small props, terrain detail layers. |
| T4 Utility | ≤128², R8/RG8 | 80 | masks, ramps, noise, cookies | Utility only. |

Rules: power-of-two square textures only; full mip chain required. One material set is `ALB + NRM + ORM`; emission/livery data is packed where possible; a fourth map requires approval. `ALB`/`EMI` are sRGB; `NRM`, `ORM`, `MSK`, `LIV` and roughness/metalness are linear. Default anisotropy 2×; 4× only for runway/taxiway at grazing angles. No unique texture per instance, no 4096² maps, no 40 km unique terrain texture, and ≤4 texture fetches per fragment (albedo, normal, ORM, one detail); terrain uses ≤4 splat layers + 2 detail tiles per pixel. Import settings, not source PNG size, count against VRAM.

Palette lock: graphite `#2C3133`, green-grey `#6E7A6F`, deep shadow `#111618`, instrument white `#D7E1DE`, cyan `#8FD7D2` nominal, amber `#E3A33A` caution, red `#D94A3A` fault. Semantic colours are never decorative.

### 8.4 LOD Levels

| Asset | LOD0 | LOD1 | LOD2 | Impostor / cull |
|---|---:|---:|---:|---|
| Own aircraft shell | 0–100 m | 100–300 m | 300–800 m | Cull if occluded by fuselage. |
| Airport primary | 0–150 m | 150–500 m | 500–1500 m | Shell to 4 km. |
| Airport secondary props | 0–60 m | 60–200 m | 200–400 m | Cull beyond 400 m. |
| Vehicles | 0–60 m | 60–180 m | 180–400 m | Billboard 400–800 m, cull beyond 800 m. |
| Crew | 0–25 m | 25–80 m | 80–200 m | Billboard 200–350 m, cull beyond 350 m. |
| Terrain rings | 0–300 m @ 2–4 m grid | 0.3–1.5 km @ 8–16 m | 1.5–6 km @ 32–64 m | 6–20 km @ 128 m; 20–40 km horizon strip. |

Use automatic mesh LOD on import (glTF/.blend; not OBJ) plus Visibility ranges for HLOD/impostors. Fade Mode Disabled with 10–20% hysteresis margins; distance fade on decals and lights. Instrument faces, glareshield text, annunciators and cockpit controls never auto-LOD in first person. Any asset that visibly pops in the cockpit sightline is rejected regardless of budget savings.

### 8.5 Export and Import Settings

- Scale: 1 unit = 1 metre; apply transforms before export.
- Orientation: `+Y` up, `-Z` forward in Godot; asset origin at the logical pivot.
- Export triangulated meshes with tangents for normal-mapped assets; keep meshes below 65k vertices where possible and split only along logical material/LOD boundaries.
- Apply modifiers, freeze rig data, remove hidden objects, loose vertices and construction geometry. Export material slots by name; do not embed DCC shaders or textures in `.glb`.
- Final materials are assigned in Godot from approved `.tres` files. Collision proxies use simplified `COL_` geometry and are never rendered.
- Import cameras/lights/animations disabled unless explicitly flagged. No Draco/mesh compression until the import path and runtime CPU cost are validated on target hardware.
- Terrain and airport modules export in local tile space; no asset carries large world-origin offsets.
- `compress/mode` = VRAM Compressed for all 3D; Basis Universal only if Vulkan transcode fails validation. `compress/high_quality` = true for T0/T1 colour, false elsewhere; `compress/normal_map` = Enable (RGTC/BC5); `compress/channel_pack` = Optimized for ORM/masks.
- `mipmaps/generate` = On for all 3D; `mipmaps/limit` is unimplemented and must not be relied on. `process/size_limit` = 1024 default, T2/T3 = 512, T0 exception 2048. `fix_alpha_border` = On; alpha-scissor over blended cuts where possible.
- Engine defaults: `rendering/textures/default_filters/anisotropic_filtering_level` = 2, `texture_mipmap_bias` = 0, `msaa_3d` = 0, `use_taa` = false; FXAA optional.

### 8.6 Engine Hard Limits and Budgets

Global runtime limits:

| Item | Target | Hard gate |
|---|---:|---:|
| Authored triangles on screen | ≤300k cruise / ≤420k ground | 550k |
| Loaded scene triangles | ≤500k | 750k |
| Visible draw calls | 350–500 | 650 (800 absolute) |
| Material switches | ≤250 per frame | 350 |
| Resident texture VRAM | ≤1.6 GB | 1.8 GB |
| Total runtime VRAM | ≤2.9 GB working | 3.3 GB engine-reported / 3.5 GB absolute |
| Unique materials | ≤180 | 250 |
| Shader variants | ≤16 | 20 |
| Texture maps per material | 3 standard | 4 by approval |

VRAM allocation: cockpit/hero textures 220 MB soft / 250 MB gate; aircraft exterior/livery 150/180; airport surfaces/structures 340/380; terrain tiled detail/splat/masks 560/620; vehicles/crew/props/signage 200/230; sky/IBL/LUTs 130/140; texture subtotal 1600/1800; geometry all LODs 420/480; terrain tile residency/instance buffers 340/400; render targets/cluster buffers/shadows 400/460; audio/animation/misc 140/160. With VRAM compression, texture memory should land around 450–750 MB; `RENDER_TEXTURE_MEM_USED > 900 MB` triggers an import-mode audit for Lossless/Uncompressed leakage.

Poly and material budgets per asset category (authored triangles):

| Category | LOD0 | LOD1 | LOD2 | LOD3 / Billboard | Material slots |
|---|---:|---:|---:|---:|---:|
| Cockpit interior / instruments | 60–90k total; hero panel 25–35k | No automatic LOD | — | — | ≤4 per mesh, ≤8 panel, ≤48 cockpit |
| Own aircraft exterior | 40–60k | 12–18k | 4–6k | occluded cull | ≤8 per prefab |
| Airport near | 140–200k total; terminal/hangar ≤20k each, tower ≤12k | HLOD 40–60k | shell 15–25k | shell to 4 km | ≤3 per prefab |
| Terrain / runway / road | ≤160k visible/frame | — | — | horizon strip ≤1k | ≤2 per tile |
| Ground vehicles | 2–4k | 0.8–1.5k | 250–500 | billboard 400–800 m | ≤3 per prefab |
| Crew | 3–5k | 1–1.5k | 400–600 | billboard 200–350 m | ≤2 per prefab |
| Props / signage | 100–600 | 150–300 | — | billboard | ≤2 per prefab |

Draw-call split target: cockpit 50–80, aircraft 20–35, airport near 120–180, terrain tiles 50–90, vehicles/crew 40–80, instanced props ≤20, decals/lights 20–40, HUD 20–40, sky 10–20. Use vertex colour or MultiMesh `INSTANCE_CUSTOM` instead of per-instance material copies; merge static meshes by material.

Lighting: one directional with shadow, 1024², max 2 PSSM splits, no PCSS; ≤12 clustered elements in view (`rendering/limits/cluster_builder/max_clustered_elements` = 64); positional shadow atlas ≤1024 (0 if acceptable); ≤2 shadow-casting local lights. Bake with LightmapGI + shadowmask + reflection probes. No SDFGI, VoxelGI, SSR, volumetrics, SDF shadows or raytraced effects. Gate on `RENDER_TOTAL_PRIMITIVES_IN_FRAME` because Godot's Forward+ prepass and shadows submit 2–3× authored vertices; ensure no pipeline compilation during a measured window.

### 8.7 Measurement Protocol

1. Fixed loops: A = cockpit idle on ground (90 s), B = airport taxi + arrival traffic (90 s), C = cruise over the 20–40 km region (90 s); 3 repeats each. 1280×720 windowed, High Performance power plan, no overlays/background apps, plugged in. Acceptance uses VSync on; diagnostics use VSync off.
2. Authoritative frame capture: `PresentMon.exe --process_name <exe> --date_time --output_file <path> --no_console_stats --stop_existing_session --terminate_on_proc_exit`. Report average FPS as frames ÷ elapsed, frame-time p50/p95/p99, and 1% low as slowest-1%-mean (state the method explicitly), plus dropped frames, GPUBusy p95 and CPUBusy p95. Gate: p95 ≤20 ms and 1% low ≥50 fps on every repeat.
3. In-engine debug-autoload CSV at 1 Hz/per-frame: `iso_utc, unix_ms, frame_idx, scene_id, camera_id, frame_ms, draw_calls, primitives, objects, video_mem_mb, texture_mem_mb, buffer_mem_mb, pipeline_compiles`, sourced from `TIME_PROCESS`, `RENDER_TOTAL_DRAW_CALLS_IN_FRAME`, `RENDER_TOTAL_PRIMITIVES_IN_FRAME`, `RENDER_TOTAL_OBJECTS_IN_FRAME`, `RENDER_VIDEO_MEM_USED`, `RENDER_TEXTURE_MEM_USED`, `RENDER_BUFFER_MEM_USED`, `PIPELINE_COMPILATIONS_DRAW` and `MEMORY_STATIC`. Monitors can lag ~1 s and some are debug-only; never use them as present-time authority.
4. Cross-check VRAM with GPU-Z / PerfMon / `nvidia-smi` at 1 Hz; acceptance uses max(engine, driver) ≤3500 MB.
5. Validity gates: prewarm every material; `PIPELINE_COMPILATIONS_DRAW` delta = 0 during the measured window (otherwise void); GPU clock drop >5% start→end voids the run; keep raw CSVs unedited and derived summaries separate.
6. Artifact: `evidence/YYYYMMDDTHHMMSSZ_<scene>_<build>/` containing PresentMon CSV, engine CSV, 1280×720 screenshot, manifest (UTC, build hash, Godot version, renderer/driver, quality preset, asset revision) and one pass/fail summary row per run. Report the median of 3 runs.

### 8.8 Approved Trade-offs

| Art preference | Technical limit | Approved compromise |
|---|---|---|
| Unique high-resolution gauges and switches | Draw-call and readability limits | Keep cockpit at hero fidelity; atlas screens, share materials and simplify hidden geometry. |
| Photographic dirt, scratches and micro-normal detail | VRAM and 1280×720 visibility | Broad painterly albedo and sparse decals; normals only for readable seams/bevels. |
| High-resolution textures everywhere | ≤1.6 GB texture target | 1024² hero tier, one signed-off 2048 panel atlas; 512/256 elsewhere. |
| Unique materials per surface | Material-switch and VRAM limits | Material atlases, vertex colour and packed ORM masks. |
| Dense detail across the full region | Triangle, draw-call and streaming limits | Fully dress the airport core; modular kits, merged static meshes and shell geometry beyond 500 m. |
| Individually modelled vegetation and props | Overdraw and cull cost | Hero instances near the viewpoint; card clusters and billboards at distance. |
| Transparent glass and layered reflections | Forward+ fill-rate cost | Restrained tint/roughness, limited transparent layers and baked visual cues. |
| Perfectly smooth LOD transitions | CPU/GPU cost of crossfades | Hysteresis and dithered transitions only on large silhouettes; never switch cockpit-visible instruments. |
| Maximum regional uniqueness | Memory ceiling | Reuse airport modules and terrain sets; vary through colour masks, decals and layout instead of unique assets. |

Any exception requires a signed evidence packet showing p95 ≤20 ms, 1% low ≥50 fps and ≤3.5 GB VRAM on the target machine.

## 9. Reference Direction

**Governing rule — calibrated cockpit**: every visual choice is subordinate to reading the machine's state — power, configuration, attitude, speed, traffic-pattern position, checklist progress and mission completion. Detail is justified only when it improves operational clarity. Atmosphere, texture, scenery and effects support that read; they never compete with it.

Use these references as permission to borrow principles, not surfaces. The goal is a working, compact GA flight experience with credible procedures and restrained presentation — not a replica of any reference product.

| Reference | Take | Avoid / anti-copy guardrail |
|---|---|---|
| **Microsoft Flight Simulator — GA / bush trips** | The pleasure of competent GA flying: a cockpit that feels occupied and physically present, legible workload, and visual pacing that matches layered audio cues from calm cruise to higher task density. | Do not chase global terrain, live-weather spectacle, traffic density or photoreal travel-postcard framing. Do not let real-world scenery replace the fictional compact region. Borrow the feeling of capable flying, not the world scale or visual signature. |
| **X-Plane GA** | Systems seriousness and instrument credibility: believable switch groupings, authoritative annunciators, readable gauge hierarchy and panel logic that teaches the aircraft's state quickly. | Avoid study-level depth, clickable-everything cockpit complexity, exhaustive labelling and panel layouts copied one-for-one. Credibility stops where it begins to obstruct accessibility. |
| **Bush-trip / checkride-style scenarios** | Short, repeatable missions with concrete completion criteria. Visual direction should make objectives legible: clear approach cues, recognisable pattern roles, restrained mission markers and readable success states. | Avoid point-to-point touring scope, campaign sprawl and film-pipeline spectacle. The work is procedural and repeatable, not an epic journey presented as cinematic set pieces. |
| **Non-game references — POH/checklist discipline, traffic-pattern training, instrument-scan teaching** | Operational clarity and error-proofing: consistent visual hierarchy, checklist-like sequencing, stable colour meaning, uncluttered instructional shapes and scan paths that guide the eye rather than decorate it. | Avoid dry manual tone, decorative technical clutter and “documentation pasted onto a game world.” The discipline should feel embodied in the cockpit and mission flow, not presented as textbook furniture. |
| **Source rebuild plan** | “Accessible hardcore” tone and ferry-flight context: a modest delivery-flight frame, competent execution and an aircraft that feels cared for but actively used. | Avoid a 14-leg campaign structure, cinematic flight-series polish, licensed imitation, copied liveries, copied UI dressing or any signal that this is a branded derivative rather than its own compact flight slice. |

**Reference synthesis**: the final look should be functional, compact and calmly authoritative. The cockpit is the visual centre because it is the instrument of decision-making; the fictional region remains authored and subordinate to flight tasks; weather, light and surface detail are tuned for readability rather than spectacle. If a visual choice cannot answer “what does this tell the pilot about the machine or the mission?”, it does not belong.

**Commissioning inputs (gated dependency before asset production)**: these are not attached in this document; each must be produced, timestamped and approved before outsourcing. `ART-REF-PLATES` (owner: art-director) — timestamped plates in `YYYY-MM-DDTHH:MMZ | build | state | area | GPU` form. `ART-COCKPIT-LAYOUT` (owner: ux-designer, with art-director) — cockpit panel layout sheet with instrument/readout placement. `ART-APT-KIT-DIMS` (owner: environment artist, with technical artist) — airport kit/site-dimension sheet for terminal, hangar, apron and runway modules. `ART-CREW-VEHICLE-SIL` (owner: character artist) — crew and vehicle silhouette sheets. The art bible is design-complete but not outsourcing-ready until these IDs are closed.
