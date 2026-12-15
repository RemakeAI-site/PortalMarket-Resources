extends Node3D
## Waterline — local to a visit, spatial cues anchored to real moving objects.
## No AudioServer effects, listener replacements, autoloads or global changes.
## The existing soundtrack and shoe clock intentionally remain in the game.
const BANK := "res://scripts/sun_sound_bank.bin"
const BEDS := [&"surf",&"wind",&"rain",&"sound"]
const SIGNALS := [&"bite",&"catch",&"escape",&"pearl",&"beacon"]
# Local trim in dB; Master applies the ordinary volume setting exactly once.
const FX := {
	&"cast":-10.,&"splash":-10.,&"bite":-12.,&"tension":-16.,&"reel":-16.,
	&"catch":-12.,&"escape":-14.,&"trap":-14.,&"locker":-12.,&"lift":-13.,
	&"pearl":-13.,&"pack":-12.,&"beacon":-13.
}
const HOLD := Vector3(17.50,1.41,-5.43)
const GROTTO := Vector3(-15.17,.22,-17.83)
const REEF := Vector3(15.9,-.72,-23.2)
const WRECK := Vector3(16.19,-.8,-15.4)
const DECK := Vector3(17.5,1.16,-1.2)
const PORT := Vector3(-11.37,.24,5.04)
const EAST := Vector3(11.71,.24,4.71)
const DRIVE := Vector3(9.44,1.248,3.55)
const CRESTS := [Vector3(-11.,0.,8.47),Vector3(10.6,0.,7.86),Vector3(14.65,0.,-.37),Vector3(16.92,0.,-14.),Vector3(16.5,0.,-23.7),Vector3(-13.38,0.,-11.11),Vector3(-21.68,0.,4.),Vector3(.0,0.,12.93)]
var _app:Node
var _sea:Node3D
var _sky:Node
var _ear:=Vector3.ZERO
var _rng:=RandomNumberGenerator.new()
var _samples:Dictionary={}
var _beds:Dictionary={}
var _signal_voice:AudioStreamPlayer
var _spots:Array[AudioStreamPlayer3D]=[]
var _roles:=PackedInt32Array()
var _taps:=PackedFloat32Array()
var _pooled:=0
var _opened:=false
var _failed:=false
var _muted:=true
var _clock:=0.
var _elapsed:=0.
var _last_step:=0.
var _foot:=1.
var _next:Dictionary={}
var _timber_due:=1.74
var _drip_due:=.65
var _bird_due:=2.48
var _crest_due:=.43
var _thunder_due:=0.
var _cover:=0.
var _squall:=0.
var _deep:=0.
var _cave:=0.
var _hold:=0.
var _air:=0.
var _deck:=0.
var _deaden:=0.
var _dark:=0.
var _tick_rate:=.085
var _crew_ref:Node
var _priority:=0.
var _stats:=0

func install(app, sea:Node3D, sky:Node, controller:Node, tier:int)->void:
	_app=app
	_sea=sea
	_sky=sky
	_crew_ref=controller
	_rng.seed=721116
	_last_step=app.step
	set_grade(tier)
	# This callback lives on the level, not the persistent player or store.
	app.level.set_meta(&"sun_tool_audio",Callable(self,"cue"))

func set_grade(tier:int)->void:
	tier=clampi(tier,0,2)
	_pooled=2+tier
	_tick_rate=[.12,.093,.067][tier]
	for i in range(_pooled,_spots.size()):
		_spots[i].stop()
		_roles[i]=0

func _load_bank()->bool:
	var stream:=FileAccess.open(BANK,FileAccess.READ)
	if not stream or stream.get_buffer(4).get_string_from_ascii()!="SH11":return false
	var total:=stream.get_16()
	if total!=28:return false
	var samples:Dictionary={}
	for i in total:
		var n:=stream.get_8()
		var looped:=stream.get_8()
		var hz:=stream.get_16()
		var bytes:=stream.get_32()
		if n<1 or n>16 or hz<8000 or hz>24000 or bytes<2 or bytes>300000 or bytes%2!=0 or looped>1:return false
		if stream.get_position()+n+bytes>stream.get_length():return false
		var key:=StringName(stream.get_buffer(n).get_string_from_ascii())
		if samples.has(key) or bool(looped)!=(key in BEDS):return false
		var sample:=AudioStreamWAV.new()
		sample.resource_name="Waterline / "+String(key)
		sample.format=AudioStreamWAV.FORMAT_16_BITS
		sample.mix_rate=hz
		sample.data=stream.get_buffer(bytes)
		if looped:
			sample.loop_mode=AudioStreamWAV.LOOP_FORWARD
			sample.loop_end=bytes>>1
		samples[key]=sample
	if stream.get_position()!=stream.get_length() or not samples.has_all(BEDS) or not samples.has_all(FX.keys()):return false
	stream.close()
	_samples=samples
	return true

