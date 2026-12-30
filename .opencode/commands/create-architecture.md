---
description: 'Author the architecture blueprint before code is written. Validates decisions against the pinned engine, flags knowledge gaps. Usage: /create-architecture "[focus-area: full | layers | data-flow | api-boundaries | adr-audit] [--review full|lean|solo]"'
---
Run the **create-architecture** workflow.

1. Call the `skill` tool with name `create-architecture` and read the full workflow before doing anything else.
2. Follow the loaded skill exactly: its phases, its director gates, and its approval steps are mandatory.
3. Resolve configuration from ``project.yaml`` via ``.claude/scripts/yaml-helper.sh`` as the skill instructs.

Arguments given by the user:

```
$ARGUMENTS
```

If no arguments were given, ask the user what to work on with the ``question`` tool rather than assuming.