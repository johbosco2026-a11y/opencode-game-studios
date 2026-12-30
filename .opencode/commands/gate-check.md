---
description: 'Ready to advance between development phases? PASS/CONCERNS/NOT ASSESSED/FAIL with blockers and required artifacts. ''Can we move to production?'' Usage: /gate-check "[target-phase: systems-design | technical-setup | pre-production | production | polish | release] [--review full|lean|solo]"'
---
Run the **gate-check** workflow.

1. Call the `skill` tool with name `gate-check` and read the full workflow before doing anything else.
2. Follow the loaded skill exactly: its phases, its director gates, and its approval steps are mandatory.
3. Resolve configuration from ``project.yaml`` via ``.claude/scripts/yaml-helper.sh`` as the skill instructs.

Arguments given by the user:

```
$ARGUMENTS
```

If no arguments were given, ask the user what to work on with the ``question`` tool rather than assuming.