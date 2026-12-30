---
description: 'What should I do next? Use when stuck or you don''t know what to do. Usage: /help "[optional: what you just finished, e.g. ''finished design-review'' or ''stuck on ADRs'']"'
---
Run the **help** workflow.

1. Call the `skill` tool with name `help` and read the full workflow before doing anything else.
2. Follow the loaded skill exactly: its phases, its director gates, and its approval steps are mandatory.
3. Resolve configuration from ``project.yaml`` via ``.claude/scripts/yaml-helper.sh`` as the skill instructs.

Arguments given by the user:

```
$ARGUMENTS
```

If no arguments were given, ask the user what to work on with the ``question`` tool rather than assuming.