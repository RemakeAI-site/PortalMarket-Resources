extends RefCounted

# Lightweight registry only: a save can contain a bottle in any world, on a
# shelf, in transit with a customer or in the warehouse. Never preload a scene.
const Catalog = preload("res://scripts/alc_products.gd")
const ROMAN := ["I", "II", "III", "IV", "V"]
const MODELS := "res://scripts/alc_trade_mesh.gd"

static func handles(key: String) -> bool:
	if key.length() != 6 or not key.begins_with("al"):
		return Catalog.EXTRA.has(key)
	# Reject truncated IDs, suffixes and malformed aliases.
	return key == Catalog.sku(key.substr(2, 2).to_int(), key.right(1).to_int())

static func _record(row: Dictionary, shape: String, kind: String, source: String) -> Dictionary:
	return {
		"name": row.name, "description": row.description, "color": row.color,
		"price": int(row.price), "rarity": int(row.rarity), "origin": 1,
		"category": kind, "shape": shape, "icon": shape, "source": source,
		"storage": "Сухое место", "equipment": ["rack", "glass", "cold"],
		"size": 1, "weight": 1, "stack": 12, "demand": 1.0,
		"property": "Компонент зелья"
	}

static func register(game_state) -> void:
	var items: Dictionary = game_state.items
	for key in Catalog.EXTRA:
		if items.has(key): continue
		var raw: Dictionary = Catalog.EXTRA[key]
		var item := _record(raw, raw.shape, "Флора", "Сбор в Люмории")
		item.demand = 0.96 + 0.03 * (int(key.right(1)) % 4)
		items[key] = item
	for id in Catalog.PRODUCTS.size():
		var recipe: Dictionary = Catalog.PRODUCTS[id]
		for q in range(1, 6):
			var key: String = Catalog.sku(id, q)
			if items.has(key): continue
			var item := _record(recipe, "flask", "Зелья", "Алхимия Люмории")
			item.name = "%s · %s" % [recipe.name, ROMAN[q - 1]]
			item.price = Catalog.price(id, q)
			item.quality = q
			item.brew_id = id
			item.form = int(recipe.form)
			item.property = "%s зелье · %s / V" % [Catalog.GRADES[q - 1], ROMAN[q - 1]]
			item.description = "%s  •  %s" % [recipe.description, item.property]
			# Ordinary profile preferences, price caps and checkout apply.
			item.demand = 0.94 + q * 0.02
			items[key] = item

# In the atlas one recipe counts once, represented by its best known grade.
# On shelves, in the bag and at the till each grade stays a separate SKU.
static func atlas_keys(g) -> Array:
	var result := []
	var best := {}
	for key in g.items:
		var item: Dictionary = g.items[key]
		if item.has("brew_id"):
			if not g.s.seen.has(key): continue
			var id: int = item.brew_id
			if not best.has(id) or item.quality > g.items[best[id]].quality:
				best[id] = key
		elif not Catalog.EXTRA.has(key) or g.s.seen.has(key):
			result.append(key)
	result.append_array(best.values())
	return result

static func atlas_count(g) -> int:
	var found := 0
	for key in atlas_keys(g):
		if g.s.seen.has(key): found += 1
	return found

static func atlas_total(g) -> int:
	return g.items.size() - Catalog.PRODUCTS.size() * (ROMAN.size() - 1)

static func product(art, parent: Node3D, p: Vector3, key: String, scale: float = 1.0) -> Node3D:
	# Lazily cache with the live Art instance. One opaque, LOD-enabled mesh
	# per visible item, compatible with the shop's reparent/MultiMesh path.
	if not art.has_meta("alchemy_goods"):
		art.set_meta("alchemy_goods", load(MODELS).new())
	var holder: Node3D = art.group(parent, p)
	holder.scale = Vector3.ONE * scale
	var row: Dictionary = art.db.items[key]
	var index := Catalog.PRODUCTS.size() * ROMAN.size() + int(key.right(1))
	if row.has("brew_id"):
		index = int(row.brew_id) * ROMAN.size() + int(row.quality) - 1
	art.get_meta("alchemy_goods").put(holder, index)
	art._fit_on_deck(parent, holder)
	return holder
