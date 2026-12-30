# BEYOND THE HORIZON: TRANSATLANTIC FERRY SIMULATOR
## Game + Film Production Plan (Godot 4)

**Source material:** the book *Beyond the Horizon: The North Atlantic Seneca Challenge* + the game concept notes
**Targets:** (1) a hardcore ferry-flight / survival / logistics sim in Godot, (2) a feature film assembled from the game's cutscenes
**Structure borrowed from:** the Mafia Life Simulator rebuild plan (inventory -> resources -> scope options -> build order -> risks -> legal)

---

## 0. THE BIG IDEA: ONE PIPELINE, TWO PRODUCTS

The book is the single source of truth. Everything is built once and used twice:

```
BOOK -> Story Bible -> +-> Game Design (systems, legs, minigames)
                       +-> Screenplay (film adaptation)
                              |
        Shared Godot asset library (aircraft, cockpit, airports, terrain, weather, characters)
              |                                   |
     Interactive build (the game)       Godot Movie Maker renders (the film's shots)
```

Rules that keep this affordable:
1. **One aircraft, one cockpit, one set of airports** serve both game and film.
2. **Every cutscene is written as a film scene first**, then dropped into the game at the matching moment.
3. **The game is the "making-of" engine:** playable legs provide the film's flying footage; scripted scenes provide the dialogue footage.

---

## 1. PROJECT SUMMARY

| Item | Decision |
|---|---|
| Title | Beyond the Horizon: Transatlantic Ferry Simulator |
| Genre | Flight sim + survival + logistics, story-driven (campaign) |
| Engine | Godot 4.x stable (4.4 or newer; lock one version at project start) |
| Language | GDScript for gameplay/UI, C# or GDExtension (C++) only for the flight model if performance requires |
| Platforms | Windows first (Steam), Linux second, optional Mac |
| Perspective | First-person cockpit (primary), external/outside views, third-person for ground/raft/ditching sections |
| Structure | 14-leg campaign, ~1 leg = 10-40 min of play |
| Tone | Grounded and tense, "accessible hardcore": real procedures, forgiving assist options |

**Design pillars**
1. **Preparation is gameplay.** Weight & balance, fuel, and packing decisions matter before every leg.
2. **The ocean is empty.** Navigation, position reports and waiting are the tension.
3. **The environment is the antagonist.** Ice, wind, fog, cold water.
4. **Competence over combat.** Failure is a bad decision, not a missed shot.
5. **Story first.** Every leg ends with a beat that works as a film scene.

---

## 2. SYSTEM INVENTORY (WHAT MUST BE BUILT)

### 2.1 Flight model and aircraft
| System | Notes |
|---|---|
| Twin-piston flight dynamics | Two engines with counter-rotating props (no critical-engine P-factor), single-engine Vmc behavior, stall/spin tendencies, ground effect, crosswind handling |
| Turbocharged engine model | Manifold pressure, RPM, mixture, temperature, fuel flow, altitude performance; starter/battery model (needed for the dead-battery and shattered-starter scenes) |
| Weight & balance | MTOW 4,750 lb, useful load 1,331 lb, 122 gal usable fuel, CG envelope; affects performance and handling live |
| Fuel system | Tank selection, cross-feed, fuel burn per power setting, range/endurance/reserve calculation |
| Ice protection | Pneumatic boots, prop heat, windshield heat; ice accumulation affects lift/drag/weight |
| Electrical | Battery, alternators, bus failures |
| Ground handling | Heavy nose, taxi visibility limits, nosewheel steering, brakes |

**Approach:** build a custom force-based model on Godot's physics body (lift/drag/thrust tables from public POH-style data and published performance curves). Decide in Phase 0 whether to wrap an existing open-source flight dynamics engine (e.g. JSBSim via GDExtension) instead. Prototype both for 1-2 weeks, then lock one. Do not tune forever: the target is "believable and fun", not certified.