func _enable()->bool:
	if _opened:return true
	if _failed:return false
	if not _load_bank():
		_failed=true
		push_error("Sunken Harbor: unreadable Waterline sound bank")
		return false
	for key:StringName in BEDS:
		var bed:=AudioStreamPlayer.new()
		bed.name=String(key).capitalize()
		bed.stream=_samples[key]
		bed.max_polyphony=1
		bed.volume_db=-72.
		add_child(bed)
		_beds[key]=bed
	_signal_voice=AudioStreamPlayer.new()
	_signal_voice.name="TackleBell"
	_signal_voice.max_polyphony=1
	add_child(_signal_voice)
	for i in 4:
		var source:=AudioStreamPlayer3D.new()
		source.name="Sounding"+str(i+1)
		# Direction from the real position. Manual falloff below prevents
		# a close-up camera moving inside a prop from boosting its level.
		source.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
		source.max_db=-8.
		source.panning_strength=.87
		source.max_polyphony=1
		add_child(source)
		_spots.append(source)
		_roles.append(0)
		_taps.append(0.)
	_opened=true
	return true

func _running()->bool:
	return is_inside_tree() and is_instance_valid(_app) and is_instance_valid(_app.cam) and _app.playing and not _app.switching and int(_app.s.world)==7 and (_app.ui.page=="" or _app.ui.page=="sunken" or _app.ui.live_shop_page()) and _app.g.settings.volume>.0001 and not AudioServer.is_bus_mute(0)

# A world event, not a UI button sound. Credits and state changes are entirely
# owned by SunkenFishingActivity. A pluck cannot steal the actual bite bell.
func cue(event:String,at:Vector3=Vector3.INF,intensity:float=1.)->void:
	var k:=StringName(event)
	if k==&"strain":k=&"tension"
	if k==&"lose":k=&"escape"
	if not FX.has(k) or not is_finite(intensity) or not _running() or not _enable():return
	if _clock<float(_next.get(k,-1.)):return
	_muted=false
	_ear=_app.cam.global_position
	var amount:=clampf(intensity,0.,1.)
	var duration:=.073
	if k==&"reel":duration=.162
	if k==&"tension":duration=.248
	if k in SIGNALS:duration=.34
	if k in [&"lift",&"trap",&"locker"]:duration=.44
	_next[k]=_clock+duration
	var trim:=float(FX[k])-4.*(1.-amount)
	if k in SIGNALS:
		_priority=_clock+.58
		_signal_voice.stop()
		_signal_voice.stream=_samples[k]
		_signal_voice.pitch_scale=.985+.03*amount
		_signal_voice.volume_db=trim
		_signal_voice.play()
		_stats+=1
	else:
		var pitch:=.95+.12*amount
		if k==&"tension":pitch=.78+.48*amount
		if k==&"reel":pitch=.88+.28*amount
		_hit(k,at if at.is_finite() else _ear,trim,25.,pitch,2 if k in [&"tension",&"reel"] else 3)

func _hit(k:StringName,source:Vector3,db:float,reach:float,pitch:=1.,value:=1)->void:
	if not _opened or _muted or not _samples.has(k) or not source.is_finite():return
	var d:=source.distance_to(_ear)
	if d>=reach:return
	var vacant:=-1
	var least:=value
	var oldest:=_clock+1.
	for i in _pooled:
		if not _spots[i].playing:
			vacant=i
			break
		if _roles[i]>least:continue
		if _roles[i]<least or _taps[i]<oldest:
			vacant=i
			least=_roles[i]
			oldest=_taps[i]
	if vacant<0:return
	# Reveal lateral event beyond the eye, never a global bus/pan override.
	var channel:=_spots[vacant]
	channel.stop()
	channel.global_position=source
	channel.stream=_samples[k]
	var far:=smoothstep(2.5 if value>=2 else 1.,reach,d)
	channel.volume_db=db+linear_to_db(maxf(.002,1.-far))-(3. if _clock<_priority and value<3 else 0.)
	channel.pitch_scale=clampf(pitch*_rng.randf_range(.958,1.044),.52,1.49)
	channel.play()
	_taps[vacant]=_clock
	_roles[vacant]=value
	_stats+=1

