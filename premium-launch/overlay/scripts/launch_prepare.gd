extends RefCounted

# Ordered dependencies for the non-threaded web template. No world archives,
# geometry, game states or audio are instantiated during preparation. Roots
# still load their own dependencies if this list changes in a future release.
const COMMON := [
	"library", "context_targets", "navigation", "tasks",
	"goods_finish", "supply_art", "character_wardrobe", "expedition_products",
	"expedition_finds", "world_relics", "workshop_goods", "chronos_goods",
	"cubarium_goods", "lumoria_goods", "art", "portal_rig", "global_lighting"
]
const STORE := [
	"portal_lab", "portal_operations", "rack_display", "shop_wall_finish",
	"facility_craft", "facility_lab", "facility_garden", "facility_museum",
	"shop", "store_architecture", "store_openings", "store_ceiling",
	"store_materials", "store_retail", "store_warehouse", "store_lab",
	"store_city", "store_lighting", "store_motion", "store_performance",
	"global_perf"
]
const WORLD := [
	"world_perimeter", "field_materials", "world_opacity", "world_atmosphere",
	"materials_far", "scenic_finish", "global_materials", "global_runtime", "triad_sky"
]

var _idle_index := 0
var _idle_at := 0
var _idle_frames := 0

func idle(app, dt: float) -> void:
	# A handful of small, shared scripts only. Leave the menu alone under
	# CPU/GPU pressure. Never warm up a real shop or guess a save destination.
	if _idle_index >= 6: return
	if dt > 0.024:
		_idle_frames = 0
		return
	_idle_frames += 1
	var now := Time.get_ticks_msec()
	if _idle_frames < 10 or now < _idle_at: return
	var path := "res://scripts/%s.gd" % COMMON[_idle_index]
	_idle_index += 1
	if not app._scene_scripts.has(path):
		app._scene_script(path)
		if Time.get_ticks_msec() - now > 12:
			_idle_index = 6
	_idle_at = now + 110

func prepare(app, dest: int) -> bool:
	# Only yield when real work has exhausted a slice. Warm launches do not
	# wait between modules or play an artificial countdown.
	var paths := COMMON + (STORE if dest == 0 else WORLD)
	if dest != 0:
		paths.append("expedition" if dest <= 3 else "expedition_frontier")
	var started := Time.get_ticks_msec()
	var yields_left := 2
	for module in paths:
		var path := "res://scripts/%s.gd" % module
		if app._scene_scripts.has(path): continue
		var loaded: GDScript = app._scene_script(path)
		if not loaded or not loaded.can_instantiate():
			app._scene_scripts.erase(path)
			return false
		if yields_left > 0 and Time.get_ticks_msec() - started >= 75:
			yields_left -= 1
			await app.get_tree().process_frame
			started = Time.get_ticks_msec()
	return true
