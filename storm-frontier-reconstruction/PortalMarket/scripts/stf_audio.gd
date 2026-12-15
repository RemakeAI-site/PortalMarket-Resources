extends Node3D
## Ridgeline • a room-aware mix for the level only. The player's master bus,
## music, UI, listener, game clock, inventory and existing portal cue stay put.
## A single scheduler consumes both scene-authored events and weather; no
## timers, Tweens or callback owners are installed on the persistent player.
const BANK := "res://scripts/stf_sound_bank.bin"
const BEDS := [&"wind",&"rain",&"eaves",&"coil"]
const NATURAL := [&"crack",&"roll",&"closed",&"grit0",&"grit1",&"plate0",&"plate1",&"truss0",&"truss1",&"ratchet",&"gate",&"drip",&"transfer"]
# Trim, minimum spacing, priority. Higher priority cannot be stolen by steps.
const FX := {
	&"forecast":[-11.3,.24,3],&"prepare":[-10.7,.16,3],&"arm":[-10.4,.33,3],
	&"balance":[-13.2,.085,2],&"correct":[-13.8,.22,3],&"stable":[-10.5,.24,4],
	&"dock":[-11.7,.28,3],&"seal":[-12.8,.133,3],&"ready":[-10.4,.47,5],
	&"claim":[-10.6,.33,5],&"scan":[-11.2,.25,3],&"repair":[-11.7,.32,3],
	&"mineral":[-11.3,.21,4]
}
const WEST := preload("res://scripts/stf_architecture.gd")
const PATHS := preload("res://scripts/stf_paths.gd")
const HAUL := Vector3(-2.575,1.65,.6)
const HOME := Vector3(0.,1.61,11.55)
const CAVE := Vector3(15.15,1.78,-21.5)
const ANNEX := Vector3(9.58,1.72,-8.59)
const HUB := Vector3(0.,2.16,-19.4)
const RELAY := Vector3(-8.90,1.56,-6.96)
var _app:Node
var _level:Node
var _sky:Node
var _cradle:Node
var _wind:=.28
var _rain:=0.
var _cover:=0.
var _deep:=0.
var _sheets:=0.
var _kind:="idle"
var _potential:=0.
var _route:=-1
var _ear:=Vector3.ZERO
var _rng:=RandomNumberGenerator.new()
var _clips:Dictionary={}
var _layers:Dictionary={}
var _near:Array[AudioStreamPlayer3D]=[]
var _owners:=PackedInt32Array()
var _onsets:=PackedFloat64Array()
var _roll:AudioStreamPlayer3D
var _coil:AudioStreamPlayer3D
var _senders:Array[Vector3]=[]
var _receipts:Array[Dictionary]=[]
var _busy:=0.
var _clock:=0.
var _interval:=.077
var _step_min:=0.
var _limit:=3
var _foot:=0
var _muted:=true
var _failed:=false
var _started:=false
var _next:=0.
var _sway:=1.52
var _leak:=.73
var _handling:=false
var _stamps:Dictionary={}
var _cover_source:=false
var _peak:=0
var _events:=0
var _fired:=0
var _last_hit:=&""
var _last_shoe:=&""
var _thunder:=&""
var _last_delay:=0.

func install(app,q:int)->void:
	_app=app
	_level=app.level
	_rng.seed=8120911
	_sky=_level.get_node_or_null("StormAtmosphere")
	_cover_source=is_instance_valid(_sky) and "shelter" in _sky
	_cradle=_level.find_child("StormPaths",true,false)
	for suffix:String in ["A","B"]:
		var seat:=_level.find_child("StormCollector"+suffix,true,false) as Node3D
		_senders.append(seat.global_position+Vector3.UP*1.63 if seat else Vector3.INF)
	set_grade(q)
	# If muted, do not decode a bank just to suppress all its voices.
	if _audible():_open()