### 2.2 Cockpit and avionics
- Interactive 3D cockpit (clickable switches, knobs, levers; mouse + optional hotkeys)
- Glass panel PFD/MFD rendered in `SubViewport` textures on 3D screens
- GPS navigator with flight plan, CDI/HSI, direct-to, waypoint entry, ETA/ground speed
- Weather radar display with precipitation returns (feeds the "snaking" mechanic)
- Autopilot with modes and the **heading-bug glitch** event (bug jumps ~90 deg; player must notice and disconnect)
- NDB/DME approach instruments (needed for Narsarsuaq)
- Radios: COM1/COM2, frequency entry, transponder
- **Use generic or fictionalized avionics branding** (see Legal, section 9)

### 2.3 Oceanic navigation and communications
- Flight Information Regions and handoffs (Gander, Søndrestrøm, Reykjavik, etc.)
- Position-report system: compute ETA to the next waypoint, speak/select the report, deadlines and consequences
- Loss of ground radar/VHF coverage zones on the map
- **123.45 relay mechanic:** tune the party-line frequency, find an airliner in range, relay position/ETA
- Procedural radio dialogue (templated phraseology + recorded or synthesized voice)
- Flight plan filing, customs/handling paperwork screens

### 2.4 Weather and environment
| System | Notes |
|---|---|
| Dynamic weather | Wind aloft, temperature/OAT, visibility, cloud layers, precipitation cells, turbulence; deterministic per-leg "weather scripts" (story needs control) plus light randomization |
| Clouds and fog | Stylized volumetric/billboard solution with performance budget (evaluate Godot 4 fog volumes, shader-based layers, or an add-on) |
| **Ice cap deception** | Greenland ice cap shader/material tuned to be visually ambiguous with cloud at the specified altitude; fatal if the player descends into it |
| Terrain | Real elevation data per leg corridor, streamed in chunks (see section 4) |
| Day/night | Sun position by date/time/latitude, long arctic light, night taxi lighting |
| Insects, cold, etc. | Mosquito swarm on the ramp (VFX + UI debuff), cold exposure meter |

### 2.5 Airports and approaches
Hand-built or semi-procedural airport kits with: runways/taxiways with lighting, buildings, ramp props, vehicles. Hero airports are modeled in detail; the rest are template-generated.

| Priority | Location | Why it matters |
|---|---|---|
| Hero | Groton, CT | Survival training set piece |
| Hero | Narsarsuaq (BGBW) | Fjord and mountain NDB approach |
| Hero | Vagar (EKVG) | Cliff turbulence, short runway, fog |
| Hero | Reykjavik | Starter failure, customs, Blue Lagoon |
| Hero | Odense | Emotional finale, key handover |
| Standard | Vero Beach, Daytona, Richmond, Bradley, Montreal, Wabash outpost, Goose Bay, Bergen | Template kits + landmarks |
| Light | Kursk gravel strip (confirm exact name against the book), Horn glacier area | Primitive strip, mood-driven |

### 2.6 Survival and ditching minigames
1. **Brace position drill:** timed input sequence before impact; failure = injury penalties
2. **Submerged egress (Groton):** upside-down, dark, mostly audio/touch-driven: stay belted until motion stops, locate door handle, unbuckle, follow bubbles
3. **Cold-water survival:** hypothermia clock, immersion suit availability changes the clock dramatically
4. **Life raft management:** PFDE protocol (Protection, First Aid, Delegate, Endurance), resource meters
5. **Water pump minigame:** 500 pumps -> 6 oz of drinking water (a deliberately tedious, tense rhythm mechanic)
6. Trash-bag insulation and other improvised-gear interactions

### 2.7 Logistics, ground life and narrative systems
- **W&B spreadsheet UI** (in-game "Jean's spreadsheet"): table + live CG graph; trade fuel vs gear
- Inventory (personal gear, binders, emergency equipment) with weight values
- Fuel purchasing with regional price variance (e.g. scarcity events)
- Money/time/schedule pressure (weather windows, customs hours, maintenance delays)
- Maintenance events: oil change, shattered starter, dead battery troubleshooting
- Dialogue system for character scenes (branching light, consequences mostly cosmetic or small)
- Journal / logbook that mirrors the book's voice

