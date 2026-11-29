class_name AnimationCueCatalog
extends RefCounted

const CATALOG_PATH := "res://content/animation_event_cues.json"
const SCHEMA_ID := "animation_event_cue_catalog_v1"
const PREFERENCE_POLICY_SCHEMA_ID := "animation_playback_preference_policy_v1"
const VALIDATION_SMOKE_HARNESS_SCHEMA_ID := "animation_validation_smoke_harness_v1"
const MODE_NORMAL := "normal"
const MODE_REDUCED_MOTION := "reduced_motion"
const MODE_FAST := "fast"
const MODE_REDUCED_MOTION_FAST := "reduced_motion_fast"
const REQUIRED_SURFACES := ["battle", "overworld", "town", "spell", "artifact", "ui"]
const BATTLE_TROOP_STATE_CONTRACT_SCHEMA_ID := "battle_troop_sprite_state_contract_v1"
const OVERWORLD_OBJECT_STATE_CONTRACT_SCHEMA_ID := "overworld_object_state_contract_v1"
const BATTLE_TROOP_REQUIRED_STATE_FAMILIES := [
	"idle",
	"ready",
	"move",
	"attack",
	"hit",
	"death",
	"cast",
	"status",
	"defend",
	"retreat",
	"surrender",
]
const OVERWORLD_OBJECT_REQUIRED_STATE_FAMILIES := [
	"idle",
	"active",
	"visited",
	"depleted",
	"captured",
	"blocked",
	"guarded",
	"route-open",
	"route-closed",
	"ambient-loop",
]
const BATTLE_TROOP_REPRESENTATIVE_EVENTS := {
	"idle": "battle_stack_idle",
	"ready": "battle_stack_ready",
	"move": "battle_unit_move",
	"attack": "battle_unit_melee_attack",
	"hit": "battle_unit_hit",
	"death": "battle_unit_death",
	"cast": "battle_unit_cast",
	"status": "battle_status_applied",
	"defend": "battle_unit_defend",
	"retreat": "battle_unit_retreat",
	"surrender": "battle_unit_surrender",
}
const OVERWORLD_OBJECT_REPRESENTATIVE_EVENTS := {
	"idle": "overworld_object_idle",
	"active": "overworld_object_active",
	"visited": "overworld_object_visited",
	"depleted": "overworld_object_depleted",
	"captured": "overworld_object_captured",
	"blocked": "overworld_object_blocked",
	"guarded": "overworld_object_guarded",
	"route-open": "overworld_route_open",
	"route-closed": "overworld_route_closed",
	"ambient-loop": "overworld_object_ambient",
}
const REQUIRED_FIELDS := [
	"event_id",
	"cue_id",
	"surface",
	"subject_kind",
	"animation_state_family",
	"animation_state",
	"playback_policy",
	"blocking_policy",
	"vfx_cue_ids",
	"audio_cue_ids",
	"fallbacks",
	"validation_tags",
	"producer_refs",
]
const FALLBACK_FIELDS := ["reduced_motion_tag", "fast_mode_tag"]
const REPRESENTATIVE_POLICY_EVENTS := [
	"battle_unit_move",
	"battle_unit_melee_attack",
	"battle_unit_hit",
	"battle_unit_death",
	"overworld_object_visited",
	"overworld_object_captured",
	"overworld_object_depleted",
	"overworld_route_blocked",
	"overworld_object_ambient",
	"town_building_built",
	"spell_cast_battle",
	"artifact_equipped",
	"ui_invalid_action",
]
const VALIDATION_SMOKE_REPRESENTATIVE_EVENTS := {
	"battle": ["battle_unit_move", "battle_unit_melee_attack", "battle_unit_death"],
	"overworld": ["overworld_object_captured", "overworld_object_guarded", "overworld_route_open"],
	"town": ["town_captured", "town_building_built"],
	"spell": ["spell_cast_battle", "spell_effect_damage"],
	"artifact": ["artifact_acquired", "artifact_equipped"],
	"ui": ["ui_invalid_action", "ui_resource_delta"],
}
const VALIDATION_SMOKE_EXPECTED_STATE_FAMILIES := {
	"battle_unit_move": "move",
	"battle_unit_melee_attack": "attack",
	"battle_unit_death": "death",
	"overworld_object_captured": "captured",
	"overworld_object_guarded": "guarded",
	"overworld_route_open": "route-open",
	"town_captured": "captured",
	"town_building_built": "construction",
	"spell_cast_battle": "spell_cast",
	"spell_effect_damage": "spell_effect",
	"artifact_acquired": "pickup",
	"artifact_equipped": "equip",
	"ui_invalid_action": "microinteraction",
	"ui_resource_delta": "microinteraction",
}