func set_grade(q:int)->void:
	q=clampi(q,0,2)
	_limit=q+2
	_interval=[.127,.096,.069][q]
	for i in range(_limit,_near.size()):
		_near[i].stop()
		_owners[i]=0

func _read_bank()->bool:
	var file:=FileAccess.open(BANK,FileAccess.READ)
	if not file or file.get_length()<14 or file.get_buffer(4).get_string_from_ascii()!="RL11":return false
	var count:=file.get_16()
	var size:=file.get_32()
	var length:=file.get_32()
	if count!=BEDS.size()+NATURAL.size()+FX.size() or size>1800000 or size<32000 or length!=file.get_length()-14 or length>size:return false
	var raw:=file.get_buffer(length).decompress(size,FileAccess.COMPRESSION_DEFLATE)
	file.close()
	if raw.size()!=size:return false
	var rack:Dictionary={}
	var offset:=0
	for i in count:
		if offset+8>size:return false
		var letters:=raw[offset]
		var repeat:=raw[offset+1]
		var hz:=raw.decode_u16(offset+2)
		var amount:=raw.decode_u32(offset+4)
		offset+=8
		if letters<1 or letters>20 or repeat>1 or hz<8000 or hz>24000 or amount<2 or amount>260000 or amount%2 or offset+letters+amount>size:return false
		var key:=StringName(raw.slice(offset,offset+letters).get_string_from_ascii())
		if rack.has(key) or bool(repeat)!=(key in BEDS):return false
		offset+=letters
		var clip:=AudioStreamWAV.new()
		clip.resource_name="Горный гребень / "+String(key)
		clip.format=AudioStreamWAV.FORMAT_16_BITS
		clip.mix_rate=hz
		clip.data=raw.slice(offset,offset+amount)
		if repeat==1:
			clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
			clip.loop_end=amount>>1
		offset+=amount
		rack[key]=clip
	if offset!=size or not rack.has_all(BEDS) or not rack.has_all(NATURAL) or not rack.has_all(FX.keys()):return false
	_clips=rack
	return true

func _spatial(title:String,pan:float)->AudioStreamPlayer3D:
	var spot:=AudioStreamPlayer3D.new()
	spot.name=title
	spot.max_polyphony=1
	spot.max_db=-7.
	spot.panning_strength=pan
	# Waveforms are gain-staged for proximity. The manual curve below
	# avoids a large gain spike when the player leans into the instrument.
	spot.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
	spot.volume_db=-72.
	add_child(spot)
	return spot

func _open()->bool:
	if _started:return true
	if _failed:return false
	var began:=Time.get_ticks_usec()
	if not _read_bank():
		# Keep Main's ordinary shoe clock and the complete gameplay loop.
		_failed=true
		push_warning("Storm Frontier: Ridgeline bank unavailable; retaining standard footsteps")
		return false
	for key:StringName in BEDS:
		if key==&"coil":
			_coil=_spatial("ChargingDrum",.73)
			_coil.stream=_clips[key]
			_layers[key]=_coil
			continue
		var bed:=AudioStreamPlayer.new()
		bed.name=String(key).capitalize()
		bed.stream=_clips[key]
		bed.max_polyphony=1
		bed.volume_db=-72.
		add_child(bed)
		_layers[key]=bed
	_roll=_spatial("EchoFromTheRidge",.63)
	for i in 4:
		_near.append(_spatial("Local"+str(i),.84))
		_owners.append(0)
		_onsets.append(0.)
	_started=true
	_level.set_meta(&"storm_shoe",Callable(self,"shoe"))
	_level.set_meta(&"storm_tool_audio",Callable(self,"cue"))
	set_meta(&"bank_open_us",Time.get_ticks_usec()-began)
	return true

func _audible()->bool:
	return is_instance_valid(_app) and _app.g.settings.volume>.0001 and not AudioServer.is_bus_mute(0)

