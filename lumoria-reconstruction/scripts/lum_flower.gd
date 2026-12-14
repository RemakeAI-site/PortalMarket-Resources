extends RefCounted

## Flight paths are a visual addition to the 2.4 contract. Only the contract
## awards the sample. The glasshouse field study is a separate, optional
## camera interaction; it never enters the timed contract or inventory.
const Shapes = preload("res://scripts/lum_flower_shapes.gd")
const Bell = preload("res://scripts/recon/mech_1.gd")
const TINT := [Color("59eaf7"),Color("c6ea67"),Color("ffaf46")]
const U := Vector3.UP
const TRACK := [0,1,3,7]
const WATCH_SECONDS := .73

static func attach(app,root: Node3D,q: int) -> void:
	if root.has_node("FlowerFlight") or not is_instance_valid(app.recon_activity): return
	if app.recon_activity.world!=1 or not app.recon_activity.sites.has_all(["__guide","dew","leaf","honey"]): return
	var flight := Habitat.new()
	flight.name = "FlowerFlight"
	root.add_child(flight)
	flight.mount(app,q)

static func quality(_app,root: Node3D,q: int) -> void:
	var flight := root.get_node_or_null("FlowerFlight")
	if flight: flight.set_tier(q)

class Habitat extends Node3D:
	var app
	var contract
	var guide_text := ""
	var beds: Array[Node3D] = []
	var petals: Array[MultiMesh] = []
	var marks: Array[MultiMesh] = []
	var pressure := Vector3.ZERO
	var opening := Vector3.ZERO
	var beat := Vector3i.ZERO
	var is_ready := false
	var is_claimed := false
	var wing_mesh: ArrayMesh
	var wing_finish: StandardMaterial3D
	var colony: MultiMeshInstance3D
	var rare: MultiMeshInstance3D
	var captive: MultiMeshInstance3D
	var leaves: Array[MeshInstance3D] = []
	var perch := PackedVector3Array()
	var atlas_step := 0
	var hint: Label3D
	var hold := 0.
	var transit := 0.
	var t := 0.
	var backlog := 0.
	var poll := 0.
	var cadence := .04
	var next_tick := .04
	var home: Vector3
	var opener := -1

	func set_tier(q: int) -> void:
		cadence = .05 if q==0 else .0333

	func mount(owner_app,q: int) -> void:
		app = owner_app
		contract = app.recon_activity
		guide_text = contract.cfg.intro
		set_tier(q)
		var matter := _finish(false)
		var accent := _finish(true)
		wing_mesh = Shapes.wing()
		wing_finish = _finish(true)
		var heart := Shapes.seed_lamp()
		var marker := SphereMesh.new()
		marker.radial_segments = 8
		marker.rings = 3
		# Keep the four original body objects in the context registry and the
		# same signal-driven light materials used by recon_activity.refresh().
		for key in ["__guide","dew","leaf","honey"]:
			var entry: Dictionary = contract.sites[key]
			var parent: Node3D = entry.body.get_parent()
			for obj in parent.get_children():
				if obj is MeshInstance3D and obj!=entry.mesh: obj.free()
			var lamp: MeshInstance3D = entry.mesh
			lamp.mesh = heart
			lamp.name = "LivingLamp"
			entry.mat.metallic = .09
			entry.mat.roughness = .24
			entry.mat.albedo_color = entry.mat.emission.lightened(.08)
			var label: Label3D = entry.label
			label.outline_modulate = Color("152f2c")
			label.outline_size = 8
			if key=="__guide":
				_model(parent,"BotanistsDesk",Shapes.herbarium(),matter)
				lamp.transform = Transform3D(Basis.IDENTITY.scaled(Vector3(.24,.23,.24)),Vector3(.352,.926,.265))
				label.position.y = 1.32
				label.visibility_range_end = 8.
				continue
			var i := Bell.KEYS.find(key)
			var color: Color = TINT[i]
			beds.append(parent)
			label.position.y = 1.62
			label.modulate = color.lerp(Color.WHITE,.58)
			label.visibility_range_end = 12.
			lamp.transform = Transform3D(Basis.IDENTITY,U*.97)
			_model(parent,"Nectary",Shapes.stalk(i,color),matter)
			var enamel := _finish(false)
			enamel.emission_enabled = true
			enamel.emission = color
			enamel.emission_energy_multiplier = .085
			var corolla := _batch(parent,"HingedPetals",Shapes.petal(i,color),enamel,[7,6,9][i])
			petals.append(corolla.multimesh)
			var count := _batch(parent,"BeatSeeds",marker,accent,12)
			marks.append(count.multimesh)
		colony = _batch(self,"GardenPollinators",wing_mesh,wing_finish,6)
		home = app.world.at(-.84,10.36)+U*1.52
		rare = _batch(self,"AtlasAtThePortal",wing_mesh,wing_finish,2)
		rare.visible = false
		_make_study()
		_sync()
		for i in 3:
			opening[i] = _open_amount(i)
			_set_petals(i)
		contract.action_feedback.connect(_respond)
		_advance(0.)

	func _finish(unlit: bool) -> StandardMaterial3D:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = .68
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		if unlit: mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		return mat

	func _model(parent: Node3D,title: String,mesh: Mesh,material: Material) -> MeshInstance3D:
		var model := MeshInstance3D.new()
		model.name = title
		model.mesh = mesh
		model.material_override = material
		model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		model.visibility_range_end = 21.
		parent.add_child(model)
		return model

	func _batch(parent: Node3D,title: String,mesh: Mesh,material: Material,count: int) -> MultiMeshInstance3D:
		var batch := MultiMeshInstance3D.new()
		batch.name = title
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_colors = true
		m.mesh = mesh
		m.instance_count = count
		batch.multimesh = m
		batch.material_override = material
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		batch.visibility_range_end = 21.
		parent.add_child(batch)
		return batch

	func _respond(id: String,_complete: bool) -> void:
		var i := Bell.KEYS.find(id)
		if i<0: return
		pressure[i] = 1.
		_sync()
		if is_ready:
			pressure = Vector3.ONE
			opener = i
			t = 0.

	func _sync() -> void:
		beat = Bell._beats(contract.state)
		is_ready = bool(contract.rec.get("ready",false))
		is_claimed = bool(contract.rec.get("claimed",false))
		if not is_ready and not is_claimed: opener = -1
		for i in 3:
			var entry: Dictionary = contract.sites[Bell.KEYS[i]]
			var status := " · такт %d" % beat[i] if beat[i]>0 else ""
			if is_ready: status = " · забрать пробу"
			if is_claimed: status = ""
			entry.label.text = Bell.NAMES[i]+status
			var m := marks[i]
			# Four repeats of a three-seed tally, readable from every path.
			for n in 12:
				var count := n%3
				var lit := count<beat[i]
				var p := Shapes.radial((n/3)*PI*.5+(count-1)*.321)*.153+U*.778
				var r := .049 if lit else .033
				m.set_instance_transform(n,Transform3D(Basis.IDENTITY.scaled(Vector3(r,.029,r)),p))
				m.set_instance_color(n,Color("fff1a7") if lit else Color("4c4031"))

	func _open_amount(i: int) -> float:
		if is_ready or is_claimed: return 1.
		return .075+.186*beat[i]

	func _set_petals(i: int) -> void:
		var mult := petals[i]
		var count := mult.instance_count
		for k in count:
			var angle := TAU*float(k)/count+.53*i
			var angle_up := .976-.784*opening[i]+.063*cos(k*2.7)
			var pose := Basis(U,angle)*Basis(Vector3.RIGHT,-angle_up)
			var scale := .98+.06*cos(angle*3.1)
			var at := U*.847+Shapes.radial(angle)*.084
			mult.set_instance_transform(k,Transform3D(pose.scaled_local(Vector3(1.,1.,scale)),at))
			mult.set_instance_color(k,Color.WHITE.darkened(.063*(k%3)))

	func _moth(draw: MultiMeshInstance3D,index: int,spot: Vector3,size: float,phase: float,tint: Color) -> void:
		var mult := draw.multimesh
		if mult.instance_count==2:
			# Single-insect pairs use an actual spatial origin. This keeps the
			# culling bounds local and permits position checks without a GPU.
			draw.global_position = spot
			spot = Vector3.ZERO
		var camera: Basis = app.cam.global_basis.orthonormalized()
		var face := camera*Basis(Vector3.BACK,.29*sin(phase*1.87))
		var hinge := .14+1.14*(.5+.5*sin(phase*22.34))
		for k in 2:
			var s := -1. if k==0 else 1.
			var rot := face*Basis(U,hinge*s)
			rot = rot.scaled_local(Vector3(s*size,size,size))
			mult.set_instance_transform(index*2+k,Transform3D(rot,spot))
			mult.set_instance_color(index*2+k,tint)

	func _garden(dt: float) -> void:
		for i in 3:
			pressure[i] = maxf(0.,pressure[i]-dt*.94)
			var target := _open_amount(i)+.29*sin(PI*pressure[i])
			if absf(opening[i]-target)>.001:
				opening[i] = move_toward(opening[i],target,dt*2.32)
				_set_petals(i)
			var phase := t+i*2.813
			var pos := beds[i].global_position+U*1.256
			var turn := Shapes.radial(phase*1.47)*(.296-.128*pressure[i])
			pos += turn+U*(.058*sin(phase*4.84)+.224*sin(PI*pressure[i]))
			# The same cyclic solution accepted by the contract drives the
			# pollinators from Dew to Leaf to Honey, regardless of beat offset.
			if is_ready or (is_claimed and opener>=0 and t<5.4):
				var u := fposmod(t,5.4)/1.8
				var idx := (i+floori(u))%3
				var f := fmod(u,1.)
				var a := beds[idx].global_position
				var b := beds[(idx+1)%3].global_position
				pos = a.lerp(b,smoothstep(.04,.96,f))+turn*.71+U*(1.243+.49*sin(f*PI))
			_moth(colony,i,pos,.79+.23*pressure[i],phase,Color.WHITE.lerp(TINT[i],.26))

	func _make_study() -> void:
		# These three positions are rooted in the raised beds, not in the
		# walkable central aisle or on the eastern workbench.
		var places := [Vector2(-11.47,-22.81),Vector2(-7.54,-25.83),Vector2(-11.47,-25.83)]
		for i in 3:
			var p: Vector2 = places[i]
			var mat := _finish(false)
			mat.emission_enabled = true
			mat.emission = TINT[i]
			var leaf := _model(self,"StainedLeaf%d" % (i+1),Shapes.atlas_leaf(i,TINT[i]),mat)
			leaf.position = app.world.at(p.x,p.y)+U*1.42
			leaf.rotation.y = -1.17 if i==1 else 1.23
			perch.append(leaf.position+leaf.basis.z*.173+U*.014)
			leaves.append(leaf)
		captive = _batch(self,"AtlasInTheGlasshouse",wing_mesh,wing_finish,2)
		hint = Label3D.new()
		hint.name = "FieldStudy"
		hint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		hint.font_size = 33
		hint.pixel_size = .00262
		hint.modulate = Color("fff4bc")
		hint.outline_modulate = Color("172e29")
		hint.outline_size = 9
		hint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hint.visibility_range_end = 6.7
		add_child(hint)
		var saved: Variant = contract.rec.get("atlas_mask",0)
		if (saved is int or saved is float) and int(saved) in TRACK:
			atlas_step = TRACK.find(int(saved))
		_study_summary()

	func _study_summary() -> void:
		for i in 3:
			var mat: StandardMaterial3D = leaves[i].material_override
			mat.emission_energy_multiplier = .38 if i==atlas_step else (.19 if i<atlas_step else .026)
		var note := "За воротами, в Стеклянном саду, проследите за бабочкой. С дорожки задержите на ней взгляд у каждого листа: голубого, зелёного, янтарного."
		if atlas_step==3: note = "Все три узора изучены. Теперь у обратного портала летает атласница."
		elif atlas_step: note += " Изучено: %d из 3." % atlas_step
		contract.cfg.intro = guide_text+"\n\nНаблюдение · необязательно\n"+note

	func _in_frame(pos: Vector3,half_width: float) -> bool:
		# Don't leave a stray cropped number at the edge when the player
		# looks down the aisle. Honor portrait and landscape viewports.
		var camera: Camera3D = app.cam
		if camera.is_position_behind(pos): return false
		var frame := camera.get_viewport().get_visible_rect().grow(-9.)
		var edge := camera.global_basis.x*half_width
		return frame.has_point(camera.unproject_position(pos-edge)) and frame.has_point(camera.unproject_position(pos+edge))

	func _study(dt: float,eye: Vector3) -> void:
		if atlas_step>=3:
			# A final lap over the conservatory medallion. The other rare
			# sighting at the return portal is permanent across contract renewals.
			var p := perch[0].lerp(perch[1],.5)+U*.302+Shapes.radial(t*.93)*.74+U*.142*sin(t*2.4)
			_moth(captive,0,p,1.27,t,Color("ffd3ff"))
			hint.visible = false
			return
		var target := perch[atlas_step]
		var spot := target+U*.054*sin(t*3.62)+Shapes.radial(t*2.61)*.036
		if transit>0.:
			transit = maxf(0.,transit-dt*.525)
			var u := 1.-transit
			spot = perch[atlas_step-1].lerp(spot,smoothstep(0.,1.,u))+U*.532*sin(u*PI)
		_moth(captive,0,spot,1.07,t,Color("ffd3ff"))
		# Keep the study on the aisle, not through the side glazing or from
		# behind a collision. A short look suffices; no click, item or deadline.
		var on_path := absf(eye.x+9.5)<1.53 and eye.z > -27.54 and eye.z < -20.57 and absf(eye.y-target.y)<1.45
		var near_house := absf(eye.x+9.5)<1.72 and eye.z > -27.61 and eye.z < -18.76
		hint.position = target+U*.579
		hint.visible = near_house and transit<=0. and _in_frame(hint.position,.59)
		var toward := target-eye
		var watching: bool = on_path and transit<=0. and toward.length_squared()<10.57 and -app.cam.global_basis.z.dot(toward.normalized())>.973
		hold = minf(WATCH_SECONDS,hold+dt) if watching else maxf(0.,hold-dt*1.61)
		if hint.visible:
			var bullets := roundi(hold/WATCH_SECONDS*5.)
			var title := "Смотри на бабочку" if bullets==0 else "●".repeat(bullets)+"○".repeat(5-bullets)
			if not on_path or toward.length_squared()>=10.57:
				title = "Подойди по дорожке"
			var text := "%s · %d/3" % [title,atlas_step+1]
			if hint.text!=text: hint.text = text
		if hold<WATCH_SECONDS: return
		hold = 0.
		atlas_step+=1
		contract.rec["atlas_mask"] = TRACK[atlas_step]
		hint.visible = false
		_study_summary()
		if atlas_step<3:
			transit = 1.
			app.sound.play("pick")
			app.toast("Узор 1 из 3 · теперь ищи зелёный лист" if atlas_step==1 else "Узор 2 из 3 · теперь ищи янтарный лист")
		else:
			app.sound.play("bell")
			app.toast("Три узора! Атласница прилетит к обратному порталу")
		app.save_game()

	func _advance(dt: float) -> void:
		t+=dt
		poll-=dt
		if poll<=0.:
			poll = .28
			if is_claimed!=bool(contract.rec.get("claimed",false)) or is_ready!=bool(contract.rec.get("ready",false)) or beat!=Bell._beats(contract.state):
				_sync()
		var eye: Vector3 = app.cam.global_position
		var study_near: bool = absf(eye.x+9.5)<6. and absf(eye.z+24.3)<7. and app.g.flag("area1")
		colony.visible = eye.distance_squared_to(Vector3(14.3,1.,1.35))<13.*13.
		rare.visible = atlas_step==3 and eye.distance_squared_to(home)<13.*13.
		captive.visible = study_near
		if colony.visible: _garden(dt)
		if rare.visible:
			var spot := home+Shapes.radial(.82*t)*.599+U*(.143*sin(2.84*t))
			_moth(rare,0,spot,1.42,t,Color("ffd3ff"))
		if study_near: _study(dt,eye)
		else:
			hint.visible = false
			hold = 0.
		next_tick = cadence if colony.visible or study_near or rare.visible else .19

	func _process(delta: float) -> void:
		if not is_instance_valid(contract) or not app.active():
			backlog = 0.
			return
		backlog+=delta
		if backlog<next_tick: return
		_advance(minf(backlog,.12))
		backlog = 0.
