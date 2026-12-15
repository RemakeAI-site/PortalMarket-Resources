extends RefCounted

const LABELS = {
	"contract": "ПОЛЕВАЯ РАБОТА",
	"cub": "РЕЗОНАТОР ГЕОДЫ",
	"chr": "СДВИГ ЭПОХ",
	"alc": "АЛХИМИЯ",
	"frozen": "ЛЕДОВАЯ ЭКСПЕДИЦИЯ",
	"copper": "МЕДНАЯ КУЗНЯ",
	"sunken": "МОРСКОЙ ПРОМЫСЕЛ",
	"storm": "ЭНЕРГЕТИЧЕСКАЯ СТАНЦИЯ",
	"amber": "СЕЛЕКЦИОННЫЙ САД",
	"open": "ВХОД В МАГАЗИН", "secret": "ДВЕРЬ", "till": "КАССА", 
	"meet": "ЖИТЕЛЬ", "staff": "СОТРУДНИК", "fuse": "ЛАБОРАТОРИЯ", 
	"gate": "ПОРТАЛ", "home": "ОБРАТНЫЙ ПОРТАЛ", "depot": "СКЛАД", 
	"clockmaker": "МИРОН · ЧАСОВЩИК", "clock_mushroom": "НАХОДКА ДЛЯ МИРОНА", 
	"exp_node": "УЗЕЛ", "exp_info": "СХЕМА", "exp_vault": "ХРАНИЛИЩЕ", "exp_terminal": "КАРТА ЭКСПЕДИЦИЙ"
}
var tracked: Array[WeakRef] = []

func reset() -> void :
	tracked.clear()

func track(body: StaticBody3D, action: String) -> void :
	if LABELS.has(action.get_slice(":", 0)):
		tracked.append(weakref(body))

func build_payload(app, body: StaticBody3D) -> Dictionary:
	if not is_instance_valid(body) or not body.is_inside_tree() or body.is_queued_for_deletion():
		return {}
	var key: String = body.get_meta("use", "")
	var kind: = key.get_slice(":", 0)
	if not LABELS.has(kind): return {}
	var eye: Vector3 = app.cam.global_position
	var pos: = body.global_position
	var limit: = 3.25 if app.s.world else 2.65
	var dist: = eye.distance_to(pos)
	if dist > limit or dist < 0.13 or app.cam.is_position_behind(pos): return {}
	if kind == "secret" and ( not app.g.flag("moved") or absf(app.player.position.z + 3.04) <= 0.36):
		return {}
	var action: String = app.prompt_for(key)
	if action.is_empty(): return {}
	var title: String = LABELS[kind]
	if kind == "alc": title = str(body.get_meta("alc_title","АЛХИМИЯ")).to_upper()
	if kind == "frozen": title = str(body.get_meta("frozen_title","ЛЕДОВАЯ ЭКСПЕДИЦИЯ")).to_upper()
	if kind == "copper": title = str(body.get_meta("copper_title","МЕДНАЯ КУЗНЯ")).to_upper()
	if kind == "sunken": title = str(body.get_meta("sunken_title","МОРСКОЙ ПРОМЫСЕЛ")).to_upper()
	if kind == "storm": title = str(body.get_meta("storm_title","ЭНЕРГЕТИЧЕСКАЯ СТАНЦИЯ")).to_upper()
	if kind=="amber":title=str(body.get_meta("amber_title","СЕЛЕКЦИОННЫЙ САД")).to_upper()
	var caption: = action
	match kind:
		"meet", "staff":
			title = str(app.g.people[int(key.get_slice(":", 1))].name).to_upper() + " · " + title
			caption = "Поговорить" if kind == "meet" else "Открыть задачи"
		"gate":
			title = str(app.g.worlds[int(key.get_slice(":", 1)) + 1].name).to_upper()
			caption = "Открыть меню портала"
		"depot":
			caption = "Открыть склад"
	return {"key": key, "body": body, "pos": pos, "dist": dist, "title": title, "action": action, "caption": caption}

func visible_from(app, data: Dictionary) -> bool:
	var ray: = PhysicsRayQueryParameters3D.create(app.cam.global_position, data.pos, 3)
	var hit: Dictionary = app.player.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty(): return false
	return hit.collider == data.body or hit.collider.get_meta("use", "") == data.key

func choose(app) -> Dictionary:
	if not app.g.settings.touch and not app.prompt.is_empty() and not LABELS.has(app.focus.get_slice(":", 0)): return {}
	var bounds: Rect2 = app.get_viewport().get_visible_rect()
	var size: = bounds.size
	var center: = size * 0.5
	var queue: Array[Dictionary] = []
	var stale: = 0
	for ref in tracked:
		var body: StaticBody3D = ref.get_ref()
		if not is_instance_valid(body):
			stale += 1
			continue
		var data: = build_payload(app, body)
		if data.is_empty(): continue
		var point: Vector2 = app.cam.unproject_position(data.pos)
		if (str(data.key).begins_with("contract:") or str(data.key).begins_with("cub:") or str(data.key).begins_with("chr:") or str(data.key).begins_with("alc:") or str(data.key).begins_with("frozen:") or str(data.key).begins_with("copper:") or str(data.key).begins_with("sunken:") or str(data.key).begins_with("storm:") or str(data.key).begins_with("amber:")) and app.focus != data.key:
			# Do not pop the journal up as soon as the player spawns.
			if not app.g.settings.touch or (point - center).length() > size.x * .11:
				continue
		if not Rect2(size * 0.12, size * 0.76).has_point(point):
			continue
		data.score = ((point - center) / size).length() * 2.9 + data.dist * 0.135
		if app.focus == data.key and not app.prompt.is_empty():
			data.score -= 0.31 if app.g.settings.touch else 3.0
		queue.append(data)
	if stale > 8: tracked = tracked.filter( func(r: WeakRef): return r.get_ref() != null)
	queue.sort_custom( func(a: Dictionary, b: Dictionary): return a.score < b.score)
	for n in mini(queue.size(), 5):
		if visible_from(app, queue[n]): return queue[n]
	return {}

func validate(app, body: StaticBody3D, expected: String) -> Dictionary:
	if not app.active() or not app.gathering.is_empty() or not app.build.is_empty(): return {}
	var data: = build_payload(app, body)
	if data.is_empty() or data.key != expected or not visible_from(app, data): return {}
	var size: Vector2 = app.get_viewport().get_visible_rect().size
	if not Rect2(size * 0.09, size * 0.82).has_point(app.cam.unproject_position(data.pos)): return {}
	return data