func _running()->bool:
	return is_inside_tree() and is_instance_valid(_app) and _app.level==_level and is_instance_valid(_app.cam) and _app.playing and not _app.switching and int(_app.s.world)==8 and (_app.ui.page.is_empty() or _app.ui.page=="storm" or _app.ui.live_shop_page()) and _audible()

func weather(wind:float,rain:float)->void:
	if is_finite(wind):_wind=clampf(wind,0.,1.)
	if is_finite(rain):_rain=clampf(rain,0.,1.)

func grid(snapshot:Dictionary)->void:
	_kind=str(snapshot.get("phase","idle"))
	_route=clampi(int(snapshot.get("channel",-1)),-1,1)
	var raw:=float(snapshot.get("load",0.))
	_potential=clampf(raw,0.,1.) if is_finite(raw) else 0.

func _launch()->bool:
	if not _running() or not _open():return false
	_ear=_app.cam.global_position
	_muted=false
	return true

# storm09 alone decides if there is a sky event. There is deliberately no
# timer generating thunder on its own. Delays are theatrical, not physical.
func strike(where:Vector3,power:float,captured:bool)->void:
	if not where.is_finite() or not is_finite(power) or not _launch():return
	var distance:=_ear.distance_to(where)
	var remote:=smoothstep(8.,85.,distance)
	var lag:=(.045+.109*remote) if captured else (.098+1.07*remote)
	if _receipts.size()>=2:
		if not captured:return
		_receipts.pop_front()
	_receipts.append({"at":where,"time":_clock+lag,"power":clampf(power,0.,1.),"capture":captured,"range":distance,"delay":lag})
	if captured:
		var sleeve:=_senders[_route] if _route>=0 else where
		_spot(&"transfer",sleeve if sleeve.is_finite() else where,-13.6,22.,1. if _route==0 else .86,3)

func _echo()->void:
	if _receipts.is_empty():return
	var chosen:=-1
	for i in _receipts.size():
		if float(_receipts[i].time)>_clock:continue
		chosen=i
		if _receipts[i].capture:break
	if chosen<0:return
	var wave:Dictionary=_receipts.pop_at(chosen)
	# A background rumble can never steal a capture tail.
	if not wave.capture and _roll.playing and _clock<_step_min:return
	var quiet:=clampf(_cover,0.,1.)
	var far:=smoothstep(14.,73.,float(wave.range))
	var close:bool=wave.capture or float(wave.range)<21.
	var k:=&"closed" if quiet>.57 else (&"crack" if close else &"roll")
	_roll.stop()
	_roll.stream=_clips[k]
	_roll.global_position=wave.at
	_roll.volume_db=(-10.8 if close else -13.1)-5.9*far-quiet*8.5-(1.-float(wave.power))*4.3
	_roll.pitch_scale=_rng.randf_range(.913,1.06)-.053*far
	_roll.play()
	_step_min=_clock+(1.35 if wave.capture else .48)
	_fired+=1
	_thunder=k
	_last_delay=wave.delay

func cue(event:String,at:Vector3=Vector3.INF,amount:float=1.)->void:
	var k:=StringName(event)
	if not FX.has(k) or not is_finite(amount) or not _launch():return
	if _clock<float(_stamps.get(k,-1.)):return
	var spec:Array=FX[k]
	var force:=clampf(amount,0.,1.)
	var priority:=int(spec[2])
	var pitch:=.979+.042*force
	if k==&"balance":pitch=.77+.49*force
	elif k==&"seal":pitch=.86+.28*force
	var spot:=at if at.is_finite() else _ear+Vector3.FORWARD*.3
	if _spot(k,spot,float(spec[0])-2.85*(1.-force),26.,pitch,priority):
		_stamps[k]=_clock+float(spec[1])
		if priority>=3:_busy=_clock+(.62 if priority>=4 else .34)

