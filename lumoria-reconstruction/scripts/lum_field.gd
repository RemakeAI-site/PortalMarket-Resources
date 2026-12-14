extends RefCounted

## Native field dressing only. Keep the SKU, generated product mesh, harvest
## body, regrowth, story trigger and original portal membrane with the game.
const MODELS := "res://scripts/lum_field_models.bin"
const GOODS := preload("res://scripts/lum_field_goods.gdshader")
const FINISH := preload("res://scripts/lum_field_finish.gdshader")
const LEVELS := [.191,.193,.240,.235,.237,.196,.222,.266,.227,.232,.228,.300]
const SHELTERS := ["PollenLily","MoonberryBriar","GlowcapBirch","SporeSlate",
	"AuroraSeam","MemoryIris","SilverDew","AmberStump","SeedCradle",
	"SilkBracts","NightBell","Heartwood","MoonGate"]
static var _cache := {}

static func _model(index:int) -> ArrayMesh:
	if _cache.has(index):
		var cached := _cache[index].get_ref() as ArrayMesh
		if cached: return cached
	var source := FileAccess.open(MODELS, FileAccess.READ)
	if not source or source.get_buffer(4).get_string_from_ascii() != "LFM1": return null
	source.seek(4+index*4)
	var offset := source.get_32()
	source.seek(offset)
	var pieces: Array = source.get_var(false)
	source.close()
	if pieces.size()!=5: return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pieces[0]
	arrays[Mesh.ARRAY_NORMAL] = pieces[1]
	arrays[Mesh.ARRAY_COLOR] = pieces[2]
	arrays[Mesh.ARRAY_INDEX] = pieces[3]
	var mesh := ArrayMesh.new()
	mesh.resource_name = SHELTERS[index]
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{.041 if index==12 else .016:pieces[4]})
	_cache[index] = weakref(mesh)
	return mesh

static func _place(parent:Node3D,index:int,q:int) -> MeshInstance3D:
	var mesh := _model(index)
	if not mesh: return null
	var paint: ShaderMaterial
	if _cache.has("paint"): paint = _cache["paint"].get_ref() as ShaderMaterial
	if not paint:
		paint = ShaderMaterial.new()
		paint.resource_name = "Lumoria / Wood, slate & living bracts"
		paint.shader = FINISH
		paint.set_shader_parameter(&"fibres",load("res://assets/goods/craft_grain.png"))
		_cache["paint"] = weakref(paint)
	var stand := MeshInstance3D.new()
	stand.name = SHELTERS[index]
	stand.mesh = mesh
	stand.material_override = paint
	stand.lod_bias = 1.0 if q>0 else .60
	stand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if index==12 and q>0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(stand)
	return stand

static func deposit(a,parent:Node3D,key:String,rarity:int,quality:int) -> void:
	var id := clampi(int(key.substr(1)),0,11)
	var bed := _place(parent,id,quality)
	var direction := clampf(-parent.position.x*.081,-.71,.71)
	if bed: bed.rotation.y = direction
	var object:Node3D = a.product(parent,Vector3.UP*(float(LEVELS[id])-.006),key,2.81)
	object.rotation.y = direction
	object.name = "Find_"+key
	object.set_meta(&"rarity",rarity)
	for piece:Node in object.get_children():
		if piece is MeshInstance3D:
			piece.lod_bias = 2.3 if quality>0 else 1.1
			var coat:ShaderMaterial
			if _cache.has(key): coat = _cache[key].get_ref() as ShaderMaterial
			if not coat:
				coat = ShaderMaterial.new()
				coat.shader = GOODS
				coat.resource_name = "Lumoria / "+key
				coat.set_shader_parameter(&"sku",id)
				coat.set_shader_parameter(&"fibres",load("res://assets/goods/craft_grain.png"))
				_cache[key] = weakref(coat)
			piece.material_override = coat

static func portal(a,gate:Node3D,q:int) -> void:
	if gate.has_node("MoonGate"): return
	_place(gate,12,q)
	for side in [-1,1]:
		var pier:StaticBody3D = a.solid(gate,Vector3(side*1.698,.911,.006),Vector3(.899,1.963,.728))
		pier.name = "WestJamb" if side<0 else "EastJamb"

static func attach(app,root:Node3D,q:int) -> void:
	var gate: Node3D = app.world.gate
	if not is_instance_valid(gate): return
	for child:Node in gate.get_children():
		if child is Label3D:
			child.position = Vector3(0,2.909,-.606)
			child.font_size = 48
			child.pixel_size = .00430
			child.outline_size = 3
			child.outline_modulate = Color("243931")
			child.modulate = Color("ffe6af")
			child.visibility_range_end = 24.
		if child is CPUParticles3D:
			child.amount = 12 if q>0 else 5
			child.scale_amount_max = .028
			child.scale_amount_min = .009
			child.emission_sphere_radius = .79
	if not root.has_node("Understory"):
		var layer := Understory.new()
		layer.name = "Understory"
		layer.game = app
		layer.fast = q==0
		root.add_child(layer)

static func quality(app,root:Node3D,q:int) -> void:
	for entry:Dictionary in app.world.deposits.values():
		var bed := entry.node as Node3D
		if not is_instance_valid(bed): continue
		for child in bed.get_children():
			if child is MeshInstance3D and child.name in SHELTERS:
				child.lod_bias = 1.0 if q>0 else .60
			elif child.name.begins_with("Find_"):
				for piece in child.get_children():
					if piece is MeshInstance3D: piece.lod_bias = 2.3 if q>0 else 1.1
	for child in app.world.gate.get_children():
		if child is CPUParticles3D: child.amount = 12 if q>0 else 5
	var sound := root.get_node_or_null("Understory") as Understory
	if sound: sound.fast = q==0
	var frame := app.world.gate.get_node_or_null("MoonGate") as MeshInstance3D
	if frame:
		frame.lod_bias = 1.0 if q>0 else .60
		frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if q>0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Original loop and one-shots, 97,631 samples in total. Ready-to-mix mono
