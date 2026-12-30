---
description: 'Pre-production validation — end-to-end build to confirm the full loop is achievable before committing to Production. After GDDs, architecture, UX specs. Usage: /vertical-slice "[--review full|lean|solo]"'
---
Run the **vertical-slice** workflow.

1. Call the `skill` tool with name `vertical-slice` and read the full workflow before doing anything else.
2. Follow the loaded skill exactly: its phases, its director gates, and its approval steps are mandatory.
3. Resolve configuration from ``project.yaml`` via ``.claude/scripts/yaml-helper.sh`` as the skill instructs.

Arguments given by the user:

```
$ARGUMENTS
```

If no arguments were given, ask the user what to work on with the ``question`` tool rather than assuming.