---
description: 'A GDD changed — scan ADRs and the traceability index for now-stale architectural decisions. Impact report, guides resolution. Usage: /propagate-design-change "[path/to/changed-gdd.md] [--review full|lean|solo]"'
---
Run the **propagate-design-change** workflow.

1. Call the `skill` tool with name `propagate-design-change` and read the full workflow before doing anything else.
2. Follow the loaded skill exactly: its phases, its director gates, and its approval steps are mandatory.
3. Resolve configuration from ``project.yaml`` via ``.claude/scripts/yaml-helper.sh`` as the skill instructs.

Arguments given by the user:

```
$ARGUMENTS
```

If no arguments were given, ask the user what to work on with the ``question`` tool rather than assuming.