static func load_catalog() -> Dictionary:
	return ContentService.load_json(CATALOG_PATH)

static func event_cue_catalog_report(catalog: Dictionary = {}) -> Dictionary:
	var source := catalog if not catalog.is_empty() else load_catalog()
	var entries := _entries(source)
	var errors := []
	var warnings := []
	var event_ids := []
	var cue_ids := []
	var surface_counts := {}
	var state_family_counts := {}
	var playback_policy_counts := {}
	var blocking_policy_counts := {}
	var validation_tag_counts := {}
	var fallback_counts := {"reduced_motion": 0, "fast_mode": 0}
	var placeholder_counts := {"vfx": 0, "audio": 0}
	var producer_ref_count := 0

	if String(source.get("schema_id", "")) != SCHEMA_ID:
		errors.append("Catalog schema_id must be %s." % SCHEMA_ID)

	var runtime_policy: Dictionary = source.get("runtime_policy", {}) if source.get("runtime_policy", {}) is Dictionary else {}
	for blocked_policy in ["save_version_bump", "final_sprite_import", "final_vfx_import", "final_audio_import", "renderer_asset_pipeline", "playback_runtime", "broad_ui_polish"]:
		if bool(runtime_policy.get(blocked_policy, true)):
			errors.append("Runtime policy must keep %s disabled for this slice." % blocked_policy)

	for entry_value in entries:
		if not (entry_value is Dictionary):
			errors.append("Catalog contains a non-dictionary entry.")
			continue
		var entry: Dictionary = entry_value
		var event_id := String(entry.get("event_id", "")).strip_edges()
		var cue_id := String(entry.get("cue_id", "")).strip_edges()
		var surface := String(entry.get("surface", "")).strip_edges()
		var state_family := String(entry.get("animation_state_family", "")).strip_edges()
		var playback_policy := String(entry.get("playback_policy", "")).strip_edges()
		var blocking_policy := String(entry.get("blocking_policy", "")).strip_edges()

		for field in REQUIRED_FIELDS:
			if not entry.has(field):
				errors.append("%s is missing required field %s." % [event_id if event_id != "" else "<entry>", field])
		if event_id == "":
			errors.append("Catalog entry has an empty event_id.")
		elif event_id in event_ids:
			errors.append("Catalog repeats event_id %s." % event_id)
		else:
			event_ids.append(event_id)
		if cue_id == "":
			errors.append("%s has an empty cue_id." % event_id)
		elif cue_id in cue_ids:
			errors.append("Catalog repeats cue_id %s." % cue_id)
		else:
			cue_ids.append(cue_id)
		if surface not in REQUIRED_SURFACES:
			errors.append("%s uses unsupported surface %s." % [event_id, surface])
		_increment(surface_counts, surface)
		_increment(state_family_counts, state_family)
		_increment(playback_policy_counts, playback_policy)
		_increment(blocking_policy_counts, blocking_policy)

		var fallbacks: Dictionary = entry.get("fallbacks", {}) if entry.get("fallbacks", {}) is Dictionary else {}
		for fallback_field in FALLBACK_FIELDS:
			var fallback_value := String(fallbacks.get(fallback_field, "")).strip_edges()
			if fallback_value == "":
				errors.append("%s missing fallback %s." % [event_id, fallback_field])
		if String(fallbacks.get("reduced_motion_tag", "")).strip_edges() != "":
			fallback_counts["reduced_motion"] = int(fallback_counts.get("reduced_motion", 0)) + 1
		if String(fallbacks.get("fast_mode_tag", "")).strip_edges() != "":
			fallback_counts["fast_mode"] = int(fallback_counts.get("fast_mode", 0)) + 1

		var vfx_ids := _string_array(entry.get("vfx_cue_ids", []))
		var audio_ids := _string_array(entry.get("audio_cue_ids", []))
		if vfx_ids.is_empty():
			errors.append("%s must define at least one VFX cue id or placeholder." % event_id)
		var ambient_owned := event_id in ["overworld_object_idle", "overworld_object_ambient"] and String(entry.get("audio_owner", "")) == "AmbientAudio"
		if audio_ids.is_empty() and not ambient_owned:
			errors.append("%s must define at least one audio cue id or placeholder." % event_id)
		for vfx_id in vfx_ids:
			if String(vfx_id).begins_with("vfx_placeholder_"):
				placeholder_counts["vfx"] = int(placeholder_counts.get("vfx", 0)) + 1
		for audio_id in audio_ids:
			if String(audio_id).begins_with("audio_placeholder_"):
				placeholder_counts["audio"] = int(placeholder_counts.get("audio", 0)) + 1

		var validation_tags := _string_array(entry.get("validation_tags", []))
		if validation_tags.is_empty():
			errors.append("%s must define validation_tags." % event_id)
		for tag in validation_tags:
			_increment(validation_tag_counts, tag)
		var producer_refs := _string_array(entry.get("producer_refs", []))
		if producer_refs.is_empty():
			errors.append("%s must define producer_refs." % event_id)
		producer_ref_count += producer_refs.size()
		if not bool(entry.get("skippable", false)):
			warnings.append("%s is not skippable; confirm this before playback runtime adoption." % event_id)

	for surface in REQUIRED_SURFACES:
		if int(surface_counts.get(surface, 0)) <= 0:
			errors.append("Catalog has no entries for required surface %s." % surface)
	for required_event in _required_representative_events():
		if required_event not in event_ids:
			errors.append("Catalog is missing representative event %s." % required_event)
	for required_tag in ["battle", "overworld", "town", "spell", "artifact", "ui", "resolved_event"]:
		if int(validation_tag_counts.get(required_tag, 0)) <= 0:
			errors.append("Catalog is missing validation tag %s." % required_tag)
	if int(state_family_counts.get("move", 0)) <= 0 or int(state_family_counts.get("captured", 0)) <= 0:
		errors.append("Catalog must include battle move and overworld capture state families.")
	if int(fallback_counts.get("reduced_motion", 0)) != entries.size() or int(fallback_counts.get("fast_mode", 0)) != entries.size():
		errors.append("Every catalog entry must define reduced-motion and fast-mode fallback tags.")

	var public_payload := {
		"schema_id": String(source.get("schema_id", "")),
		"schema_status": String(source.get("schema_status", "")),
		"entry_count": entries.size(),
		"surface_counts": surface_counts,
		"state_family_counts": state_family_counts,
		"playback_policy_counts": playback_policy_counts,
		"blocking_policy_counts": blocking_policy_counts,
		"fallback_counts": fallback_counts,
		"placeholder_counts": placeholder_counts,
		"producer_ref_count": producer_ref_count,
		"runtime_policy": runtime_policy,
		"warnings": warnings,
		"errors": errors,
	}
	return {
		"ok": errors.is_empty(),
		"schema_id": SCHEMA_ID,
		"schema_status": "animation_event_cue_catalog_contract_validated",
		"entry_count": entries.size(),
		"event_ids": event_ids,
		"surface_counts": surface_counts,
		"state_family_counts": state_family_counts,
		"playback_policy_counts": playback_policy_counts,
		"blocking_policy_counts": blocking_policy_counts,
		"validation_tag_counts": validation_tag_counts,
		"fallback_counts": fallback_counts,
		"placeholder_counts": placeholder_counts,
		"producer_ref_count": producer_ref_count,
		"runtime_policy": runtime_policy,
		"warnings": warnings,
		"errors": errors,
		"public_payload": public_payload,
	}


