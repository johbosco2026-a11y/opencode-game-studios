---
description: 'Milestone progress review — completeness, quality metrics, risk, go/no-go recommendation. At checkpoints or before a deadline. Usage: /milestone-review "[milestone-name|current] [--review full|lean|solo]"'
---
Run the **milestone-review** workflow.

1. Call the `skill` tool with name `milestone-review` and read the full workflow before doing anything else.
2. Follow the loaded skill exactly: its phases, its director gates, and its approval steps are mandatory.
3. Resolve configuration from ``project.yaml`` via ``.claude/scripts/yaml-helper.sh`` as the skill instructs.

Arguments given by the user:

```
$ARGUMENTS
```

If no arguments were given, ask the user what to work on with the ``question`` tool rather than assuming.