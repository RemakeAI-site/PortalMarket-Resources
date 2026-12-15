extends Node3D
## Orchard · ID9 acoustic director. Original PCM, localized at the actual
## objects. No buses, listeners, timers, or game-world state are installed.
const BANK:="res://scripts/amg_sound_bank.bin"
const ROOT:=preload("res://scripts/amg_terrain.gd")
const HALL:=preload("res://scripts/amg_architecture.gd")
const LOOPS:=[&"canopy",&"rain",&"channel",&"dome",&"lacuna",&"pump"]
const FOLEY:=[&"clay0",&"clay1",&"wood0",&"wood1",&"stone0",&"stone1",&"mud0",&"mud1",&"call",&"reply",&"wings",&"katydid",&"drip"]
# Trim in dB, retrigger interval, priority, effective radius.
const CUES:={
	&"plant":[-10.4,.15,3,7.],&"seed":[-11.3,.16,3,7.],&"water":[-10.9,.47,3,10.],
	&"harvest":[-10.1,.19,4,8.],&"pollinate":[-11.9,.19,3,8.],&"hybrid":[-10.8,.34,4,10.],
	&"pour":[-11.2,.27,3,7.],&"resin":[-10.4,.19,4,8.],&"mould":[-11.4,.25,3,8.],
	&"light":[-12.6,.19,3,7.],&"inspect":[-14.2,.20,3,8.],&"bloom":[-15.5,.46,2,7.],
	&"gate":[-16.4,2.1,2,6.],&"hinge":[-16.2,1.36,2,5.]
}
const WEST:=Vector3(-15.65,2.48,-.64)
const EAST:=Vector3(14.2,2.42,-3.35)
const SAP:=Vector3(-13.2,1.49,-21.6)
const PUMP:=Vector3(10.78,1.16,-.45)
const HOLLOW:=Vector3(-3.89,-1.16,-19.58)
const LOW:=Vector3(1.6,-1.54,-19.4)
const FIRST:=Vector3(-18.2,1.23,-7.7)
const SECOND:=Vector3(-11.66,1.23,-18.93)
const TREES:=[Vector3(6.95,4.7,6.46),Vector3(-6.5,4.2,7.5),Vector3(5.1,4.6,-3.9),Vector3(-8.5,5.,-4.9),Vector3(-11.4,6.,-20.4),Vector3(12.1,5.7,-23.),Vector3(17.,4.7,6.9)]
var _app:Node
var _level:Node
var _sky:Node
var _fauna:Node3D
var _rng:=RandomNumberGenerator.new()
var _clips:Dictionary={}
var _beds:Dictionary={}
var _spots:Array[AudioStreamPlayer3D]=[]
var _rank:=PackedInt32Array([0,0,0,0])
var _note:=PackedFloat64Array([0.,0.,0.,0.])
var _done:=PackedFloat64Array([0.,0.,0.,0.])
var _next:Dictionary={}
var _timing:=.082
var _voices:=4
var _time:=0.
var _clock:=0.
var _foot:=0
var _window:=0.
var _wing:=.95
var _bird:=2.17
var _bugs:=3.4
var _drip:=1.52
var _weather:=Vector2(.23,.05)
var _light:=.74
var _dusk:=.0
var _shelter:=0.
var _hollow:=0.
var _faucet:=false
var _pouring:=Vector2.ZERO
var _ear:=Vector3.ZERO
var _muted:=true
var _loaded:=false
var _failed:=false
var _peak:=0
var _side:=0
var _events:=0
var _last:=&""
var _last_step:=&""

func install(app,q:int)->void:
	_app=app
	_level=app.level
	_sky=_level.get_node_or_null(^"AmberAtmosphere")
	_fauna=_level.find_child("AmberFauna",true,false) as Node3D
	_rng.seed=91311081
	set_grade(q)
	# Delay decompression until the first active, audible frame. Changing the
	# volume after entry is supported; if the bank is absent Main keeps steps.
	_level.set_meta(&"amber_shoe",Callable(self,"shoe"))

func set_grade(q:int)->void:
	var grade:=clampi(q,0,2)
	_voices=grade+2
	_timing=[.126,.091,.068][grade]
	for i in range(_voices,_spots.size()):_spots[i].stop()

