---
description: 'Scope creep check — current scope versus the original plan. Flags additions, quantifies bloat, recommends cuts. ''Any scope creep?'' Usage: /scope-check "[feature-name or sprint-N]"'
---
Run the **scope-check** workflow.

1. Call the `skill` tool with name `scope-check` and read the full workflow before doing anything else.
2. Follow the loaded skill exactly: its phases, its director gates, and its approval steps are mandatory.
3. Resolve configuration from ``project.yaml`` via ``.claude/scripts/yaml-helper.sh`` as the skill instructs.

Arguments given by the user:

```
$ARGUMENTS
```

If no arguments were given, ask the user what to work on with the ``question`` tool rather than assuming.