extends RefCounted
## Рыбацкая гавань. Separate landing pads, not a replacement for the sea floor.
## Packed while authoring; no per-board nodes or procedural mesh creation at runtime.
const KEY := "SunkenDocks"
const MODEL := "res://scripts/sun_docks_wharves.res"
const FINISH := "res://scripts/sun_docks_salt.gdshader"

# Contact footprints mirror the top faces of the actual collision shapes.
# Negative < -50 is OPEN AIR (do not snap a player there).
static func deck_y(x:float,z:float) -> float:
    var u := absf(x)
    var end := 13.55 if x<0. else 13.7
    if u>=8.75 and u<=end and z>=3.10 and z<=6.20: return .35
    if x>=-12.25 and x<=-9.97 and z>=6.20 and z<=7.55: return .35
    if x>=11.70 and x<=13.35 and z>=.10 and z<=3.10: return .35
    if x>=13.35 and x<=15.32 and z>=.10 and z<=1.70:
        return lerpf(.35,1.05,(x-13.35)/1.97)
    if u>=7.45 and u<=8.75 and z>=3.77 and z<=5.85:
        return .35*(u-7.45)/1.3
    if u>=end and u<=end+(1.9 if x<0. else 2.) and z>=3.57 and z<=5.10:
        return .35*(1.-(u-end)/(1.9 if x<0. else 2.))
    if x>=12.2 and x<=13.38 and z>=6.20 and z<=7.45:
        return .35-.68*(z-6.20)/1.25
    return -99.

static func build(_a,root:Node3D,q:int,_height:Callable) -> void:
    if not is_instance_valid(root) or root.has_node(KEY): return
    var stamp := Time.get_ticks_usec()
    var packed := load(MODEL) as PackedScene
    if not packed: return
    var dock := packed.instantiate() as Node3D
    var salt := ShaderMaterial.new()
    salt.resource_name="Латунь, парусина, дерево с соляным налётом"
    salt.shader=load(FINISH)
    salt.set_shader_parameter(&"saltwood",ImageTexture.create_from_image(dock.get_meta(&"grain")))
    dock.remove_meta(&"grain")
    salt.set_shader_parameter(&"contact",ImageTexture.create_from_image(dock.get_meta(&"contact")))
    dock.remove_meta(&"contact")
    for obj:MeshInstance3D in dock.find_children("*","MeshInstance3D",true,false):
        obj.material_override=salt
    root.add_child(dock)
    quality(_a,root,q)
    dock.set_meta(&"build_us",Time.get_ticks_usec()-stamp)

static func quality(_app,root:Node3D,q:int) -> void:
    if not is_instance_valid(root): return
    var dock := root.get_node_or_null(KEY)
    if not dock: return
    var level:=clampi(q,0,2)
    for obj:MeshInstance3D in dock.find_children("*","MeshInstance3D",true,false):
        var tier := int(obj.get_meta(&"tier",0))
        if tier==0: continue
        obj.visibility_range_end_margin=.7
        if tier==1: obj.visibility_range_end=[9.,15.,21.][level]
        elif tier==2: obj.visibility_range_end=[4.8,7.5,11.8][level]
        elif tier==3: obj.visible=level>0
    dock.set_meta(&"quality",level)

# Accessory controls; no game authority, timer or automatic yield on placement.
# W2 may call every visual update or interpolate with tween_method.
static func trap_pose(dock:Node3D,lowered:float) -> void:
    if not is_instance_valid(dock): return
    if not is_finite(lowered): return
    var t:=clampf(lowered,0.,1.)
    var rig:=dock.get_node_or_null("TrapRig") as Node3D
    if not rig: return
    rig.position.y=.31-.885*t
    dock.get_node("TrapLine").scale.y=1.+.885*t/1.04

static func cargo_pose(dock:Node3D,lift:float) -> void:
    if not is_instance_valid(dock): return
    if not is_finite(lift): return
    var t:=clampf(lift,0.,1.)
    var load_rig:=dock.get_node_or_null("CargoSling") as Node3D
    if not load_rig: return
    load_rig.position.y=.12+1.06*t
    dock.get_node("CargoLine").scale.y=1.-1.06*t/2.10
    dock.get_node("WinchDrum").rotation.x=1.06*t/.157

# One uniform for the four sliding pieces (both floats, both indicators).
# Supplied nominal water coordinate, not wave peaks or a second chase clock.
static func tide_pose(dock:Node3D,y:float) -> void:
    if not is_instance_valid(dock) or not is_finite(y): return
    var draw:=dock.get_node_or_null("SaltWeighhouse") as MeshInstance3D
    if not draw: return
    var salt:=draw.material_override as ShaderMaterial
    if salt: salt.set_shader_parameter(&"staff_travel",clampf(y+.44,0.,.40))