### 2.8 Meta
Save/load (leg checkpoints + mid-leg autosave), settings, accessibility (assist levels), localization hooks, achievements, replay/photo mode (also used for film capture), optional Steam integration.

---

## 3. CAMPAIGN STRUCTURE (14 LEGS)

The concept lists 15 stops for 14 legs; confirm the exact leg/stop mapping against the book before locking the design bible.

| Leg | Route / event | Gameplay focus | Film beat |
|---|---|---|---|
| 1 | Vero Beach -> Daytona Beach | Tutorial flight, W&B intro, dead-battery startup (with Flora) | Opening, character setup |
| 2 | Daytona -> Richmond, VA | Cross-country, ATC, weather | Journey montage |
| 3 | Richmond -> Groton, CT | **Ditching/survival training** | Training sequence (tension + humor) |
| 4 | Detour to Bradley | Customs/export paperwork, understaffed office | Bureaucracy comedy beat |
| 5 | Bradley -> Montreal | Engine break-in oil change | Quiet mechanical scene |
| 6 | Montreal -> Wabash outpost | "Wabash Audible": reroute around headwinds | Planning tension, decision scene |
| 7 | Reroute from Iqaluit (fuel $13.50/gal) -> Goose Bay | Logistics: fuel scarcity, weight trade-offs | Cost-of-the-mission scene |
| 8 | Goose Bay -> Narsarsuaq | **First big ocean crossing**: 680 nm, tailwind, position reports, ice cap deception | Centerpiece sequence |
| 9 | Narsarsuaq ramp + Kursk gravel strip | Mosquito swarm, primitive strip landing | Atmosphere + relief |
| 10 | -> Reykjavik | Starter failure grounding, UPS customs fee error | Setback sequence |
| 11 | Reykjavik layover, Blue Lagoon | Downtime/story | Quiet emotional scene |
| 12 | -> Horn (glaciers) -> Faroe Islands (Vagar) | Glacier navigation, wind shear, cliff turbulence | Second centerpiece |
| 13 | -> Bergen | Re-enter radar coverage, airliner contrails | Release of tension |
| 14 | -> Odense, Copenhagen | Key handover, Hilton, windmills | Ending |

**Leg design template** (use for every leg):
Briefing -> Planning (route, W&B, fuel, weather) -> Ground ops -> Flight -> Problem event -> Arrival -> Story scene -> Logbook entry.

---

## 4. WHAT KIND OF GAME WE CAN BUILD (SCOPE OPTIONS)

| Scope | Content | Team | Time (rough) | Risk |
|---|---|---|---|---|
| **A. Vertical slice** | Leg 1 + Leg 8 (crossing) + ditching drill; greybox + a few polished shots | 1-3 | 3-5 months | Low |
| **B. Episodic campaign (RECOMMENDED)** | All 14 legs; 5 "hero" legs fully built (3, 8, 10, 12, 14), others as shorter/lighter gameplay + more cutscene | 4-8 | 12-18 months | Medium |
| **C. Full simulation** | Every leg full-length, high-detail airports, deep systems | 10+ | 24+ months | High |
| **D. Film-first interactive** | Mostly cutscenes + minimal interactive segments | 3-6 | 8-12 months | Medium |

**Recommendation: B**, produced so that A is the first public milestone (demo/pitch/trailer). The slice is also your film's proof-of-concept and fundraising/marketing asset.

Team size is an assumption. If you're solo or tiny, do A -> then B's hero legs one at a time, and treat everything else as cutscene-driven.

---

## 5. TECH STACK AND PIPELINE

### 5.1 Godot setup
- Godot 4.x stable, Forward+ renderer for the film renders, Mobile/Compatibility fallback only if low-spec support is a goal
- Git + Git LFS from day one; one repo with `game/`, `film/`, `assets_src/`, `docs/`
- Project structure:
  ```
  /game
    /aircraft  /cockpit  /avionics  /flight_model
    /world  /terrain  /weather  /airports
    /systems  (wb, fuel, comms, nav, survival)
    /ui  /audio  /story  /save
  /film
    /scenes   (one per screenplay scene)
    /sequences /renders /edit
  /assets_src  (Blender, textures, audio masters)
  ```
