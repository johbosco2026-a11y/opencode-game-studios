# Porting notes — Claude Code Game Studios -> opencode

What changed, what did not, and what could not be carried over. Everything not
listed under "changed" is upstream, byte-identical.

## Layout

| | |
|---|---|
| `.claude/skills/` | unchanged — opencode discovers `SKILL.md` here natively |
| `.claude/rules/` | unchanged — wired in through `instructions` in `opencode.json` |
| `.claude/docs/` (incl. `templates/`, `director-gates/`) | unchanged |
| `.claude/hooks/*.sh` | unchanged — driven by the plugin, not by `settings.json` |
| `.claude/scripts/` | unchanged |
| `.claude/agents/` | kept for reference only; opencode does not read this as agents |
| `CLAUDE.md` | kept untouched for reference; `AGENTS.md` is what loads |
| `project.yaml`, `design/`, `docs/`, `src/`, `production/` | unchanged |

## Changed

### `AGENTS.md` (new)
opencode loads `AGENTS.md` in preference to `CLAUDE.md`. Content is the upstream
`CLAUDE.md` with one structural change: Claude Code's `@path` import syntax is not
parsed by opencode, so each import became an explicit "Read `<file>`" instruction.
Adds a table of where each tool lives under opencode.

### `.opencode/agents/*.md` (new, 49 files)
Frontmatter translated field by field:

| Claude Code | opencode |
|---|---|
| `name` | dropped — the filename defines the agent |
| `description` | `description` (unchanged) |
| `tools: Read, Glob, Grep, Write, Edit, Bash` | `permission:` map (`read`/`glob`/`grep`/`edit`/`bash`/`websearch`/`webfetch`) |
| `disallowedTools: Bash` | `bash: deny` (15 agents) |
| `Agent(a, b, c)` | `permission.task` — `"*": deny` plus an allow per named subagent (the 3 engine specialists) |
| `maxTurns: 20` | `steps: 20` |
| `model: inherit \| sonnet \| opus` | dropped — see below |
| `skills: [a, b]` | a body note telling the agent to load those skills first |
| `memory: project` | a body note: durable findings go to `production/` and `design/` |
| `isolation: worktree` | a body note: ask before creating a worktree or branch |
| — | `question: allow` added to every agent: the collaborative protocol depends on it |

**Models are inherited on purpose.** The upstream kit pins `sonnet` and `opus` as
Claude model aliases. opencode resolves models from your own config, so pinning a
provider-specific id here would break for everyone else. All 49 agents inherit
whichever model the calling session uses. If you want per-tier models, set
`model:` in the agent markdown or `agent.<name>.model` in `opencode.json`.

A `## opencode runtime notes` block is prepended to every agent body, restating
the collaboration protocol in terms of opencode tools (`question`, `write`/`edit`,
`task`).

Unknown frontmatter keys are passed through to the provider as model options by
opencode, which is why the Claude-only keys are stripped rather than left in.

### `.opencode/commands/*.md` (new, 74 files)
One file per skill, so the commands in the tool list work as typed slash
commands. Each is a thin wrapper: load the skill with the `skill` tool, follow it
exactly, apply `$ARGUMENTS`. Descriptions are taken from the skill frontmatter.
There is deliberately no workflow logic here — the skill stays the single source.

### `opencode.json` (new)
- `instructions` — the 13 path-scoped rules plus `coordination-rules.md` and
  `coding-standards.md`. opencode has no path-scoped rules, so they load every
  session; their `paths:` frontmatter still documents when each one applies.
- `permission` — the allow/deny sets from `.claude/settings.json`. `git clean` is
  denied outright rather than pattern-matched, which is slightly stricter than
  upstream (upstream enumerates ~30 flag combinations).

### `.opencode/plugins/ccgs-hooks.js` (new)
The shell hooks are unchanged; the plugin translates opencode events into the
Claude Code hook payload they already parse (`{"tool_name":...,"tool_input":{...}}`
on stdin, exit 2 = block).

| opencode event | hook script |
|---|---|
| plugin load | `session-start.sh`, `detect-gaps.sh` |
| `tool.execute.before` (bash, command mentions git) | `validate-commit.sh`, `validate-push.sh` |
| `tool.execute.before` (task) | `log-agent.sh` |
| `tool.execute.after` (write/edit/patch) | `validate-assets.sh`, `validate-skill-change.sh` |
| `tool.execute.after` (task) | `log-agent-stop.sh` |
| `permission.asked` | `notify.sh` |
| `experimental.session.compacting` | `pre-compact.sh` (output injected into the compaction context) |
| `session.compacted` | `post-compact.sh` |
| `session.idle` | `session-stop.sh` |

Per-script timeouts are the `timeout` values from `.claude/settings.json`.

**SubagentStart / SubagentStop** are not opencode events. opencode spawns a
subagent through the `task` tool, so the plugin runs the scripts off that tool's
`before`/`after` instead and maps `subagent_type` onto the `agent_type` field the
scripts parse. `Notification` has the same gap and is mapped to `permission.asked`,
the one event that means "opencode is waiting on you".

**Recovering tool arguments in `after`.** `tool.execute.after` gets the tool, the
callID and the result, but not the arguments — so `validate-assets.sh` and
`validate-skill-change.sh` were reading an empty `file_path` and silently
validating nothing. The plugin recovers it from the callID map it fills in
`tool.execute.before`, falling back to opencode's session store (`part.state.input`,
the equivalent of tailing a JSONL transcript) when the map misses — after a plugin
reload, or for a call whose `before` hook never ran. The lookup is limited to the
newest 2000 `part` rows, which is always enough: the row is written when the call
starts. It opens `bun:sqlite`, or `node:sqlite` if opencode is not on bun, and
stays silent if neither is available.

On Windows the plugin prefers Git Bash over the WSL `bash.exe` that comes first on
`PATH`; override with `CCGS_BASH`. A `git` check in the plugin mirrors the early
exit the scripts already do, so non-git shell calls do not pay for a process spawn.
The upstream deny list is enforced in the plugin as well, since `opencode.json` keys
cannot carry patterns that differ only by case (`rm -rf *` vs `rm -Rf *`).

### `.claude/settings.json`
Left in place, unused. opencode does not read it. The statusline is dropped with
it (`.claude/statusline.sh` is Claude Code's TUI status bar).

## Not carried over

- **The statusline** (`.claude/statusline.sh`) — opencode has no equivalent hook.
- **The `PowerShell` matchers** — opencode runs one shell, and the plugin's
  dangerous-command block covers the patterns those matchers denied.
- **Per-agent model tiers** — see above.
- **Per-agent `memory: project`** — no equivalent feature; the agents write durable
  findings to `production/` and `design/` instead.

## Known rough edges

- `session.idle` fires when the assistant finishes a turn, which is the closest
  opencode equivalent of Claude Code's `Stop`. `session-stop.sh` will therefore
  run once per turn rather than once per session.
- The `task`-tool hook is an emulation, not the real event: a subagent started by
  something other than the `task` tool (a slash command, say) is not logged.
- `notify.sh` writes a Windows balloon tip through PowerShell, so on macOS or Linux
  the notification is the line it prints instead.
- Several skills are large (`setup-engine` is ~74 KB). They load through the
  `skill` tool on demand, so they only cost context when used.
- Some upstream files contain a non-ASCII em dash that some Windows consoles render
  as `?`. The files are valid UTF-8; this is console rendering only.
