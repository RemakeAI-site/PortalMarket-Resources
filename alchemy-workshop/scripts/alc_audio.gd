extends RefCounted

## Original fantasy sound sketches, synthesized once on first use at the
## bench. No browser startup assets; two voices with ordinary 3D attenuation.
const RATE:=12000
const CACHE:=&"al28_audio_set"
const STATE:=&"al28_audio_checkpoint"
const CUES:=[&"glass",&"stone",&"stir",&"heat",&"condense",&"field",&"pour",&"seal",&"failure"]

static func _sound(type:StringName)->AudioStreamWAV:
 var length:float={&"glass":.28,&"stone":.23,&"stir":.31,&"heat":.72,&"condense":.45,&"field":.67,&"pour":.52,&"seal":.63,&"failure":.43}[type]
 var size:=roundi(length*RATE)
 var bytes:=PackedByteArray()
 bytes.resize(size*2)
 var seed_value:=395521
 var noise:=0.
 for i in size:
  var t:=float(i)/RATE
  var x:=t/length
  var attack:=smoothstep(0.,.027,x)
  var tail:=1.-smoothstep(.72,1.,x)
  seed_value = (seed_value*48271)%2147483647
  var w:=float(seed_value)/1073741824.-1.
  noise=lerpf(noise,w,.135)
  var v:=0.
  match type:
   &"glass":
    v=(.052*sin(TAU*983.*t)+.026*sin(TAU*1672.*t)+.016*sin(TAU*2305.*t))*exp(-x*5.2)
   &"stone":
    v=(.105*noise+.022*sin(t*TAU*(81.-24.*x)))*exp(-x*3.1)
   &"stir":
    v=(.064*noise+.023*sin(TAU*(95.*t+20.*t*t)))*(.54+.46*sin(TAU*4.*t))
   &"heat":
    v=.034*(w-noise)+.068*noise+.012*sin(TAU*(43.*t+16.*t*t))
   &"condense":
    var drops:=.5+.5*cos(TAU*(5.6*t+.6)); drops=pow(drops,5.)
    v=.79*drops*(.048*sin(TAU*(400.*t-38.*t*t))+.071*noise)
   &"field":
    v=(.042*sin(TAU*(261.63*t+53.*t*t))+.017*sin(TAU*(396.*t+14.*t*t)))*(.7+.3*sin(24.*x))
   &"pour":
    v=.091*noise+.022*sin(TAU*(180.*t+18.*t*t))*(.5+.5*sin(TAU*15.3*t))
   &"seal":
    var first:=exp(-x*3.3)*sin(TAU*523.25*t)
    var second:=smoothstep(.11,.18,x)*exp(-x*2.9)*sin(TAU*783.99*t)
    v=.045*first+.032*second
   &"failure":
    v=(.071*noise+.041*sin(TAU*(181.*t-69.*t*t)))*exp(-x*2.5)
  bytes.encode_s16(i*2,roundi(v*attack*tail*32700.))
 var wav:=AudioStreamWAV.new()
 wav.mix_rate=RATE
 wav.format=AudioStreamWAV.FORMAT_16_BITS
 wav.stereo=false
 wav.data=bytes
 return wav

static func _init_rig(lab:Node3D) -> Node3D:
 var rig:=Node3D.new()
 rig.name="BenchSound"
 lab.add_child(rig)
 var sound:Dictionary={}
 for key in CUES:sound[key]=_sound(key)
 rig.set_meta(CACHE,sound)
 for i in 2:
  var p:=AudioStreamPlayer3D.new()
  p.name="Quiet" if i==0 else "Signal"
  p.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
  p.unit_size=1.6
  p.max_distance=7.8
  p.volume_db=-5.0
  p.bus=&"Master"
  rig.add_child(p)
 return rig

static func _play(rig:Node3D,lab:Node3D,key:StringName,place:StringName,size:int) -> void:
 var p:=rig.get_child(size) as AudioStreamPlayer3D
 var station:=lab.get_node_or_null(NodePath(place)) as Node3D
 if station:p.global_position=station.global_position
 else:p.position=Vector3.ZERO
 p.stream=rig.get_meta(CACHE)[key]
 p.play()

static func pulse(lab:Node3D,s:Dictionary,visible:bool,dt:float)->void:
 var rig:=lab.get_node_or_null("BenchSound") as Node3D
 if not visible:
  if rig and rig.has_meta(STATE):
   var checkpoint:Dictionary=rig.get_meta(STATE)
   checkpoint["resumed"]=false
  return
 if not rig:rig=_init_rig(lab)
 var stamp:Dictionary=rig.get_meta(STATE,{})
 var phase:=str(s.get("phase","select"))
 var before:=str(stamp.get("phase",""))
 var prep:Dictionary=s.get("prepared",{})
 var mass:Dictionary=s.get("dosed",{})
 var total:=0
 for n in prep.values():total+=int(n)
 for n in mass.values():total+=int(n)
 var progress:=float(s.get("progress",0.))
 var next:=float(stamp.get("next",0.))-dt
 if not bool(stamp.get("resumed",true)):
  before=phase
  next=.45
 if phase!=before:
  var one:Dictionary={"dose":[&"glass",&"Scales"],"ready":[&"seal",&"Bottling"],"failed":[&"failure",&"Cauldron"]}
  if one.has(phase):_play(rig,lab,one[phase][0],one[phase][1],1)
 elif (phase=="prep" or phase=="dose") and total!=int(stamp.get("total",total)):
  _play(rig,lab,&"stone" if phase=="prep" else &"glass",&"Mortar" if phase=="prep" else &"Scales",0)
 if next<=0. and 0.<progress and progress<1.:
  var continuous:Dictionary={"stir":[&"stir",&"Cauldron",.55],"heat":[&"heat",&"Cauldron",1.14],"refine":[&"condense",&"Condenser",.68],"stabilize":[&"field",&"Stabilizer",.75],"pack":[&"pour",&"Bottling",.69]}
  if continuous.has(phase) and (phase!="stabilize" or bool(s.get("hold",false))) and (phase!="pack" or bool(s.get("pour",false))):
   var item:Array=continuous[phase]
   _play(rig,lab,item[0],item[1],0)
   next=item[2]
 rig.set_meta(STATE,{"phase":phase,"total":total,"next":next,"resumed":true})