- Autoload singletons: `GameState`, `WeatherService`, `RadioService`, `SaveService`, `StoryFlags`
- Resource-based data: legs, airports, weather scripts, dialogue, items are `.tres` or JSON, not hardcoded

### 5.2 World and terrain
- Source real elevation data (public DEM datasets) and imagery references for the route corridor
- Build a **corridor, not a planet:** a strip of terrain around each leg's path, streamed in chunks, with stylized satellite-like texturing
- Evaluate terrain add-ons (e.g. Terrain3D) vs. custom heightmap meshes; pick by streaming performance
- Ocean: stylized shader, sufficient for altitude and for raft/ditching close-ups
- Check each data source's license/attribution requirements before shipping

### 5.3 Cockpit rendering
- Instruments as `SubViewport` -> `ViewportTexture` on screen meshes
- Interaction via raycasts on collision shapes with an "interactable" component
- Keep the instrument logic separate from the visuals so the same data drives game and film shots

### 5.4 Audio
- Engine sound layers by RPM/MAP/load, prop noise, wind, ice-on-airframe, stall warning
- Radio chatter: templated lines + voice (recorded actors preferred; synthesized for prototyping)
- Score: tension/ambient stems that can be reused in the film
- Godot AudioBus + effects (radio filter, cockpit reverb, underwater muffling)

### 5.5 Tools
Blender (models, rigs, hero shots), Krita/Substance-equivalent (textures), Audacity/Reaper (audio), DaVinci Resolve (edit/grade), Dialogic or a custom dialogue system, Aseprite not needed.

---

## 6. CUTSCENES AS A MOVIE (FILM PIPELINE)

### 6.1 Adaptation steps
1. **Story bible:** characters, timeline, locations extracted from the book
2. **Beat sheet:** map the 14 legs onto a three-act structure; decide what is cut or combined (a feature is ~90-110 min, the book likely holds more than fits)
3. **Screenplay** (rights: you own the book, so adaptation is yours to do; real people portrayed need consideration, see section 9)
4. **Previs in Godot:** block scenes with cheap characters and cameras; edit an animatic to test pacing before spending on art
5. **Final scene builds:** one Godot scene per screenplay scene

### 6.2 Rendering the film
- Use Godot's **Movie Maker mode** (`--write-movie`) to render at a fixed frame rate independent of real-time performance; output to image sequence or video, then finish in an editor
- Render passes at high resolution (4K), fixed seed for weather/particles so shots are reproducible
- For hero shots that need more fidelity than real-time allows, optionally re-render selected shots in Blender and cut them in
- Camera language: handheld-feel cockpit cameras, long lens exterior shots, slow aerial establishers; build a reusable camera rig library

### 6.3 Game/film sync
| Item | Game version | Film version |
|---|---|---|
| Scene file | Triggered by story flag | Rendered standalone |
| Dialogue | Skippable, interruptible | Locked timing |
| Camera | Player-adjacent, constrained | Fully authored |
| Flying footage | Captured from real gameplay runs or scripted flights | Same, cleaned up |
| Audio | Mixed for game | Re-mixed to film standard |

### 6.4 Characters and performance
- Few principal characters: invest in 3-5 high-quality character rigs with facial animation (blend shapes, lip sync tool, or performance capture from a webcam/phone)
- Voice recording first, then animation to the audio
- Background characters: low-detail crowd kit

---

## 7. BUILD ORDER

**Phase 0: Foundations (4-6 weeks)**
Story bible, tech spike (flight model A vs B), Godot project skeleton, art style test (one cockpit + one airport + one cloud/ice test), Movie Maker render test.

**Phase 1: Vertical slice (3-5 months)**
Flight model, cockpit, W&B screen, Leg 1 flight, Leg 8 crossing (with nav/radio/weather), ice cap deception, ditching drill, 3-4 cutscenes, screenplay draft.
**Milestone: trailer + demo + proof-of-film (sizzle reel).**

**Phase 2: Core systems (3-4 months)**
Full comms system, weather scripts, autopilot glitch, fuel/logistics, maintenance events, save/load, dialogue system.

