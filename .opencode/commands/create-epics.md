---
description: 'Turn GDDs plus architecture into epics — one per architectural module, with untraced requirements. Then /create-stories [epic-slug]. Usage: /create-epics "[system-name | layer: foundation|core|feature|presentation | all] [--review full|lean|solo]"'
---
Run the **create-epics** workflow.

1. Call the `skill` tool with name `create-epics` and read the full workflow before doing anything else.
2. Follow the loaded skill exactly: its phases, its director gates, and its approval steps are mandatory.
3. Resolve configuration from ``project.yaml`` via ``.claude/scripts/yaml-helper.sh`` as the skill instructs.

Arguments given by the user:

```
$ARGUMENTS
```

If no arguments were given, ask the user what to work on with the ``question`` tool rather than assuming.