static func normalize_animation_preferences(preferences: Dictionary = {}) -> Dictionary:
	var accessibility: Dictionary = preferences.get("accessibility", {}) if preferences.get("accessibility", {}) is Dictionary else {}
	var gameplay: Dictionary = preferences.get("gameplay", {}) if preferences.get("gameplay", {}) is Dictionary else {}
	var animation: Dictionary = preferences.get("animation", {}) if preferences.get("animation", {}) is Dictionary else {}
	var reduced_motion := bool(preferences.get("reduced_motion", preferences.get("reduce_motion", accessibility.get("reduce_motion", accessibility.get("reduced_motion", false)))))
	var reduced_flashes := bool(preferences.get("reduced_flashes", preferences.get("reduce_flashes", accessibility.get("reduce_flashes", accessibility.get("reduced_flashes", false)))))
	var fast_mode := bool(preferences.get("fast_mode", preferences.get("fast_resolution", gameplay.get("fast_mode", animation.get("fast_mode", false)))))
	var mode_hint := String(preferences.get("mode", preferences.get("speed_mode", ""))).strip_edges()
	match mode_hint:
		MODE_REDUCED_MOTION:
			reduced_motion = true
			fast_mode = false
		MODE_FAST, "fast_mode":
			fast_mode = true
			reduced_motion = false
		MODE_REDUCED_MOTION_FAST, "combined":
			reduced_motion = true
			fast_mode = true
		MODE_NORMAL:
			reduced_motion = false
			fast_mode = false

	var mode := MODE_NORMAL
	if reduced_motion and fast_mode:
		mode = MODE_REDUCED_MOTION_FAST
	elif reduced_motion:
		mode = MODE_REDUCED_MOTION
	elif fast_mode:
		mode = MODE_FAST

	return {
		"schema_id": PREFERENCE_POLICY_SCHEMA_ID,
		"mode": mode,
		"reduced_motion": reduced_motion,
		"reduced_flashes": reduced_flashes,
		"fast_mode": fast_mode,
		"visual_fallback_preference": "reduced_motion_tag" if reduced_motion else ("fast_mode_tag" if fast_mode else "animation_state"),
		"timing_preference": MODE_FAST if fast_mode else MODE_NORMAL,
		"combined_policy": "reduced_motion_visual_fast_timing" if reduced_motion and fast_mode else "single_preference",
		"duration_scale": 0.35 if fast_mode else 1.0,
		"max_duration_ms": 180 if fast_mode else (260 if reduced_motion else 700),
		"allows_large_motion": not reduced_motion,
		"allows_camera_motion": not reduced_motion,
		"allows_loop_motion": not reduced_motion,
		"allows_strong_flash": not reduced_motion and not reduced_flashes,
		"audio_policy": "placeholder_cues_allowed_no_final_import",
	}

