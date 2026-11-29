# Native RMG TerrainPlacement Chain

Document role: source-backed implementation ledger for the active native TerrainPlacement port.

This file records the recovered H3MapEd TerrainPlacement behavior now implemented in `h3maped_rmg_core` for the current one-level land Small/Medium native RMG chain. It is not a final-map density report and it is not permission to emit public generated maps before later generated-cell mutation phases are source-owned.

## Implemented Source Order

The active shared native core now executes these recovered TerrainPlacement pieces after `0x49b53d` terrain selection and `0x4a3f27` repaint scheduling:

1. `0x4bcff5` visual table/toolkit setup:
   - embeds recovered static visual rows from tables `0x543108`, `0x543380`, `0x5434f0`, `0x5435b0`, and `0x542f88`;
   - preserves the recovered row counts `79/46/24/33/48`, totaling `230` rows;
   - keeps terrain-specific constructor probability behavior for dirt, sand, normal land, water, and rock paths.
2. `0x4bce6d` / `0x4bcfc3` visual row selection:
   - classifies neighboring terrain through the recovered relation/classifier path;
   - builds the recovered `0x4ba868` toolkit range slots from row `shape_class` and row flag A;
   - applies the recovered `0x4ba91d` neighbor probe for complex terrain, where same-terrain neighbors only reduce the mask when the neighbor art row has flag A set;
   - applies the recovered `0x4baa81` simple/rock neighbor probe, which rejects same-terrain continuity for that vtable;
   - applies the recovered `0x4ba938` base-row probability path for full/native cells before the later final-sweep classifier path;
   - preserves the current art row through the recovered `0x4ba938` path when the current row is valid and class `0`;
   - consumes `0x4e7276` RNG from the post-`0x49b53d` state.
3. `0x4bad0f` scratch packing:
   - bit `0`: dirty marker;
   - bits `1..4`: terrain id;
   - bits `5..11`: selected visual/art row;
   - bit `12`: terrain flag A;
   - bit `13`: terrain flag B.
4. `0x49acf6` generated-cell writeback:
   - `GeneratedCell+0x24` bits `0..5`: terrain id;
   - `GeneratedCell+0x24` bits `6..13`: selected visual/art row;
   - `GeneratedCell+0x28` bits `15..16`: terrain flags.
5. `0x4bb74b/0x4bc5f0` live feedback:
   - one-level maps skip the terrain-9 full-map visual prefill through the recovered `0x4a3f27` `level_count <= 1` branch, then run the terrain-8 water visual prefill;
   - two-level terrain-9 prefill remains future-scoped; do not treat the current one-level implementation as underground parity;
   - `0x4bb681` reads the current effective terrain through `0x4bb71b` before writing a visual cell;
   - `0x4bb681` calls `0x4bb74b` live feedback only when that effective terrain differs from the active terrain;
   - `0x4bb681` same-terrain cells skip `0x4bb74b` feedback and route through direct `0x4bcfc3 + 0x4bad0f` visual/scratch rewrite;
   - owner/member-gated terrain repaint writes visual rows and flags through the same `0x4bb681` topology path instead of pre-setting terrain and posting feedback unconditionally;
   - set-A/set-B feedback drains by recovered ordered-tree first-node order, with key comparison by `(y, x)` for the supported one-level land path;
   - `0x4bc5f0` drains all set-A entries first, then drains set-B until set-B is empty, then returns to set-A if set-B processing repopulated it;
   - `0x4bbd01` retouch and `0x4bc988` candidate gates now read the active scratch terrain state, not only the base terrain array;
   - `0x4bc928` same-class region gating is recovered and checked against the native helper;
   - the same-class/region candidate branch is gated by recovered toolkit byte5-zero terrain behavior;
   - `0x4bb74b` byte5-zero live feedback walks the runtime-initialized `0x5a5028..0x5a5068` direction order, filters same active scratch terrain, removes and seeds existing set-A members that fail `0x4bc988`, and inserts absent same-terrain neighbors only when `0x4bc988` accepts them;
   - `0x4bba59` diagonal neighbor seeding only accepts the recovered byte5-zero neighbor branch;
   - `0x4bd0d1` owns the `0x4bc5f0` drain/final-sweep finalizer reached through the `0x4bd077 -> 0x4bd0b4` wrapper destruction path;
   - `0x4bbfcc` final whole-map sweep revisits the full grid and applies recovered class corrections only through the source-backed `0x4bcb91` and `0x4bcd43` probe predicates;
   - class-0 final-sweep cells route through the recovered `0x4ba938` current-row/base selector path instead of the classified `+0x14` bucket selector; when that path selects or reselects a class-0 row, native now keeps the recovered zeroed flag outputs instead of copying stale selected-row flags;
   - count-zero final-sweep cells route through the recovered `0x4bc5a3 -> 0x4bce6d -> vtable+0x10` selector path instead of unconditionally copying the current scratch visual record;
   - the recovered `0x4ba938` base selector argument surface is now ported: the first selector argument is the `0x4bce6d` neighbor/probability mask, the second selector argument is `-1` for ordinary `0x4bcfc3` base selection or the current art row for final-sweep current-record selection, and the probability threshold uses the source unsigned logical shift.

