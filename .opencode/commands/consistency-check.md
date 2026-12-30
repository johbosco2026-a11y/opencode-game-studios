---
description: 'Scan GDDs against the entity registry for cross-document conflicts. Grep-first approach targets conflicting sections, different stats. Usage: /consistency-check "[full | since-last-review | entity:<name> | item:<name>]"'
---
Run the **consistency-check** workflow.

1. Call the `skill` tool with name `consistency-check` and read the full workflow before doing anything else.
2. Follow the loaded skill exactly: its phases, its director gates, and its approval steps are mandatory.
3. Resolve configuration from ``project.yaml`` via ``.claude/scripts/yaml-helper.sh`` as the skill instructs.

Arguments given by the user:

```
$ARGUMENTS
```

If no arguments were given, ask the user what to work on with the ``question`` tool rather than assuming.