func _spot(k:StringName,p:Vector3,trim:float,radius:float,pitch:float,rank:int)->bool:
	if _muted or not _started or not p.is_finite() or not _clips.has(k):return false
	var d:=_ear.distance_to(p)
	if d>=radius:return false
	var slot:=-1
	var least:=rank
	var last_cut:=_clock+1.
	for i in _limit:
		if not _near[i].playing:
			slot=i
			break
		if _owners[i]>least:continue
		if _owners[i]<least or _onsets[i]<last_cut:
			slot=i
			least=_owners[i]
			last_cut=_onsets[i]
	if slot<0:return false
	var player:=_near[slot]
	player.stop()
	player.stream=_clips[k]
	player.global_position=p
	player.volume_db=trim+linear_to_db(maxf(.0004,1.-smoothstep(2.61 if rank>1 else .78,radius,d)))-(3.1 if rank<2 and _clock<_busy else 0.)
	player.pitch_scale=clampf(pitch*_rng.randf_range(.971,1.027),.62,1.43)
	player.play()
	_owners[slot]=rank
	_onsets[slot]=_clock
	_events+=1
	_last_hit=k
	return true

static func _metal(p:Vector3)->bool:
	if PATHS.deck_y(p.x,p.z)>-10. or WEST.deck_y(p.x,p.z)>-10.:return true
	if p.x>7.44 and p.x<11.445 and p.z> -9.025 and p.z< -3.985:return true
	if absf(p.x)<5.48 and p.z> -24.91 and p.z< -15.19:return true
	return absf(p.x)<1.17 and absf(p.z-11.55)<.34

func shoe()->void:
	if not _launch() or not _app.ui.page.is_empty():return
	_foot=1-_foot
	var offset:=float(_foot)*2.-1.
	var pos:Vector3=_app.player.global_position
	var plate:=_metal(pos)
	var place:Vector3=pos+_app.player.global_basis.x*(.112*offset)+Vector3.UP*.096
	var k:=StringName(("plate" if plate else "grit")+str(_foot))
	if _spot(k,place,-14.8 if plate else -14.2,5.7,1.+.037*offset-.036*_rain,1):_last_shoe=k

func _mix_layer(k:StringName,db:float,pitch:float,dt:float)->void:
	var player=_layers[k]
	if _clock<_busy:db-=3.9
	var hush:=db< -48.
	if hush and not player.playing:return
	var gain:=lerpf(db_to_linear(player.volume_db),db_to_linear(-75. if hush else db),1.-exp(-dt*(6.8 if hush else 3.9)))
	player.volume_db=linear_to_db(maxf(.0002,gain))
	if hush and player.volume_db< -52.:
		player.stop()
		return
	if absf(player.pitch_scale-pitch)>.009:player.pitch_scale=pitch
	if not player.playing:player.play(fposmod(_clock,player.stream.get_length()))