## Native Implementation

- `src/gdextension/src/h3maped_rmg_core.cpp`
- `src/gdextension/include/h3maped_rmg_core.hpp`
- `src/gdextension/src/rmg_native_core.cpp`
- `src/gdextension/include/rmg_native_core.hpp`
- `src/gdextension/src/h3maped_rmg_core_selftest.cpp`

## Validation Contract

The focused native selftest exercises the TerrainPlacement implementation broadly. It checks:

- one-level full-map water visual rows are written after skipping the recovered two-level-only terrain-9 prefill;
- post-water TerrainPlacement feedback writes additional visual rows;
- final sweep covers the full grid;
- no visual row bucket is missing;
- corrected final-sweep classes can preserve the current visual record instead of reporting a missing bucket;
- scratch words round-trip into generated-cell `+0x24/+0x28`;
- generated-cell terrain ids match the live terrain code;
- visual/art rows are nonzero for at least some cells;
- visual selection consumes RNG.
- a focused same-terrain water-scope regression writes direct `0x4bd099` visual cells while keeping `0x4bb74b` feedback count at zero;
- recovered set-A/set-B feedback behavior remains ordered-tree first-node ordered;
- `0x4bbd01` / `0x4bc988` scratch-terrain retouch paths stay wired to the active scratch words;
- `0x4bb74b` byte5-zero live feedback keeps absent non-candidates out of set-A and only seeds removed existing set-A members;
- same-class retouch branches remain limited to the recovered byte5-zero terrain path.

The exact `0x4ba91d` flag-A neighbor probe is an internal helper inside the shared native core. The current validation for that specific recovered behavior is source-backed implementation plus focused no-Godot payload comparison; the helper is not exposed as public API just to satisfy a narrow unit assertion.

## Remaining Checkpoint-2 Blocker

The known terrain toolkit vfunc drift is fixed in the active shared core: native no longer treats every nonzero same-terrain neighbor art row as connectable, and now uses recovered `0x4ba91d` flag-A semantics for complex same-terrain continuity. The final-sweep selector now uses the recovered `0x4bcb91`/`0x4bcd43` correction predicates, the recovered `0x4ba938` class-0 current-row/base selector path, the recovered count-zero final-sweep selector call path, and the recovered `0x4ba938` first-argument mask / second-argument current-row surface. The active core also ports the recovered set-A/set-B ordered-tree first-node drain behavior, byte5-zero same-class retouch routing, the `0x4bb74b` byte5-zero live-feedback branch, and the recovered `0x4bb681` same-terrain direct rewrite vs changed-terrain feedback split. This is still not a TerrainPlacement parity claim.

