/**
 * CCGS hooks ported to opencode.
 *
 * The shell scripts in `.claude/hooks/` are unchanged. They speak the Claude Code
 * hook protocol (JSON on stdin, exit 2 = block, stderr explains why), so this
 * plugin only has to translate opencode events into that payload and pipe it in.
 *
 * Mapping (mirrors `.claude/settings.json`, event for event):
 *   plugin load                     -> SessionStart   session-start.sh, detect-gaps.sh
 *   tool.execute.before (bash)      -> PreToolUse     validate-commit.sh, validate-push.sh
 *   tool.execute.before (task)      -> SubagentStart  log-agent.sh
 *   tool.execute.after (write|edit) -> PostToolUse    validate-assets.sh, validate-skill-change.sh
 *   tool.execute.after (task)       -> SubagentStop   log-agent-stop.sh
 *   permission.asked                -> Notification   notify.sh
 *   experimental.session.compacting -> PreCompact     pre-compact.sh
 *   session.compacted               -> PostCompact    post-compact.sh
 *   session.idle                    -> Stop           session-stop.sh
 *
 * Not portable: `statusLine` (opencode has no equivalent) and the `PowerShell`
 * matchers (opencode runs one shell, and its dangerous-command block below
 * covers those patterns). See PORTING-NOTES.md.
 */

import { spawn } from "node:child_process"
import { existsSync } from "node:fs"
import { homedir } from "node:os"
import { join } from "node:path"

/** Per-script timeouts, taken from the `timeout` field in `.claude/settings.json`. */
const TIMEOUT = {
  sessionStart: 10_000,
  preCommit: 15_000,
  prePush: 10_000,
  postAssets: 10_000,
  postSkill: 5_000,
  notify: 10_000,
  subagent: 5_000,
  compact: 10_000,
  stop: 10_000,
}

/**
 * The upstream `.claude/settings.json` denies ~40 literal spellings of
 * force-delete and force-push. Those cannot live in `opencode.json`: the keys
 * differ only by case (`rm -rf *` vs `rm -Rf *`), and a config object cannot carry
 * both. They are enforced here instead, case-insensitively, which covers the
 * whole family in one pattern.
 */
const DANGEROUS = [
  [/\brm\s+(-\w*\s+)*-\w*[rf]\w*|\brm\s+--(recursive|force)/i, "recursive force delete (`rm -rf`)"],
  [/\bgit\s+push\b[^|;&]*(--force\b|(^|\s)-f(\s|$)|\s\+)(\s|$)/i, "force push (`git push --force`)"],
  [/\bgit\s+reset\s+--hard\b/i, "hard reset (`git reset --hard`)"],
  [/\bgit\s+(-\w+\s+)*clean\b/i, "`git clean`"],
  [/\bsudo\b/i, "`sudo`"],
  [/\bchmod\s+777\b/i, "`chmod 777`"],
  [/\b(cat|type|get-content|more|head|tail)\b[^|;&]*\.env\b/i, "reading a `.env` file"],
  [/>\s*[^|;&]*\.env\b/i, "writing a `.env` file"],
]

/** The deny list also covers reads of `.env` files; the file tools get the same guard. */
function envPathReason(filePath) {
  return /(?:^|[\\/])\.env(?:\.[\w-]+)?$/i.test(String(filePath ?? "")) ? "a `.env` file" : null
}

function dangerousReason(command) {
  for (const [re, label] of DANGEROUS) {
    if (re.test(command)) return label
  }
  return null
}

function resolveBash() {
  if (process.env.CCGS_BASH) return process.env.CCGS_BASH
  if (process.platform === "win32") {
    const candidates = [
      "C:\\Program Files\\Git\\bin\\bash.exe",
      "C:\\Program Files\\Git\\usr\\bin\\bash.exe",
      "C:\\Program Files (x86)\\Git\\bin\\bash.exe",
    ]
    for (const c of candidates) if (existsSync(c)) return c
  }
  return "bash"
}

function runHook(bash, root, script, payload, timeout) {
  return new Promise((resolve) => {
    const path = join(root, ".claude", "hooks", script)
    if (!existsSync(path)) return resolve({ code: 0, stdout: "", stderr: "" })

    let child
    try {
      child = spawn(bash, [path], {
        cwd: root,
        env: { ...process.env, CLAUDE_PROJECT_DIR: root, CCGS_ROOT: root },
        stdio: ["pipe", "pipe", "pipe"],
      })
    } catch {
      return resolve({ code: 0, stdout: "", stderr: "" })
    }

    let stdout = ""
    let stderr = ""
    let done = false
    const finish = (code) => {
      if (done) return
      done = true
      clearTimeout(timer)
      resolve({ code, stdout, stderr })
    }
    const timer = setTimeout(() => {
      try { child.kill() } catch {}
      finish(0)
    }, timeout)

    child.stdout.on("data", (d) => (stdout += d.toString()))
    child.stderr.on("data", (d) => (stderr += d.toString()))
    child.on("error", () => finish(0))
    child.on("close", (code) => finish(code ?? 0))

    try {
      child.stdin.write(JSON.stringify(payload))
      child.stdin.end()
    } catch {
      finish(0)
    }
  })
}

