---
description: 'Security audit — save tampering, cheat vectors, network exploits, data exposure, input validation. Before public or multiplayer release. Usage: /security-audit "[full | network | save | input | quick]"'
---
Run the **security-audit** workflow.

1. Call the `skill` tool with name `security-audit` and read the full workflow before doing anything else.
2. Follow the loaded skill exactly: its phases, its director gates, and its approval steps are mandatory.
3. Resolve configuration from ``project.yaml`` via ``.claude/scripts/yaml-helper.sh`` as the skill instructs.

Arguments given by the user:

```
$ARGUMENTS
```

If no arguments were given, ask the user what to work on with the ``question`` tool rather than assuming.