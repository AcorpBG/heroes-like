# Archived native RMG sources

Moved here from `src/gdextension/src/` on 2026-11-29 (owner decision, code review finding 1). These are the earlier native random-map-generator ports and their inspection ledgers, superseded by `src/gdextension/src/h3maped_rmg_core.cpp`. No build target has compiled them since they were archived in place (May and June 2026); they sat in the live source folder and made up about 214,000 of its lines.

They are kept, not deleted: they are reverse-engineering material (`AGENTS.md`, "Cleanup before the handoff").

## What is here

- `archived_h3maped_small_rmg_embedded_data_legacy_proxy_20260618.cpp`: the old proxy's embedded object and template data (about 152,000 lines).
- `archived_h3maped_small_rmg_legacy_proxy_20260618.cpp`: the old proxy and reconstruction implementation.
- `archived_h3maped_small_rmg_inspection_ledger_20260513.cpp`, `legacy_h3maped_small_rmg_inspection_ledger.cpp`: the inspection ledgers of recovered H3MapEd functions.
- `archived_h3maped_small_rmg_phase_ledger_20260513.cpp`, `archived_h3maped_small_rmg_active_boundary_20260513.cpp`, `archived_h3maped_small_rmg_overgrown_active_20260513.cpp`, `archived_h3maped_small_rmg_report_treadmill_20260513.cpp`: the phase ledger, the active boundary, the overgrown active port and the report code of that period.
- `archived_h3maped_small_rmg.hpp`, `archived_h3maped_small_rmg_embedded_data.hpp`: the two headers only these files include.

## Who reads them

Five recovery tools read these files as data, by path: `tools/rmg_audit_msk_mask_contract.py`, `tools/rmg_enrich_object_catalog_msk_fields.py`, `tools/rmg_native_embedded_data_audit.py`, `tools/rmg_python_validation_gate.py` and `tools/rmg_reward_guard_constructor_gap.py`.

## Rules

- Do not add these files to a build target; the live generator is `h3maped_rmg_core.cpp`.
- Do not edit them. A recovered function that is still needed is ported into the live core from its H3MapEd source, not copied from here (`docs/lessons-learned.md`, "Native RMG Recovery Discipline").
- The folder has a `.gdignore`, so the editor does not scan it.
