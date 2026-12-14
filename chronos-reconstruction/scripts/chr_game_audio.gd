extends Node3D
## The two dry voices live under this visit only, never on a global bus.
## Original mono chimes are first opened on approach, not at pack mount.
const SAMPLES := "res://scripts/chr_game_chimes.bin"
var clips:Array[AudioStreamWAV]=[]
var players:Array[AudioStreamPlayer3D]=[]
var impulses:=0
var heard_tick:=-1
var enabled:=false

func _open()->bool:
	var f:=FileAccess.open(SAMPLES,FileAccess.READ)
	if not f or f.get_buffer(4).get_string_from_ascii()!="CF27":return false
	var hz:=f.get_32()
	var sizes:=[f.get_32(),f.get_32(),f.get_32(),f.get_32()]
	for size:int in sizes:
		var clip:=AudioStreamWAV.new()
		clip.mix_rate=hz
		clip.format=AudioStreamWAV.FORMAT_8_BITS
		clip.stereo=false
		clip.data=f.get_buffer(size)
		clips.append(clip)
	f.close()
	for i in 2:
		var p:=AudioStreamPlayer3D.new()
		p.name="Bench" if i else "Escapement"
		p.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
		p.panning_strength=.72
		p.bus=&"Master"
		p.max_polyphony=1
		p.volume_db=-80.
		add_child(p)
		players.append(p)
	return true

func _audible(a)->bool:
	return (is_instance_valid(a) and a.active() and a.s.world==3
		and float(a.g.settings.volume)>.00001 and not AudioServer.is_bus_mute(0))

func silence()->void:
	if not enabled:return
	for player:AudioStreamPlayer3D in players:
		player.stop()
		player.volume_db=-80.
	enabled=false

func _exit_tree()->void:
	silence()

func strike(app,id:int,p:Vector3,pitch:=1.)->void:
	if not _audible(app):return
	var ear:Vector3=app.cam.global_position
	var gain:=1.-smoothstep(1.7,7.2,ear.distance_to(p))
	if gain<.008 or (clips.is_empty() and not _open()):return
	var voice:=players[0 if id==0 else 1]
	var level:float=[.062,.193,.18,.142][id]
	voice.global_position=p
	voice.volume_db=linear_to_db(level*gain)
	voice.stream=clips[id]
	voice.pitch_scale=pitch
	voice.play()
	enabled=true
	impulses+=1

func tick(app,seat:Vector3,winding:bool)->void:
	if not _audible(app):
		silence()
		return
	var ear:Vector3=app.cam.global_position
	if enabled:
		for voice:AudioStreamPlayer3D in players:
			if voice.playing and voice.global_position.distance_squared_to(ear)>55.: voice.stop()
	var tick_no:=floori(float(app.s.time)*(2. if winding else 1.))
	if tick_no==heard_tick:return
	heard_tick=tick_no
	if ear.distance_squared_to(seat)<33.:
		strike(app,0,seat,(1.09 if tick_no%2==0 else .86)*(.9 if winding else 1.))
