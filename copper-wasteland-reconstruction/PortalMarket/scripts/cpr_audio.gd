extends Node3D
## Copper pack only. One listener (the live camera), two non-positional
## winds, four real point sources and a bounded pool for mechanical cues.
## See tools/soundcraft.py for the original, offline-synthesized PCM.
const BANK := "res://scripts/cpr_sound_bank.bin"
const FEED := Vector3(2.07,1.42,-19.51)
const HEAT := Vector3(4.02,2.03,-19.32)
const TAP := Vector3(5.39,1.37,-19.81)
const COOL := Vector3(6.74,1.24,-19.77)
const DECK := Vector3(15.87,0.,-13.)
const PLANT := Vector3(17.66,1.51,-3.05)
const VALVES := { "inlet":Vector3(-11.55,1.,-5.8), "bypass":Vector3(-9.45,1.,-5.8), "receiver":Vector3(13.55,1.,-3.95) }
const DB := {"valve":-16.,"piston":-16.5,"lock":-17.5,"brake":-14.5,"ore":-15.5,"ignite":-14.,"cast":-12.5,"steam":-15.,"release":-14.5,"stone":-19.,"deck":-19.5,"room":-18.5}
var _app:Node
var _sky:Node
var _rail:Node3D
var _pour:Node3D
var _dump:Node3D
var _load:Node3D
var _phase:=""
var _rail_phase:=""
var _step:=0.
var _stopped:=false
var _ore_fell:=false
var _quench:=false
var _tapped:=false
var _gain:=0.
var _at:=0
var _left:=1.
var _dice:=RandomNumberGenerator.new()
var samples:={}
var voices:Array[AudioStreamPlayer3D]=[]
var loops:Dictionary={}
var active_mix:=false

func install(app,world:Node3D)->void:
	_app=app
	_dice.seed=648265
	_sky=app.level.get_node_or_null("CopperAtmosphere")
	_rail=world.get_node_or_null("CopperRail")
	if _rail:
		_rail_phase=_rail.phase()
		_dump=_rail.get_node_or_null("TipCascade")
		_load=_rail.get_node_or_null("LoadingStream")
		_ore_fell=(_dump and _dump.visible) or (_load and _load.visible)
	_pour=world.get_node_or_null("CopperInteriors/Pour")
	_step=app.step
	var raw:=FileAccess.open(BANK,FileAccess.READ)
	if not raw or raw.get_buffer(4).get_string_from_ascii()!="CP11":
		push_error("Copper audio bank missing")
		return
	var rate:=raw.get_32()
	var count:=raw.get_32()
	if rate!=16000 or count!=18:
		push_error("Incompatible Copper bank")
		return
	for i in count:
		var length:=raw.get_8()
		var looped:=raw.get_8()
		var bytes:=raw.get_32()
		var key:=raw.get_buffer(length).get_string_from_ascii()
		if bytes<=0 or bytes>160000 or bytes+raw.get_position()>raw.get_length():
			push_error("Truncated Copper audio")
			samples.clear()
			return
		var clip:=AudioStreamWAV.new()
		clip.resource_name="Copper / "+key
		clip.format=AudioStreamWAV.FORMAT_16_BITS
		clip.mix_rate=rate
		clip.data=raw.get_buffer(bytes)
		if looped:
			clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
			clip.loop_end=bytes>>1
		samples[key]=clip
	raw.close()
	for i in 5:
		var ch:=_speaker("Impact"+str(i),11.,2.5)
		voices.append(ch)
	for key:String in ["wind","sand"]:
		var stream:=AudioStreamPlayer.new()
		stream.name=key
		stream.stream=samples[key]
		stream.volume_db=-54.
		add_child(stream)
		loops[key]=stream
	_bed("generator",PLANT,10.5,3.2)
	_bed("hearth",HEAT,18.,4.9)
	_bed("belt",FEED,8.5,2.8)
	_bed("rail",DECK,17.,4.)
	active_mix=true

func _speaker(key:String,reach:float,unit:float)->AudioStreamPlayer3D:
	var ch:=AudioStreamPlayer3D.new()
	ch.name=key
	ch.unit_size=unit
	ch.max_distance=reach
	ch.max_db=-10.
	ch.attenuation_filter_cutoff_hz=6500.
	ch.attenuation_filter_db=-13.
	add_child(ch)
	return ch

func _bed(key:String,p:Vector3,reach:float,unit:float)->void:
	var ch:=_speaker(key,reach,unit)
	ch.stream=samples[key]
	ch.volume_db=-54.
	ch.position=p
	loops[key]=ch

func _audible()->bool:
	return active_mix and is_inside_tree() and is_instance_valid(_app.cam) and _app.active() and _app.g.settings.volume>.0001

func at(key:String,source:Vector3,pitch:=1.,gain:=0.)->void:
	if not _audible() or not samples.has(key):return
	if _app.cam.global_position.distance_squared_to(source)>120.:return
	var ch:=voices[_at]
	_at=(_at+1)%voices.size()
	ch.stop()
	ch.position=source
	ch.stream=samples[key]
	ch.volume_db=float(DB[key])+gain
	ch.pitch_scale=pitch*_dice.randf_range(.966,1.031)
	ch.play()

# Keep the base game's single step clock. The existing shoe thud receives
# just a material layer and (on the three covered floors) early reflections.
func footsteps()->void:
	var now:float=_app.step
	if _step>.66 and now<_step and _audible():
		var p:Vector3=_app.player.global_position
		_left=-_left
		var ahead:Vector3=_app.player.global_basis.x
		var grate:bool=absf(p.x-DECK.x)<1.02 and absf(p.z-DECK.z)<6.1 and p.y>-.32
		var upper:bool=p.y>.22 and p.z< -13.2 and p.z> -23.1 and p.x>-.93 and p.x<10.1
		var threshold:bool=absf(p.x)<1.35 and absf(p.z-11.55)<.51
		var surface:="deck" if grate or upper or threshold else ("room" if _inside(p) else "stone")
		at(surface,p+ahead*.111*_left+Vector3.UP*.13,1. if _left>0. else .944)
	_step=now