**Phase 3: Hero legs (4-6 months)**
Groton survival, Narsarsuaq, Reykjavik, Vagar, Odense; character animation and key cutscenes.

**Phase 4: Remaining legs and film assembly (3-4 months)**
Fill in lighter legs, finish all cutscenes, edit the film cut, score and mix.

**Phase 5: Polish and release (2-3 months)**
Performance, accessibility, localization, QA, store page, film festival/distribution prep.

(Phases overlap if the team allows; the film's screenplay and voice recording can run in parallel with engineering.)

---

## 8. RESOURCES CHECKLIST

**Software (all free or low-cost except noted):** Godot, Blender, Git/LFS, a DAW, DaVinci Resolve (free tier), image editor, optional paid add-ons.
**Art:** aircraft exterior + interior, ~10 airport kits, terrain corridor assets, ocean/ice/cloud shaders, characters (3-5 principals + extras), props (life raft, survival gear, suits, fuel truck, ramp gear), UI kit, VFX (ice, mosquitoes, rain, engine smoke).
**Audio:** engine and cockpit SFX, ambient environments, radio dialogue, voice cast, music.
**Data:** performance charts for the aircraft (from published sources or the book), route and airport data, weather reference, DEM data.
**People:** gameplay engineer, flight-model/physics engineer (can be the same early on), technical artist (shaders/weather), 3D artist, animator, audio/music, writer/director (you), voice actors, optional editor/colorist.

Rough budget drivers: art and voice are the largest line items; the film adds voice, music and finishing time rather than a whole second production.

---

## 9. LEGAL AND RIGHTS CAVEATS

- **Book:** confirm you hold game and film adaptation rights (as author, or via agreement with a publisher/co-author).
- **Real people:** the story involves real individuals (e.g. Jean, Flora, other named people) and real companies. Get releases, or fictionalize names and details for film/game.
- **Trademarks:** Piper, Garmin, S-TEC, Continental, Macaulay, Air Canada, Air Tahiti, UPS and others are trademarks. Use generic equivalents or obtain permission. A "fictional twin-piston" with similar proportions is the safe route.
- **Training facility:** Survival Systems & Training (Groton) is a real business; get permission to name or depict it.
- **Data/imagery:** check license terms for elevation/imagery datasets and any reference photos.
- **Music and voice:** license or commission everything; synthetic voices should be disclosed as such where required by store/festival rules.
- **Safety framing:** the game teaches real survival concepts; include a "not real flight training" disclaimer.

---

## 10. RISKS AND MITIGATIONS

| Risk | Mitigation |
|---|---|
| Flight model rabbit hole | Time-box the spike; accept "believable"; lock early |
| Terrain/clouds performance in Godot | Corridor streaming; stylized clouds; budget FPS per scene |
| Scope explosion (game + film) | Scope B with hero legs; slice first; cut leg content before cutting quality |
| Cutscene quality vs real-time look | Previs early; Movie Maker for fixed-rate rendering; selective Blender re-renders |
| Character animation cost | Few principals; reuse rigs; phone-based facial capture for prototyping |
| Real-person/brand rights | Settle in Phase 0 |
| Book fidelity vs good game design | Keep the book's events but let gameplay compress or dramatize; the film carries fidelity |

---

## 11. IMMEDIATE NEXT STEPS (THIS WEEK)

1. Extract the book into a **story bible** (characters, legs, locations, key quotes you own).
2. Confirm the 14-leg / 15-stop mapping and unclear names (e.g. the Kursk strip).
3. Decide scope (A then B recommended) and team assumptions.
4. Create the Godot repo with the folder structure above.
5. Run three 1-week spikes: (a) flight model, (b) cockpit + SubViewport glass panel, (c) Movie Maker render of a short cockpit shot.
6. Draft the screenplay outline against the 14 legs.

---

## 12. ONE-LINE SUMMARY

Build a Godot 4 episodic ferry-flight sim (hero legs first, vertical slice as milestone one) from the book's 14-leg journey, and render its scripted scenes with Godot's Movie Maker as the film's footage, so one asset library and one story bible produce both the game and the movie.