/** Hooks may report through plain stdout or through Claude Code's JSON envelope. */
function reportText(stdout) {
  const raw = String(stdout ?? "").trim()
  if (!raw) return ""
  if (raw.startsWith("{")) {
    try {
      const j = JSON.parse(raw)
      return j.systemMessage ?? j.additionalContext ?? j.hookSpecificOutput?.additionalContext ?? raw
    } catch {
      return raw
    }
  }
  return raw
}

/* ------------------------------------------------------------------ *
 * Recovering tool arguments in `tool.execute.after`
 *
 * `tool.execute.after` receives only the tool, the callID and the result --
 * `output.args` is not part of it, so `.claude/hooks/validate-assets.sh` and
 * `validate-skill-change.sh` were getting an empty `file_path` and silently
 * validating nothing. Two sources recover it, in order:
 *
 *   1. A callID -> args map filled in `tool.execute.before`, which is the hot
 *      path and costs nothing.
 *   2. opencode's own session store, for the cases the map cannot cover: the
 *      plugin reloaded mid-session, or a call whose `before` hook never ran.
 *      There is no JSONL transcript to tail here -- every tool call is a row in
 *      `part` keyed by callID, with the arguments under `state.input`. The scan
 *      is limited to the newest CALL_WINDOW rows because the row is written the
 *      moment the call starts, so a full-table scan is only ever a slow miss
 *      (463ms over 28k rows vs 0.0ms / 30ms windowed).
 * ------------------------------------------------------------------ */

const CALL_WINDOW = 2000
const PENDING_MAX = 256

let storePromise

function storeCandidates() {
  const home = homedir()
  return [
    process.env.XDG_DATA_HOME ? join(process.env.XDG_DATA_HOME, "opencode", "opencode.db") : null,
    join(home, ".local", "share", "opencode", "opencode.db"),
    process.env.APPDATA ? join(process.env.APPDATA, "opencode", "opencode.db") : null,
    process.env.LOCALAPPDATA ? join(process.env.LOCALAPPDATA, "opencode", "opencode.db") : null,
  ].filter(Boolean)
}

async function openStore() {
  for (const path of storeCandidates()) {
    if (!existsSync(path)) continue
    // opencode runs plugins on bun; node:sqlite keeps it working if it ever does not.
    for (const mod of ["bun:sqlite", "node:sqlite"]) {
      try {
        const m = await import(mod)
        const db =
          mod === "bun:sqlite"
            ? new m.Database(path, { readonly: true })
            : new m.DatabaseSync(path, { readOnly: true })
        return { kind: mod === "bun:sqlite" ? "bun" : "node", db }
      } catch {}
    }
  }
  return null
}

function getStore() {
  if (!storePromise) storePromise = openStore()
  return storePromise
}

async function argsFromStore(callID) {
  if (!callID) return null
  const store = await getStore()
  if (!store) return null
  try {
    const sql = `select data from (select data from part order by rowid desc limit ${CALL_WINDOW}) where json_extract(data,'$.callID') = ? limit 1`
    const row = store.kind === "bun" ? store.db.query(sql).get(callID) : store.db.prepare(sql).get(callID)
    return row?.data ? JSON.parse(row.data)?.state?.input ?? null : null
  } catch {
    return null
  }
}

const WRITE_TOOLS = new Set(["write", "edit", "patch", "apply_patch"])

const sessionId = (input, cached) => input?.sessionID ?? input?.session_id ?? cached?.sessionID ?? "opencode"

/** `log-agent.sh` skips a call whose `agent_type` is empty, so never pass one. */
const agentType = (args) => String(args?.subagent_type ?? args?.agent ?? "unknown")