func _layer(k:StringName,db:float,pitch:float,dt:float)->void:
	var player:=_beds[k] as AudioStreamPlayer
	if _clock<_priority:db-=3.2
	var quiet:=db< -47.
	if quiet and not player.playing:return
	if quiet:db=-72.
	# Linear gain smoothing keeps ramps predictable below -30 dB.
	var mix:=lerpf(db_to_linear(player.volume_db),db_to_linear(db),1.-exp(-dt*(6.1 if quiet else 3.7)))
	player.volume_db=linear_to_db(maxf(.0002,mix))
	if quiet and player.volume_db< -52.:
		player.stop()
		return
	if absf(player.pitch_scale-pitch)>.006:player.pitch_scale=pitch
	if not player.playing:player.play(fposmod(_clock,player.stream.get_length()))

static func _box(p:Vector3,x:float,z:float,rx:float,rz:float,width:float)->float:
	return 1.-smoothstep(-width,width,maxf(absf(p.x-x)-rx,absf(p.z-z)-rz))

func _mix(dt:float)->void:
	var p:=_ear
	var wind:=float(_sea.wind) if _sea else .28
	var gale:=float(_sea.storm) if _sea else 0.
	var night:=0.
	var rain:=0.
	var cover:=0.
	if is_instance_valid(_sky):
		wind=float(_sky.wind)
		gale=float(_sky.storm)
		rain=float(_sky.rain)
		night=float(_sky.night)
		cover=float(_sky.shelter)
	else:rain=gale*.87
	_air=clampf(wind,0.,1.)
	_squall=clampf(gale,0.,1.)
	_dark=clampf(night,0.,1.)
	var y:=float(_sea.water_height(p.x,p.z)) if _sea else -.418
	var deck_a:=_box(p,-11.06,5.24,2.64,2.15,.6)
	var deck_b:=_box(p,11.24,4.63,2.55,1.61,.65)
	_deck=maxf(deck_a,deck_b)
	# The aft companionway, safe grottos, covered market and lantern rooms
	# damp the exposed-coast bed without muting informational fishing cues.
	_hold=_box(p,17.50,-4.405,.89,2.095,.27)*(1.-smoothstep(3.04,3.62,p.y))
	_cave=_box(p,-15.,-17.60,2.,1.80,.70)*(1.-smoothstep(2.9,4.67,p.y))
	var room:=maxf(_box(p,-7.67,-6.27,2.63,2.06,.61),_box(p,7.61,-5.65,2.44,1.88,.61))
	room=maxf(room,_box(p,0.,-27.76,2.64,1.61,.44))*(1.-smoothstep(2.97,3.47,p.y))
	var tower:=(1.-smoothstep(1.46,2.18,Vector2(p.x+17.75,p.z+.85).length()))*(1.-smoothstep(10.45,11.85,p.y))
	_cover=clampf(maxf(maxf(cover,room),maxf(tower,maxf(_hold,_cave))),0.,1.)
	_deep=1.-smoothstep(-.145,.052,p.y-y)
	_deaden=clampf(_cover*.63+_hold*.28+_cave*.19+_deep,0.,1.)
	var horizon:=smoothstep(6.75,13.1,p.y)
	var sea_gain:=-20.3+_deck*1.6+4.4*_squall+1.4*smoothstep(-.39,-.10,y)-_deaden*15.4-_deep*22.-horizon*4.8
	var wind_gain:=-30.+10.9*_air+2.8*horizon-_deaden*25.2-23.*_deep
	var depth_level:=maxf(_deep,maxf(_hold*.57,_cave*.8))
	_layer(&"surf",sea_gain,.948+.067*_air-.13*_deaden+.084*_squall,dt)
	_layer(&"wind",wind_gain,.89+.20*_air+.09*_squall,dt)
	_layer(&"rain",-60. if rain<.019 else -19.1+linear_to_db(clampf(rain,.01,1.))-_deaden*12.-25.*_deep,.937+.11*_squall-.21*_deaden,dt)
	_layer(&"sound",-60. if depth_level<.045 else -18.8+linear_to_db(depth_level),.94-.19*_hold+.054*_cave,dt)