static func cue_playback_policy_for_event(event_id: String, preferences: Dictionary = {}, catalog: Dictionary = {}) -> Dictionary:
	var entry := _entry_for_event(event_id, catalog if not catalog.is_empty() else load_catalog())
	if entry.is_empty():
		return {}
	return _cue_playback_policy_for_entry(entry, normalize_animation_preferences(preferences))


static func _entries(catalog: Dictionary) -> Array:
	var entries = catalog.get("entries", [])
	return entries if entries is Array else []


static func _entry_for_event(event_id: String, catalog: Dictionary) -> Dictionary:
	var normalized_event_id := String(event_id).strip_edges()
	if normalized_event_id == "":
		return {}
	for entry_value in _entries(catalog):
		if entry_value is Dictionary and String(entry_value.get("event_id", "")) == normalized_event_id:
			return entry_value
	return {}

static func _cue_playback_policy_for_entry(entry: Dictionary, preferences: Dictionary) -> Dictionary:
	var fallbacks: Dictionary = entry.get("fallbacks", {}) if entry.get("fallbacks", {}) is Dictionary else {}
	var reduced_motion := bool(preferences.get("reduced_motion", false))
	var reduced_flashes := bool(preferences.get("reduced_flashes", false))
	var fast_mode := bool(preferences.get("fast_mode", false))
	var selected_fallback_tag := ""
	var selected_animation_state := String(entry.get("animation_state", ""))
	var visual_policy := "authored_animation_state"
	if reduced_motion:
		selected_fallback_tag = String(fallbacks.get("reduced_motion_tag", ""))
		selected_animation_state = selected_fallback_tag
		visual_policy = "reduced_motion_fallback"
	elif fast_mode:
		selected_fallback_tag = String(fallbacks.get("fast_mode_tag", ""))
		selected_animation_state = selected_fallback_tag
		visual_policy = "fast_mode_fallback"

	var selected_blocking_policy := String(entry.get("blocking_policy", ""))
	if fast_mode and selected_blocking_policy in ["input_blocking_timeout", "inherits_source"]:
		selected_blocking_policy = "nonblocking_fast_resolve"
	elif reduced_motion and selected_blocking_policy == "input_blocking_timeout":
		selected_blocking_policy = "nonblocking_reduced_motion"

	var selected_vfx_ids := _string_array(entry.get("vfx_cue_ids", []))
	var selected_audio_ids := _string_array(entry.get("audio_cue_ids", []))
	if reduced_motion or reduced_flashes:
		var reduced_flash_tag := String(fallbacks.get("reduced_motion_tag", ""))
		selected_vfx_ids = [reduced_flash_tag] if reduced_flash_tag != "" else []
	elif fast_mode:
		selected_vfx_ids = [selected_fallback_tag] if selected_fallback_tag != "" else []

	return {
		"schema_id": PREFERENCE_POLICY_SCHEMA_ID,
		"mode": String(preferences.get("mode", MODE_NORMAL)),
		"event_id": String(entry.get("event_id", "")),
		"cue_id": String(entry.get("cue_id", "")),
		"surface": String(entry.get("surface", "")),
		"subject_kind": String(entry.get("subject_kind", "")),
		"animation_state_family": String(entry.get("animation_state_family", "")),
		"base_animation_state": String(entry.get("animation_state", "")),
		"selected_animation_state": selected_animation_state,
		"selected_fallback_tag": selected_fallback_tag,
		"selected_visual_policy": visual_policy,
		"selected_playback_policy": "fast_resolve" if fast_mode else String(entry.get("playback_policy", "")),
		"selected_blocking_policy": selected_blocking_policy,
		"skippable": true if fast_mode else bool(entry.get("skippable", false)),
		"duration_scale": float(preferences.get("duration_scale", 1.0)),
		"max_duration_ms": int(preferences.get("max_duration_ms", 700)),
		"allows_large_motion": bool(preferences.get("allows_large_motion", true)),
		"allows_camera_motion": bool(preferences.get("allows_camera_motion", true)),
		"allows_loop_motion": bool(preferences.get("allows_loop_motion", true)),
		"allows_strong_flash": bool(preferences.get("allows_strong_flash", true)),
		"reduced_flashes": reduced_flashes,
		"audio_policy": String(preferences.get("audio_policy", "")),
		"timing_preference": String(preferences.get("timing_preference", MODE_NORMAL)),
		"combined_policy": String(preferences.get("combined_policy", "single_preference")),
		"selected_vfx_cue_ids": selected_vfx_ids,
		"selected_audio_cue_ids": selected_audio_ids,
		"validation_tags": _string_array(entry.get("validation_tags", [])),
	}


