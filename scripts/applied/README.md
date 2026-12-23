# Applied one-shot scripts

These scripts mutated `NurseVault.xcodeproj/project.pbxproj` to add test
targets (unit-test target, watch UI-test target). Both have been **applied**
and are kept for history only — re-running them against the current project
file would duplicate target references. New project surgery should be done
through a fresh, reviewed patch script placed here with its result documented
in CHANGES.md.

The `data-pipelines/` subdirectory holds the same kind of one-shot scripts
for the **reference data** (the Drug-card OCR cleanup, hybrid card repair,
and dedupe report) — see its README.