export const CcgsHooks = async ({ worktree, client }) => {
  const root = worktree
  const bash = resolveBash()
  const log = (level, message) => {
    try {
      client.app.log({ body: { service: "ccgs-hooks", level, message } })
    } catch {}
  }
  const toast = (title, message) => {
    try {
      client.tui.showToast({ body: { title, message, variant: "info" } })
    } catch {}
  }

  let enabled = true
  if (!existsSync(join(root, ".claude", "hooks"))) {
    enabled = false
    log("warn", "no .claude/hooks directory found, CCGS hooks disabled")
  }

  const pending = new Map()

  // SessionStart
  if (enabled) {
    const payload = {
      hook_event_name: "SessionStart",
      session_id: "opencode",
      cwd: root,
      source: "startup",
    }
    for (const script of ["session-start.sh", "detect-gaps.sh"]) {
      const r = await runHook(bash, root, script, payload, TIMEOUT.sessionStart)
      if (reportText(r.stdout)) toast(`CCGS ${script}`, reportText(r.stdout).split("\n").slice(0, 6).join("\n"))
      if (r.code === 2) log("warn", r.stderr.trim() || `${script} reported a problem`)
    }
  }

  return {
    "tool.execute.before": async (input, output) => {
      if (!enabled) return
      const args = output?.args ?? {}
      const callID = input?.callID

      if (callID) {
        if (pending.size >= PENDING_MAX) pending.delete(pending.keys().next().value)
        pending.set(callID, { args, sessionID: sessionId(input) })
      }

      if (input.tool === "task") {
        await runHook(
          bash,
          root,
          "log-agent.sh",
          { hook_event_name: "SubagentStart", session_id: sessionId(input), agent_type: agentType(args), cwd: root },
          TIMEOUT.subagent,
        )
        return
      }

      const envPath = envPathReason(args.filePath ?? args.path)
      if (envPath) throw new Error(`Blocked by CCGS: ${envPath} is off limits in this project.`)

      if (input.tool !== "bash") return

      const command = String(args.command ?? "")

      const reason = dangerousReason(command)
      if (reason) throw new Error(`Blocked by CCGS: ${reason} is not permitted in this project.`)

      // The scripts exit early on non-git commands; skip the spawn entirely.
      if (!/git\b/i.test(command)) return

      const payload = {
        hook_event_name: "PreToolUse",
        tool_name: "Bash",
        tool_input: { command },
        cwd: root,
      }
      for (const [script, timeout] of [
        ["validate-commit.sh", TIMEOUT.preCommit],
        ["validate-push.sh", TIMEOUT.prePush],
      ]) {
        const r = await runHook(bash, root, script, payload, timeout)
        if (r.code === 2) throw new Error(r.stderr.trim() || `Blocked by .claude/hooks/${script}`)
        if (reportText(r.stdout)) toast(`CCGS ${script}`, reportText(r.stdout).split("\n").slice(0, 8).join("\n"))
      }
    },

    "tool.execute.after": async (input, output) => {
      if (!enabled) return
      const cached = pending.get(input?.callID)
      pending.delete(input?.callID)

      if (input.tool === "task") {
        const args = cached?.args ?? output?.args ?? (await argsFromStore(input?.callID))
        await runHook(
          bash,
          root,
          "log-agent-stop.sh",
          { hook_event_name: "SubagentStop", session_id: sessionId(input, cached), agent_type: agentType(args), cwd: root },
          TIMEOUT.subagent,
        )
        return
      }

      if (!WRITE_TOOLS.has(input.tool)) return

      const args = cached?.args ?? output?.args ?? (await argsFromStore(input?.callID))
      const filePath = String(args?.filePath ?? args?.path ?? args?.file_path ?? "")
      if (!filePath) return

      const payload = {
        hook_event_name: "PostToolUse",
        tool_name: input.tool === "write" ? "Write" : "Edit",
        tool_input: { file_path: filePath, content: String(args?.content ?? "").slice(0, 4000) },
        cwd: root,
      }
      for (const [script, timeout] of [
        ["validate-assets.sh", TIMEOUT.postAssets],
        ["validate-skill-change.sh", TIMEOUT.postSkill],
      ]) {
        const r = await runHook(bash, root, script, payload, timeout)
        if (reportText(r.stdout)) toast(`CCGS ${script}`, reportText(r.stdout).split("\n").slice(0, 8).join("\n"))
        if (r.code === 2) log("warn", r.stderr.trim() || `${script} reported a problem`)
      }
    },

    "experimental.session.compacting": async (input, output) => {
      if (!enabled) return
      const r = await runHook(
        bash,
        root,
        "pre-compact.sh",
        { hook_event_name: "PreCompact", cwd: root, session_id: "opencode" },
        TIMEOUT.compact,
      )
      if (r.stdout.trim()) {
        const notes = reportText(r.stdout)
        output.context.push(`## CCGS pre-compaction checkpoint\n${notes}`)
      }
    },

    event: async ({ event }) => {
      if (!enabled) return
      if (event.type === "permission.asked") {
        const r = await runHook(
          bash,
          root,
          "notify.sh",
          {
            hook_event_name: "Notification",
            message: String(event.properties?.title ?? event.properties?.type ?? "OpenCode needs your attention"),
            cwd: root,
            session_id: event.properties?.sessionID ?? "opencode",
          },
          TIMEOUT.notify,
        )
        if (reportText(r.stdout)) toast("CCGS", reportText(r.stdout))
        return
      }
      if (event.type === "session.compacted") {
        await runHook(
          bash,
          root,
          "post-compact.sh",
          { hook_event_name: "PostCompact", cwd: root, session_id: "opencode" },
          TIMEOUT.compact,
        )
        return
      }
      if (event.type === "session.idle") {
        const r = await runHook(
          bash,
          root,
          "session-stop.sh",
          { hook_event_name: "Stop", cwd: root, session_id: "opencode" },
          TIMEOUT.stop,
        )
        if (reportText(r.stdout)) toast("CCGS", reportText(r.stdout).split("\n").slice(0, 6).join("\n"))
      }
    },
  }
}
