# Godot Engine — Version Reference

| Field | Value |
|-------|-------|
| **Engine Version** | Godot 4.7 |
| **Installed at pin time** | `4.7.stable.custom_build.5b4e0cb0f` (built 2026-06-17), at `C:\Godot\bin\godot.windows.editor.x86_64.console.exe` |
| **Release Date** | 4.6 was January 2026; 4.7 custom build 2026-06-17 |
| **Project Pinned** | 2026-09-30 |
| **Last Docs Verified** | 2026-02-12 (snapshots authored against 4.6) |
| **LLM Knowledge Cutoff** | May 2025 |

## Snapshot Staleness — read before trusting an API

The curated API snapshots in this directory (`current-best-practices.md`,
`modules/`, `classes/`) were **authored against Godot 4.6** and have not been
re-verified for 4.7. The project now runs 4.7, so:

- Treat every reference file here as **4.6-era and probably one version stale**.
- Prefer the **installed binary** over these files when the two disagree. Verify
  with `godot --headless --doctool` or the class reference in the editor.
- The authoritative signal that the project is 4.7 is `project.godot`:
  `config/features=PackedStringArray("4.7")`, and `project.yaml` `engine.version`.

## Knowledge Gap Warning

The LLM's training data likely covers Godot up to ~4.3. Versions 4.4, 4.5,
4.6, and 4.7 introduced significant changes that the model does NOT know about.
Always cross-reference this directory before suggesting Godot API calls.

## Installed-Version Gap Warning

The warning above is one-directional — it covers the **model** knowing less than
this pin. The reverse gap is real and `/setup-engine` §3 creates it deliberately
("pin the newer one and upgrade later"): this reference can sit **ahead of the
installed editor**, and an agent citing it correctly then emits APIs that do not
compile locally. **Check `Installed at pin time` above before trusting a
version-qualified claim** — `NOT DETERMINED` means the gap is unknown, not absent.

## Post-Cutoff Version Timeline

| Version | Release | Risk Level | Key Theme |
|---------|---------|------------|-----------|
| 4.4 | ~Mid 2025 | MEDIUM | Jolt physics option, FileAccess return types, shader texture type changes |
| 4.5 | ~Late 2025 | HIGH | Accessibility (AccessKit), variadic args, @abstract, shader baker, SMAA |
| 4.6 | Jan 2026 | HIGH | Jolt default, glow rework, D3D12 default on Windows, IK restored |
| 4.7 | 2026 (custom build) | UNKNOWN | **This project's version.** No curated reference written yet — verify against the installed binary. |

## Verified Sources

- Official docs: https://docs.godotengine.org/en/stable/
- 4.5→4.6 migration: https://docs.godotengine.org/en/stable/tutorials/migrating/upgrading_to_godot_4.6.html
- 4.4→4.5 migration: https://docs.godotengine.org/en/stable/tutorials/migrating/upgrading_to_godot_4.5.html
- Changelog: https://github.com/godotengine/godot/blob/master/CHANGELOG.md
- Release notes: https://godotengine.org/releases/4.6/
