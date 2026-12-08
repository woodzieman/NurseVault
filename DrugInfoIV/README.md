# IV-Specific Drug Cards (Option A)

This folder will contain IV-specific drug cards with their own template (dilution, compatibility, infusion rates, Y-site data).

**Status:** Structure created 2026-12-08. Awaiting clinical curation of which drugs belong here.

**Planned structure:**
- One folder per drug: `DrugInfoIV/<Generic> and <Brand>/`
- Same `names.txt` + `drug-information.txt` format as `DrugInfo/`, but with IV-specific sections
- Cards will have different section layouts (e.g., "Dilution", "Compatibility", "Infusion Rate" instead of generic "Dosing")

**Next steps:**
1. Curate the IV drug list (from route data + `monograph_report.csv` flags)
2. Write the IV card template spec (section list)
3. Create cards (rewrite from `DrugInfo/` source + add IV-specific content)
4. Parameterize `DrugReference.swift:87` to load both `DrugInfo/` and `DrugInfoIV/`
5. Add second sidebar section in `RootView`
6. Update search/grounding/watch to cover both sets