The focused same-run Medium comparison continues to block at `native_final_tile_stream_mismatch_against_same_run_0x49b2b6_payload`: the 36288-byte tile stream length matches, but the first mismatch is offset 1 (`cell=0`, `byte_in_cell=1`, `native=53`, `h3maped=54`). This moved the first-cell art from the previous wrong flag-A run (`61`) into the correct class-0 normal run, but still leaves a one-row drift inside that run. The generated-object payload remains short (`10923` native bytes vs `17057` H3MapEd bytes). The recovered `0x49b2b6` final tile serializer was rechecked against the same-run first-cell words: native is already carrying a different `word_0x24` before final writeout, so the first byte-1 mismatch is upstream generated-cell/private-state drift, not a source-backed serializer patch. Rechecked `0x4bc5f0` ordered set drain, `0x4bdbcd` ordered-tree comparator, and `0x4a3f27` TerrainPlacement caller order did not expose a new source-backed TerrainPlacement scope-order change in this slice. Any remaining TerrainPlacement queue/final-sweep order/RNG drift must be treated as live until phase/private-state comparison proves otherwise.

The `0x4bbd01` zero-run retouch direction table is source-backed by the older road/neighbor recovery ledger: `0x5a5028..0x5a5068` holds eight `(dx, dy)` records initialized by `0x4bf38b..0x4bf3f3`, with direction order `{N, NE, E, SE, S, SW, W, NW}`. The static data dump of `0x5a5028` returned zero dwords because this table is runtime-initialized, not because the direction order is unknown. Native already uses that recovered order.

Source evidence for this update:

- `.artifacts/rmg_recovery/ghidra_terrain_queue_helpers_dump_20260627/target_004bc5f0_FUN_004bc5f0.txt`
- `.artifacts/rmg_recovery/ghidra_phase_frontier_decompile_20260611/target_004a3f27_FUN_004a3f27.txt`
- `.artifacts/rmg_recovery/ghidra_visual_selector_dump_20260615/target_004bce6d_FUN_004bce6d.txt`
- `.artifacts/rmg_recovery/ghidra_terrain_toolkit_vfuncs_range_20260627/range_004ba868_004bab24.txt`
- `.artifacts/rmg_recovery/ghidra_terrain_toolkit_vfuncs_dump_20260627/target_004ba91d_references.txt`
- `.artifacts/rmg_recovery/ghidra_terrain_toolkit_vfuncs_dump_20260627/target_004baa81_references.txt`
- `.artifacts/rmg_recovery/ghidra_terrain_queue_helpers_dump_20260627/caller_004bb74b_FUN_004bb74b.txt`
- `.artifacts/rmg_recovery/ghidra_terrain_queue_helpers_dump_20260627/target_004bba59_FUN_004bba59.txt`
- `.artifacts/rmg_recovery/ghidra_terrain_queue_helpers_dump_20260627/caller_004bc988_FUN_004bc988.txt`
- `.artifacts/rmg_recovery/ghidra_terrain_queue_helpers_dump_20260627/caller_004bc74c_FUN_004bc74c.txt`
- `.artifacts/rmg_recovery/ghidra_terrain_queue_helpers_dump_20260627/target_004bbd01_FUN_004bbd01.txt`
- `.artifacts/rmg_recovery/ghidra_terrain_4bc928_dump_20260627/target_004bc928_FUN_004bc928.txt`
- `.artifacts/rmg_recovery/ghidra_visual_selector_dump_20260615/caller_004bb681_FUN_004bb681.txt`
- `.artifacts/rmg_recovery/ghidra_terrain_direction_table_5a5028_20260627/table_005a5028.txt`
- `archive/native-rmg-legacy-sources-2026-11-29/legacy_h3maped_small_rmg_inspection_ledger.cpp` (`h3maped_road_line_visit_458e61_report`, recovered `0x5a5028..0x5a5068` records and `0x4bf38b..0x4bf3f3` initializer)

Checkpoint 2 is still not complete because later relation/object generated-cell mutation caller order is not yet source-owned:

- `0x4a5767/0x49a318` relation reset caller order;
- `0x49aa63/0x49a932/0x49abd6/0x49a85d/0x49a962` candidate, occupied, action, and body caller order;
- `0x49cf34/0x4aa3e9` relation/reward attachment caller order.

Runtime map output remains fail-closed until those later phases are ported in source order and same-run private-state comparison passes.