func _punctuate()->void:
	var p:=_ear
	var wet:=maxf(_cave,_deep)
	# Prop sounds are gated both by real position and time. Never start a
	# second blanket sea or a flock of simultaneous sample players.
	if _clock>=_timber_due:
		_timber_due=_clock+_rng.randf_range(3.12,6.75)-1.05*_squall
		var berth:=PORT if p.x<0. else EAST
		if p.distance_squared_to(HOLD)<29.5:
			_hit(&"hull",HOLD+Vector3(_rng.randf_range(-.85,.85),-.41,.52),-16.+2.*_hold,11.,.90+_air*.16)
		elif p.distance_squared_to(DECK)<40.:
			_hit(&"rope" if _rng.randf()>.3 else &"hull",DECK+Vector3(.65,1.44,.15),-17.,12.,.87+.23*_air)
		elif p.distance_squared_to(berth)<85.:
			var sheet:=_rng.randf()>.64
			_hit(&"rope" if sheet else &"dock",berth+Vector3(_rng.randf_range(-2.,2.),1.64 if sheet else -.25,-.72),-16.+2.*_squall,11.,.89+.17*_air)
	elif _clock>=_drip_due and (wet>.08 or p.distance_squared_to(REEF)<30. or p.distance_squared_to(WRECK)<23.):
		_drip_due=_clock+_rng.randf_range(2.63,5.81)
		if _deep>.36:_hit(&"bubble",p+Vector3(.54,-.45,-.13),-17.,5.,.78)
		elif _cave>.12:_hit(&"drip",GROTTO+Vector3(_rng.randf_range(-.8,.8),.41,-.27),-15.,7.6)
		else:_hit(&"bubble",REEF if p.z< -19. else WRECK,-19.,7.4)
	if _clock>=_bird_due and _dark<.51 and _deaden<.42 and _squall<.37:
		_bird_due=_clock+_rng.randf_range(8.72,15.28)
		var wing:Vector3=_crew_ref.nearest_gull(_ear)
		if wing.is_finite():_hit(&"gull" if _rng.randf()<.6 else &"tern",wing,-16.-_deaden*12.,27.,.88+_rng.randf()*.17)
	if _clock>=_crest_due and _deaden<.51:
		_crest_due=_clock+.32
		var nearest:=INF
		var pos:Vector3=CRESTS[0]
		for point:Vector3 in CRESTS:
			var dist:=point.distance_squared_to(_ear)
			if dist<nearest:
				nearest=dist
				pos=point
		if nearest<118. and _sea:
			var crest:=float(_sea.water_height(pos.x,pos.z))-float(_sea.tide)
			if crest>.004-.004*_squall:
				_crest_due=_clock+_rng.randf_range(2.54,5.48)-_squall*1.02
				pos.y=float(_sea.tide)
				_hit(&"crest",pos,-18.5+3.*_squall,12.,.96+_squall*.11)
	if _squall>.46 and _clock>=_thunder_due:
		_thunder_due=_clock+_rng.randf_range(9.1,15.)
		_hit(&"squall",Vector3(-24.,13.,-33.),-15.-_deaden*12.,96.,.84+_squall*.19)

func crane(phase:int)->void:
	if not _running() or not _opened or _muted:return
	if phase==1 or phase==3:_hit(&"lift",DRIVE,-20.,10.1,.82 if phase==3 else 1.12)
	else:_hit(&"trap",Vector3(8.03,2.41,2.79),-20.,9.7,.79)

func _shoe()->void:
	var step:float=_app.step
	if _last_step>.66 and step<_last_step and _app.ui.page=="":
		_foot=-_foot
		var foot:Vector3=_app.player.global_position+Vector3.UP*.11+_app.player.global_basis.x*.115*_foot
		if _sea and foot.y<float(_sea.water_height(foot.x,foot.z))+.079:
			_hit(&"wade",foot,-15.,4.,1.+_foot*.067)
		elif _deck>.41 or _hold>.34 or foot.distance_squared_to(DECK)<7. or _box(foot,12.47,1.71,1.,1.81,.24)>.51:
			_hit(&"plank",foot,-19.8,5.,.97+.077*_foot)
	_last_step=step

func advance(dt:float,live:bool)->void:
	if not live or not _running():
		if not _muted:silence()
		return
	if not _enable():return
	_muted=false
	_clock+=dt
	_ear=_app.cam.global_position
	_shoe()
	_elapsed+=dt
	if _elapsed<_tick_rate:return
	_mix(_elapsed)
	_punctuate()
	_elapsed=0.

func silence()->void:
	_muted=true
	for channel in _spots:channel.stop()
	if _signal_voice:_signal_voice.stop()
	for bed:AudioStreamPlayer in _beds.values():
		bed.stop()
		bed.volume_db=-72.

func _exit_tree()->void:
	silence()
	for channel in get_children():
		if channel is AudioStreamPlayer or channel is AudioStreamPlayer3D:channel.stream=null
	_spots.clear()
	_beds.clear()
	_samples.clear()
	_opened=false
