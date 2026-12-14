extends Node3D
## A small, bounded local mix. The game's master bus already owns the gain.
## Panning uses the listener transform; distance uses metres, never screen size.
const PCM := "res://scripts/cub_game_voices.bin"
const FAN := Vector3(-7.659,5.043,-23.884)
const WINCH := Vector3(19.8,3.8,2.1)
const HEART := Vector3(-20.1,.72,.5)
const PAN := Vector3(15.90,.82,4.0)
var clips:Array[AudioStreamWAV]=[]
var players:Array[AudioStreamPlayer3D]=[]
var audible:=false
var fast:=false
var clock:=0.
var ring_at:=6.79
var gain:=0.
var device_seat:=Vector3.ZERO
var impulses:=0

func open() -> bool:
	var f:=FileAccess.open(PCM,FileAccess.READ)
	if not f or f.get_buffer(4).get_string_from_ascii()!="GAV1":return false
	var hz:=f.get_32()
	var n:=[f.get_32(),f.get_32(),f.get_32(),f.get_32(),f.get_32()]
	for i in 5:
		var snd:=AudioStreamWAV.new()
		snd.mix_rate=hz
		snd.format=AudioStreamWAV.FORMAT_8_BITS
		snd.stereo=false
		snd.data=f.get_buffer(n[i])
		if not i:
			snd.loop_end=n[i]
			snd.loop_mode=AudioStreamWAV.LOOP_FORWARD
		clips.append(snd)
	f.close()
	for i in 3:
		var player:=AudioStreamPlayer3D.new()
		player.name=["Bearings","Resonance","OreChute"][i]
		player.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
		player.panning_strength=.72
		player.volume_db=-80.
		player.max_polyphony=1
		player.bus=&"Master"
		add_child(player)
		players.append(player)
	players[0].stream=clips[0]
	return true

func audible_now(app) -> bool:
	return (is_instance_valid(app) and app.playing and not app.switching and app.s.world==2
			and float(app.g.settings.volume)>.00001 and (app.ui.page.is_empty() or app.ui.live_shop_page())
			and not AudioServer.is_bus_mute(0))

func silence() -> void:
	if not audible:return
	for player:AudioStreamPlayer3D in players:
		player.stop()
		player.volume_db=-80.
	audible=false
	gain=0.

func _exit_tree() -> void:
	silence()

func tick(app,dt:float) -> void:
	if not audible_now(app):
		silence()
		return
	if clips.is_empty() and not open():return
	audible=true
	var eye:Vector3=app.cam.global_position
	var fan:=eye.distance_to(FAN)
	var winch:=eye.distance_to(WINCH)
	var nearest:=FAN if fan<winch else WINCH
	var amount:=1.-smoothstep(3.,16.8 if not fast else 12.4,minf(fan,winch))
	clock+=dt
	var volume:=amount*(.123+.007*sin(clock*1.14))
	gain=lerpf(gain,volume,1.-exp(-dt*7.))
	var motor:=players[0]
	if gain<.00075:
		if motor.playing:motor.stop()
	else:
		motor.global_position=nearest
		motor.pitch_scale=.878 if nearest==FAN else 1.092
		motor.volume_db=linear_to_db(gain)
		if not motor.playing:motor.play()
	if clock>ring_at:
		ring_at=clock+8.8+2.6*sin(clock)
		if not players[1].playing and eye.distance_to(HEART)<10.3 and (not fast or not motor.playing):
			strike(app,4,.83+.14*cos(clock))
	# Drop a long one-shot if the player leaves or is teleported.
	for i in [1,2]:
		var player:=players[i]
		if player.playing and player.global_position.distance_squared_to(eye)>14.*14.:player.stop()

func strike(app,id:int,pitch:=1.) -> void:
	if not audible_now(app) or id<1 or id>4:return
	if clips.is_empty() and not open():return
	var seat:=HEART if id==4 else PAN if id==3 else device_seat
	var eye:Vector3=app.cam.global_position
	var weight:=1.-smoothstep(2.4,11.3,eye.distance_to(seat))
	if weight<.002:return
	var player:=players[2 if id==3 else 1]
	var level:float=[0.,.14,.171,.122,.061][id]
	player.global_position=seat
	player.stream=clips[id]
	player.pitch_scale=pitch
	player.volume_db=linear_to_db(level*weight)
	player.play()
	audible=true
	impulses+=1