func _read_library()->bool:
	var source:=FileAccess.open(BANK,FileAccess.READ)
	if not source or source.get_length()<46 or source.get_buffer(4).get_string_from_ascii()!="AM11":return false
	var count:=source.get_16()
	var size:=source.get_32()
	var length:=source.get_32()
	if count!=LOOPS.size()+FOLEY.size()+CUES.size() or length!=source.get_length()-46 or size>1500000 or size<32000 or length>size:return false
	var digest:=source.get_buffer(32)
	var compressed:=source.get_buffer(length)
	source.close()
	var check:=HashingContext.new()
	if check.start(HashingContext.HASH_SHA256)!=OK or check.update(compressed)!=OK or check.finish()!=digest:return false
	var raw:=compressed.decompress(size,FileAccess.COMPRESSION_DEFLATE)
	if raw.size()!=size:return false
	var records:Dictionary={}
	var offset:=0
	for i in count:
		if offset+8>size:return false
		var letters:=raw[offset]
		var repeat:=raw[offset+1]
		var rate:=raw.decode_u16(offset+2)
		var amount:=raw.decode_u32(offset+4)
		offset+=8
		if letters<1 or letters>20 or repeat>1 or rate<8000 or rate>22050 or amount<8 or amount>230000 or amount%2 or offset+letters+amount>size:return false
		var key:=StringName(raw.slice(offset,offset+letters).get_string_from_ascii())
		if records.has(key) or bool(repeat)!=(key in LOOPS):return false
		offset+=letters
		var clip:=AudioStreamWAV.new()
		clip.resource_name="Цветочный сад · "+String(key)
		clip.mix_rate=rate
		clip.format=AudioStreamWAV.FORMAT_16_BITS
		clip.data=raw.slice(offset,offset+amount)
		if repeat==1:
			clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
			clip.loop_end=amount>>1
		offset+=amount
		records[key]=clip
	if offset!=size or not records.has_all(LOOPS) or not records.has_all(FOLEY) or not records.has_all(CUES.keys()):return false
	_clips=records
	return true

func _spatial(id:String,pan:float)->AudioStreamPlayer3D:
	var spot:=AudioStreamPlayer3D.new()
	spot.name=id
	spot.max_polyphony=1
	spot.max_db=-8.
	spot.panning_strength=pan
	spot.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
	spot.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
	spot.volume_db=-76.
	add_child(spot)
	return spot

func _open()->bool:
	if _loaded:return true
	if _failed:return false
	var begin:=Time.get_ticks_usec()
	if not _read_library():
		_failed=true
		push_warning("Amber Garden: local bank unavailable, using ordinary footsteps")
		return false
	for key:StringName in LOOPS:
		var track
		if key==&"canopy" or key==&"rain":
			track=AudioStreamPlayer.new()
			track.name=String(key).capitalize()
			track.max_polyphony=1
			track.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
			add_child(track)
		else:track=_spatial(String(key).capitalize(),.64 if key==&"pump" else .45)
		track.stream=_clips[key]
		track.volume_db=-76.
		_beds[key]=track
	for i in 4:_spots.append(_spatial("Orchard"+str(i),.84))
	_loaded=true
	set_meta(&"bank_open_us",Time.get_ticks_usec()-begin)
	return true

func _current()->bool:
	return is_inside_tree() and is_instance_valid(_level) and is_instance_valid(_app) and _app.level==_level and is_instance_valid(_app.cam) and _app.s and int(_app.s.world)==9 and _app.playing and not _app.switching and (_app.ui.page.is_empty() or _app.ui.live_shop_page()) and _app.g.settings.volume>.0001 and not AudioServer.is_bus_mute(0)

func _listen()->bool:
	if not _current() or not _open():return false
	_muted=false
	_ear=_app.cam.global_position
	return true

func _spot(k:StringName,p:Vector3,trim:float,radius:float,pitch:float,rank:int)->bool:
	if not _loaded or _muted or not p.is_finite() or not _clips.has(k):return false
	var d:=_ear.distance_to(p)
	if d>=radius:return false
	var slot:=-1
	var lowest:=rank
	var oldest:=_clock+1.
	for i in _voices:
		# Some Web/audio drivers keep "playing" true until the next mix.
		# Don't let a finished higher-priority voice monopolize its slot.
		if not _spots[i].playing or _clock>=_done[i]:
			slot=i
			break
		if _rank[i]>lowest:continue
		if _rank[i]<lowest or _note[i]<oldest:
			slot=i
			lowest=_rank[i]
			oldest=_note[i]
	if slot<0:return false
	var player:=_spots[slot]
	player.stop()
	player.global_position=p
	player.stream=_clips[k]
	player.volume_db=trim+linear_to_db(maxf(.0004,1.-smoothstep(2.65 if rank>=2 else .8,radius,d)))-(4.4 if rank<2 and _clock<_window else 0.)
	player.pitch_scale=clampf(pitch*_rng.randf_range(.966,1.033),.63,1.39)
	player.play()
	_rank[slot]=rank
	_note[slot]=_clock
	_done[slot]=_clock+player.stream.get_length()/player.pitch_scale+.024
	_last=k
	_events+=1
	return true