static func _required_representative_events() -> Array:
	return [
		"battle_stack_idle",
		"battle_stack_ready",
		"battle_unit_move",
		"battle_unit_melee_attack",
		"battle_unit_hit",
		"battle_unit_death",
		"battle_unit_cast",
		"battle_status_applied",
		"battle_unit_defend",
		"battle_unit_retreat",
		"overworld_object_visited",
		"overworld_object_captured",
		"overworld_object_depleted",
		"overworld_object_blocked",
		"overworld_object_guarded",
		"overworld_route_blocked",
		"overworld_route_open",
		"overworld_route_closed",
		"overworld_object_ambient",
		"town_captured",
		"town_building_built",
		"town_units_recruited",
		"spell_cast_battle",
		"spell_effect_damage",
		"artifact_acquired",
		"artifact_equipped",
		"ui_invalid_action",
	]


static func _string_array(value: Variant) -> Array:
	var result := []
	if not (value is Array):
		return result
	for item in value:
		var text := String(item).strip_edges()
		if text != "" and text not in result:
			result.append(text)
	return result

static func _increment(counts: Dictionary, key: String) -> void:
	var normalized := String(key).strip_edges()
	if normalized == "":
		normalized = "<empty>"
	counts[normalized] = int(counts.get(normalized, 0)) + 1