## buffers instead of spending Web frames synthesizing noise or decoding MP3.
## No autoplay during mount, no global audio changes or lingering voices.
class Understory extends Node3D:
	const RECORDING := "res://scripts/lum_field_voices.bin"
	const PERCHES := [
		Vector3(6.7,5.5,2.1), Vector3(-7.3,4.7,2.45), Vector3(14.5,5.,-1.6),
		Vector3(-10.7,6.,-15.5), Vector3(3.4,6.6,-19.2), Vector3(-16.2,5.7,7.3)
	]
	var game
	var fast := false
	var quiet := true
	var voice: Array[AudioStreamPlayer3D] = []
	var take: Array[AudioStreamWAV] = []
	var seconds := 0.
	var bird_at := 2.45
	var oak_at := 6.85
	var rng := RandomNumberGenerator.new()
	var calls := 0

	func _open() -> bool:
		var file := FileAccess.open(RECORDING,FileAccess.READ)
		if not file or file.get_buffer(4).get_string_from_ascii()!="LF01": return false
		var hz := file.get_32()
		var lengths := [file.get_32(),file.get_32(),file.get_32(),file.get_32()]
		for i in 4:
			var wav := AudioStreamWAV.new()
			wav.format = AudioStreamWAV.FORMAT_8_BITS
			wav.mix_rate = hz
			wav.data = file.get_buffer(lengths[i])
			if i==0:
				wav.loop_end = lengths[i]
				wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			take.append(wav)
		file.close()
		rng.seed = 225319+int(game.s.seed)
		for i in 4:
			var p := AudioStreamPlayer3D.new()
			p.name = ["Moonwater","UpperSpring","Bough","Birdsong"][i]
			p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
			p.panning_strength = .53 if i<2 else .8
			p.bus = &"Master"
			p.stream = take[maxi(i-1,0)]
			p.pitch_scale = [1.,1.21,.97,1.][i]
			p.volume_db = -80.
			add_child(p)
			voice.append(p)
		# World coordinates of the two mouths at the foot of the falls.
		voice[0].position = Vector3(-19.18,.92,-2.01)
		voice[1].position = Vector3(-7.78,.56,-11.4)
		voice[2].position = PERCHES[0]
		voice[3].position = PERCHES[1]
		return true

	func _perch(eye:Vector3,distant:bool) -> Vector3:
		var options := []
		for p:Vector3 in PERCHES:
			var distance := p.distance_to(eye)
			if distance < 20. and (not distant or distance>6.): options.append(p)
		if options.is_empty(): return PERCHES[0]
		return options[rng.randi_range(0,options.size()-1)]

	func _process(dt:float) -> void:
		var active:bool = game.playing and not game.switching and int(game.s.world)==1 and float(game.g.settings.volume)>.00001 and (game.ui.page=="" or game.ui.live_shop_page())
		if not active:
			if not quiet:
				for player in voice:
					player.stop()
					player.volume_db = -80.
				quiet = true
			return
		if take.is_empty() and not _open():
			set_process(false)
			return
		quiet = false
		seconds += minf(dt,.15)
		var eye:Vector3 = game.cam.global_position
		var west := 1.-smoothstep(2.4,16.3,eye.distance_to(voice[0].global_position))
		var spring := 1.-smoothstep(1.7,10.8,eye.distance_to(voice[1].global_position))
		var swell := .93+.062*cos(seconds*.89)+.031*sin(seconds*1.41)
		if fast:
			if west>spring: spring=0.
			else: west=0.
		_water(voice[0],.133*west*swell,dt)
		_water(voice[1],.079*spring*(1.88-swell),dt)
		if seconds>=oak_at:
			oak_at=seconds+rng.randf_range(12.8,24.5)
			if not fast or not voice[3].playing:
				var p := _perch(eye,false)
				_event(2,1,p,rng.randf_range(.078,.122),rng.randf_range(.82,1.12))
		if seconds>=bird_at:
			bird_at=seconds+rng.randf_range(6.3,14.4)
			if not fast or not voice[2].playing:
				_event(3,2+calls%2,_perch(eye,true),rng.randf_range(.049,.079),rng.randf_range(.87,1.12))
				calls+=1

	func _event(id:int,sample:int,p:Vector3,gain:float,pitch:float) -> void:
		var player := voice[id]
		player.position=p
		var eye:Vector3 = game.cam.global_position
		var volume := gain*(1.-smoothstep(5.,29.,eye.distance_to(player.global_position)))
		if volume<.003: return
		player.stream=take[sample]
		player.volume_linear=volume
		player.pitch_scale=pitch
		player.play()

	func _water(player:AudioStreamPlayer3D,goal:float,dt:float) -> void:
		if goal<.0002 and not player.playing: return
		var gain := lerpf(player.volume_linear,goal,1.-exp(-5.3*dt))
		if gain<.00021:
			if player.playing: player.stop()
			player.volume_db=-80.
			return
		player.volume_linear=gain
		if not player.playing: player.play()

	func _exit_tree() -> void:
		for player in voice:
			if is_instance_valid(player):
				player.stop()
				player.stream=null
		take.clear()
		voice.clear()
		game=null