func cue(k:StringName,p:Vector3)->void:
	if not CUES.has(k) or _clock<float(_next.get(k,-1.)) or not _listen():return
	var spec:Array=CUES[k]
	if _spot(k,p,float(spec[0]),float(spec[3]),1.,int(spec[2])):
		_next[k]=_clock+float(spec[1])
		if int(spec[2])>=3:_window=_clock+.58

static func _palace(p:Vector3)->bool:
	return p.x>=-21. and p.x<=-10.30 and p.z>=-5.36 and p.z<=3.68 and p.y<6.45

static func floor_kind(p:Vector3,wet:float)->String:
	var deck:float=ROOT.deck(p.x,p.z)
	if is_finite(deck) and absf(p.y-deck)<.76:return "wood"
	if _palace(p):return "stone" if p.y<.46 else "wood"
	if HALL.sheltered(p.x,p.z):return "stone"
	var other:float=HALL.deck(p.x,p.z)
	if is_finite(other) and absf(p.y-other)<.66:return "wood" if absf(p.x-9.375)<1.25 else "stone"
	if p.y<-.42 or wet>.67 and absf(p.x)>2.0 or absf(p.x-9.35)<1.65 and p.z> -7.5 and p.z<7.2:return "mud"
	return "clay"

func shoe()->bool:
	if not _listen() or not _app.active():return false
	_foot=1-_foot
	var offset:=float(_foot)*2.-1.
	var pos:Vector3=_app.player.global_position
	var surface:=floor_kind(pos,_weather.y)
	var sole:Vector3=pos+_app.player.global_basis.x*(.112*offset)+Vector3.UP*.096
	var k:=StringName(surface+str(_foot))
	if _spot(k,sole,-14.5,5.8,1.+.028*offset-.042*_weather.y,1):_last_step=k
	# A footfall refused by a busy pool must not mask a higher priority cue.
	return true

func set_cultivation(data:Dictionary)->void:
	_faucet=bool(data.get("irrigating",false))
	var taps:Variant=data.get("resin")
	if taps is Array:
		for i in 2:
			_pouring[i]=1. if i<taps.size() and taps[i] is Dictionary and str(taps[i].get("phase",""))=="filling" else 0.

func _bed(k:StringName,gain:float,pitch:float,dt:float,p:Vector3=Vector3.ZERO)->void:
	var node=_beds[k]
	var hush:=gain<.003
	if hush and not node.playing:return
	if _clock<_window:gain*=.61
	var volume:=lerpf(db_to_linear(node.volume_db),gain,1.-exp(-dt*(6.3 if hush else 3.64)))
	node.volume_db=linear_to_db(maxf(.00016,volume))
	if hush and volume<.003:
		node.stop()
		node.volume_db=-76.
		return
	if node is AudioStreamPlayer3D:node.global_position=p
	if absf(node.pitch_scale-pitch)>.009:node.pitch_scale=pitch
	if not node.playing:node.play(fposmod(_clock,node.stream.get_length()))

func _mix(dt:float)->void:
	var p:=_ear
	var interior:=_palace(p) or (HALL.sheltered(p.x,p.z) and p.y<4.4)
	var deep:=(1.-smoothstep(1.4,4.7,minf(HOLLOW.distance_to(p),LOW.distance_to(p))))*(1.-smoothstep(-.8,.4,p.y))
	var shelter:=maxf(1. if interior else .0,deep)
	var rain:=smoothstep(.38,.89,_weather.y)
	if is_instance_valid(_sky):
		if "rain" in _sky:rain=clampf(float(_sky.rain),0.,1.)
		if "shelter" in _sky:shelter=maxf(shelter,clampf(float(_sky.shelter),0.,1.))
	_shelter=lerpf(_shelter,shelter,1.-exp(-dt*5.7))
	_hollow=lerpf(_hollow,deep,1.-exp(-dt*5.7))
	var canopy:=1.-smoothstep(2.,11.,minf(absf(p.x-7.),absf(p.x+10.)))
	var wind:=_weather.x
	_bed(&"canopy",(.049+.091*wind+.028*canopy)*(1.-.91*_shelter)*(1.-.29*rain),.812+.285*wind-.089*_shelter,dt)
	_bed(&"rain",.114*rain*(1.-.67*_shelter)*(1.-.71*_hollow),.88+.12*wind-.162*_shelter,dt)
	var source:=Vector3(9.37,.12,clampf(p.z,-7.4,6.82))
	if p.distance_to(LOW)<p.distance_to(source):source=LOW
	_bed(&"channel",.117*(1.-smoothstep(1.41,7.4,p.distance_to(source)))*(1.-.26*_shelter),1.-.244*_hollow+.102*wind,dt,source)
	var room:=WEST if p.x<0 else EAST
	var glass:=smoothstep(-1.,1.,p.x)
	var reach:=1.-smoothstep(3.21,9.3,p.distance_to(room))
	_bed(&"dome",reach*(.041+.071*_shelter+.018*rain),1.04-.18*glass-.04*_dusk,dt,room)
	var sap:=SAP
	var limit:=10.3
	if _pouring.x>.5 and p.distance_squared_to(FIRST)<p.distance_squared_to(sap):
		sap=FIRST
		limit=4.7
	elif _pouring.y>.5 and p.distance_squared_to(SECOND)<p.distance_squared_to(sap):
		sap=SECOND
		limit=5.1
	_bed(&"lacuna",.135*(1.-smoothstep(1.22,limit,p.distance_to(sap))),.847 if sap!=SAP else .94,dt,sap)
	var pump:=.157 if _faucet else .0
	_bed(&"pump",pump*(1.-smoothstep(2.,11.,p.distance_to(PUMP))),1.,dt,PUMP)