func _inside(p:Vector3)->bool:
	if p.z<2.74 and p.z> -4.1 and p.x> -15.02 and p.x< -4.03:return true
	if p.z<1.62 and p.z> -5.0 and p.x>14.76 and p.x<21.09:return true
	return p.z< -13.2 and p.z> -21.12 and p.x>1. and p.x<10. and p.y<4.76

func valve(station:String,completed:bool,changed:bool)->void:
	if not VALVES.has(station):return
	var p:Vector3=VALVES[station]
	if station=="receiver":
		if completed:at("steam",p,.85,-2.)
		else:at("valve",p,.64,-4.)
	elif changed:at("valve",p,1.05 if station=="inlet" else .82)

func stage(phase:String,form:int,resume:=false)->void:
	if phase==_phase:return
	_phase=phase
	_tapped=resume
	_quench=resume
	if resume:return
	match phase:
		"loading":at("ore",FEED)
		"loaded":at("piston",FEED,1.12,-2.)
		"heating":at("ignite",HEAT)
		"hot":at("valve",HEAT,1.17,-5.)
		"casting":at("lock",TAP,.87,-2.)
		"cast":at("piston",TAP,1.+.08*form,-3.)
		"cooling":at("piston",COOL,.77,-1.)
		"ready":at("release",COOL,1.+.06*form)

func _smooth(key:String,goal:float,pitch:float,t:float)->void:
	var b=loops[key]
	if goal< -50. and not b.playing:return
	b.volume_db=lerpf(float(b.volume_db),goal,1.-exp(-t*(7. if goal>float(b.volume_db) else 9.)))
	b.pitch_scale=clampf(pitch,.47,1.41)
	if goal< -50. and b.volume_db< -47.:
		if b.playing:b.stop()
	elif not b.playing:b.play()

func _point(key:String,listener:Vector3,goal:float,pitch:float,t:float)->void:
	var b:=loops[key] as AudioStreamPlayer3D
	if listener.distance_squared_to(b.position)>b.max_distance*b.max_distance:
		if b.playing:b.stop()
		return
	_smooth(key,goal,pitch,t)

func _train(p:Vector3,shelter:float,dt:float)->void:
	if not is_instance_valid(_rail):return
	var engine:Vector3=_rail.at()+Vector3.UP*1.24
	var throttle:=clampf(float(_rail.rail_speed())/3.55,0.,1.)
	var next:String=_rail.phase()
	if next!=_rail_phase:
		if _rail_phase in ["К кузне","Обратный ход"]:at("brake",engine,1.,-5.*shelter)
		_rail_phase=next
	var falling:bool=(_dump and _dump.visible) or (_load and _load.visible)
	if falling and not _ore_fell:
		at("ore",_dump.global_position if _dump and _dump.visible else _load.global_position,.81,-4.*shelter)
	_ore_fell=falling
	var speaker:=loops.rail as AudioStreamPlayer3D
	speaker.position=engine
	_point("rail",p,-23.+10.*throttle-7.*shelter if throttle>.025 else -56.,.52+.58*throttle,dt)

# One slow mix clock. Cue one-shots are emitted from the real station and
# rail states; for cast and quench, wait for actual flow, not the UI tap.
func sample(p:Vector3,phase:String,progress:float,pressure:bool,dt:float)->void:
	if not active_mix:return
	if not _audible():
		if not _stopped:
			for ch in voices:ch.stop()
			for bed in loops.values():
				bed.stop()
				bed.volume_db=-54.
		_stopped=true
		return
	_stopped=false
	var cover:=1. if _inside(p) else 0.
	var speed:=.25
	var storm:=0.
	if is_instance_valid(_sky):
		cover=maxf(cover,clampf(float(_sky.shelter),0.,1.))
		speed=clampf((float(_sky.wind_speed.length())-1.5)/5.,0.,1.)
		storm=clampf(float(_sky.storm),0.,1.)
	_smooth("wind",-21.+8.*speed-22.*cover,.90+.20*speed,dt)
	_smooth("sand",-55. if cover>.9 or speed<.13 else -32.+8.*speed+6.*storm-27.*cover,1.+.12*speed,dt)
	_point("generator",p,-18. if pressure else -23.,1.08 if pressure else .84,dt)
	if phase=="casting" and not _tapped and ((_pour and _pour.visible) or progress>.23):
		_tapped=true
		at("cast",TAP)
	if phase=="cooling" and not _quench and progress>=.52:
		_quench=true
		at("steam",COOL,1.03)
	var heat:=progress if phase=="heating" else (1. if phase=="hot" else (1.-.72*progress if phase=="casting" else 0.))
	_gain=lerpf(_gain,heat,1.-exp(-dt*3.2))
	_point("hearth",p,(-20. if pressure else -26.)+8.*_gain,.83+.29*_gain,dt)
	_point("belt",p,-15.5 if phase=="loading" and progress<.97 else -56.,.9+.19*progress,dt)
	_train(p,cover,dt)

func _exit_tree()->void:
	for ch:Node in get_children():
		if ch is AudioStreamPlayer3D or ch is AudioStreamPlayer:
			ch.stop()
			ch.stream=null
	loops.clear()
	voices.clear()
	samples.clear()
	active_mix=false