func _mix(dt:float)->void:
	var p:=_ear
	var dwelling:=WEST.sheltered(p.x,p.z) and p.y<4.4
	var room:=p.x>7.43 and p.x<11.44 and p.z> -9.03 and p.z< -3.98 and p.y<3.12
	var vault:=absf(p.x)<5.47 and p.z> -24.9 and p.z< -15.18 and p.y<5.
	_deep=1.-smoothstep(2.5,5.1,p.distance_to(CAVE))
	var interior:=1. if room or dwelling or vault else _deep
	if _cover_source and is_instance_valid(_sky):interior=maxf(interior,clampf(float(_sky.shelter),0.,1.))
	_cover=lerpf(_cover,interior,1.-exp(-dt*5.5))
	var sheet:=1. if _metal(p) else .0
	if _deep>.3:sheet=0.
	_sheets=lerpf(_sheets,sheet,1.-exp(-dt*5.1))
	var roar:=smoothstep(-2.,4.,p.y)+.8*(1.-smoothstep(1.,4.7,absf(p.z)))*(1.-smoothstep(1.,7.,absf(p.x)))
	_mix_layer(&"wind",-30.4+10.3*_wind+1.37*roar-23.*_cover,.874+.236*_wind-.11*_cover,dt)
	var rain_db:=linear_to_db(maxf(.0001,_rain))
	_mix_layer(&"rain",-19.7+rain_db-17.*_cover-1.6*_sheets,.951+.068*_wind-.189*_cover,dt)
	_mix_layer(&"eaves",-21.4+rain_db+linear_to_db(maxf(.0001,_sheets))-7.35*_cover-17.*_deep,1.042-.197*_cover,dt)
	var motive:=0.
	match _kind:
		"forecast","prepare":motive=.19
		"armed":motive=.48
		"capture":motive=.99
		"stabilize":motive=.61
		"condense":motive=.87
		"ready":motive=.23
	var emitter:=ANNEX
	var best:=p.distance_squared_to(emitter)
	for pos:Vector3 in [RELAY,HUB,_senders[_route] if _route>=0 else Vector3.INF]:
		if not pos.is_finite():continue
		var d:=p.distance_squared_to(pos)
		if d<best:
			best=d
			emitter=pos
	# A silent cross-over when the visitor is between remote rooms, not
	# one permanent loud drone or a separate player for each tower.
	if _coil.global_position!=emitter:_coil.global_position=emitter
	var strength:=(1.-smoothstep(1.15,5.34,sqrt(best)))*motive
	_mix_layer(&"coil",-20.6+linear_to_db(maxf(.0001,strength)),.806+.224*_potential+.167*motive,dt)

func _local()->void:
	var p:=_ear
	if _clock>=_sway and _wind>.27 and absf(p.z)<6. and absf(p.x)<5.2:
		_sway=_clock+_rng.randf_range(3.84,7.88)-1.4*_wind
		var top:=Vector3(-1.68 if _rng.randi()%2==0 else 1.68,2.77,2.75 if p.z>=0. else -2.75)
		_spot(&"truss0" if _rng.randi()%2==0 else &"truss1",top,-19.8+3.3*_wind,9.3,.86+.22*_wind,1)
	if _clock>=_leak and (_deep>.27 or _rain>.31 and _sheets>.45):
		_leak=_clock+_rng.randf_range(2.56,6.14)
		var damp:=CAVE if _deep>.27 else p+Vector3(_rng.randf_range(-1.68,1.68),.94,-1.54)
		_spot(&"drip",damp,-17.5 if _deep>.27 else -22.7,6.3,1.-.185*_deep,1)
	var moving:bool=is_instance_valid(_cradle) and _cradle.is_processing()
	if moving!=_handling:
		_handling=moving
		_spot(&"ratchet",HAUL,-16.2,10.,1.07 if moving else .79,1)

func gate()->void:
	if _launch():_spot(&"gate",HOME,-15.8,5.35,1.,2)

func advance(dt:float,live:bool)->void:
	if not live or not _running():
		if not _muted:silence()
		return
	if not _open():return
	_muted=false
	_ear=_app.cam.global_position
	_clock+=dt
	_echo()
	_next+=dt
	if _next<_interval:return
	_mix(_next)
	_local()
	_next=0.
	_peak=maxi(_peak,voices())

func voices()->int:
	var total:=0
	for node in get_children():
		if node.playing:total+=1
	return total

func silence()->void:
	_muted=true
	_receipts.clear()
	for node in get_children():
		node.stop()
		node.volume_db=-72.

func _exit_tree()->void:
	# The parent may already hold a *different* level at this point.
	if is_instance_valid(_level):
		for key:StringName in [&"storm_tool_audio",&"storm_shoe"]:
			var route:Variant=_level.get_meta(key,Callable())
			if route is Callable and route.get_object()==self:_level.remove_meta(key)
	silence()
	for player in get_children():player.stream=null
	_layers.clear()
	_clips.clear()
	_near.clear()
	_started=false