func _wildlife()->void:
	if _clock>=_bird:
		_bird=_clock+_rng.randf_range(6.9,14.4)
		if _shelter<.43 and _light>.35 and _dusk<.73 and _weather.y<.61:
			var nearest:Vector3=TREES[0]
			for p:Vector3 in TREES:
				if _ear.distance_squared_to(p)<_ear.distance_squared_to(nearest):nearest=p
			_side=1-_side
			_spot(&"call" if _side==1 else &"reply",nearest,-21.6,14.8,.939+.094*_light,0)
	if _clock>=_bugs:
		_bugs=_clock+_rng.randf_range(5.1,9.5)-2.4*_dusk
		if _shelter<.3 and _weather.y<.56 and absf(_ear.x)>3.2:
			var branch:=_ear+Vector3(_rng.randf_range(-2.,2.),-.83,_rng.randf_range(-2.4,2.4))
			_spot(&"katydid",branch,-25.5+3.1*_dusk,5.2,.91+.11*_light,0)
	if _clock>=_drip:
		_drip=_clock+_rng.randf_range(2.34,6.08)
		if _hollow>.21:
			var cave:=LOW if LOW.distance_to(_ear)<HOLLOW.distance_to(_ear) else HOLLOW
			_spot(&"drip",cave+Vector3(.34,.55,-.81),-14.7,7.5,.884,0)
		elif _shelter>.61 and _weather.y>.43:
			_spot(&"drip",_ear+Vector3(1.08,1.51,-1.2),-21.8,5.8,1.17,0)
	if _clock<_wing or not is_instance_valid(_fauna) or not _fauna.has_method("snapshot"):return
	# Listen to the displayed, moving visitor, not a second insect simulation.
	_wing=_clock+.43
	var choice:=Vector3.INF
	var nearest:=3.76
	var size:=.3
	var record:Dictionary=_fauna.snapshot()
	if bool(record.get("quiet",false)):return
	for pose:Dictionary in record.poses:
		if float(pose.wings)<.41 or pose.zone=="lights":continue
		var p:=_fauna.to_global(pose.position)
		var d:=p.distance_to(_ear)
		if d>=nearest:continue
		nearest=d
		choice=p
		size=pose.scale
	if choice.is_finite() and _spot(&"wings",choice,-17.5,4.25,1.19-.53*size,0):
		_wing=_clock+_rng.randf_range(1.71,3.33)

func advance(dt:float,live:bool)->void:
	if not live or not _listen():
		if not _muted:silence()
		return
	_clock+=dt
	_time+=dt
	if _time<_timing:return
	_mix(_time)
	_wildlife()
	_time=0.
	_peak=maxi(_peak,voices())

func voices()->int:
	var count:=0
	for player in get_children():
		if player.playing:count+=1
	return count

func silence()->void:
	_muted=true
	for player in get_children():
		player.stop()
		player.volume_db=-76.

func _exit_tree()->void:
	if is_instance_valid(_level):
		var route:Variant=_level.get_meta(&"amber_shoe",Callable())
		if route is Callable and route.get_object()==self:_level.remove_meta(&"amber_shoe")
	silence()
	for player in get_children():player.stream=null
	_beds.clear()
	_clips.clear()
	_spots.clear()
	_loaded=false
