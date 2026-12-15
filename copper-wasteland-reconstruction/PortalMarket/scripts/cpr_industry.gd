extends RefCounted
## Copper Wasteland, ID 6. Baked only on entry to the zone.
## Geometry, physics bodies, glazing, three gauge pivots, overhead feeders.
const MODEL := "res://scripts/cpr_industry_forms.res"
const KEY := "CopperIndustry"

static func build(_a, root:Node3D, q:int, _height:Callable) -> void:
    if not is_instance_valid(root) or root.has_node(KEY): return
    var packed := load(MODEL) as PackedScene
    if packed==null: return
    var district := packed.instantiate() as Node3D
    root.add_child(district)
    var motion := Dynamo.new()
    motion.name = "Governor"
    district.add_child(motion)
    motion.install(district)
    quality(_a, root, q)

static func quality(_a, root:Node3D, q:int) -> void:
    var district := root.get_node_or_null(KEY)
    if not district: return
    var level := clampi(q,0,2)
    for node in district.find_children("*Detail","GeometryInstance3D",true,false):
        node.visibility_range_end = [9.5,16.,23.][level]
        node.visibility_range_end_margin = .72
    for node in district.find_children("*Glass","GeometryInstance3D",true,false):
        node.visibility_range_end = [16.,25.,40.][level]
        node.visibility_range_end_margin = .85
    district.get_node("Governor").level = level
    district.get_node("WorkshopSunMask").visible = level > 0

# Read only gauge position; recon_activity remains authoritative for pressure.
# No references to game or to its inventory survive unloading.
class Dynamo:
    extends Node
    var level := 1
    var fan:Node3D
    var main:Node3D
    var branch:Node3D
    var needle:Node3D
    var line:ShaderMaterial
    var clock := 0.
    var working := -1.
    func install(district:Node3D)->void:
        fan = district.get_node_or_null("TurbineRotor") as Node3D
        main = district.get_node_or_null("PressureNeedle0") as Node3D
        branch = district.get_node_or_null("PressureNeedle1") as Node3D
        needle = district.get_node_or_null("PressureNeedle2") as Node3D
        var feed := district.find_child("PressureArcMass",true,false) as MeshInstance3D
        if feed:
            line = feed.material_override.duplicate() as ShaderMaterial
            feed.material_override = line
        set_process(is_instance_valid(fan) or (is_instance_valid(needle) and line!=null))

    func _process(dt:float)->void:
        var cam:=get_viewport().get_camera_3d()
        if not cam: return
        clock+=dt
        if clock>=.18 and is_instance_valid(needle) and line:
            clock=0.
            var pressure := clampf(inverse_lerp(2.12,-2.12,needle.rotation.z),0.,1.)
            # Direct leak also reads six. Only 8 / 7 / 6 proves a good bypass.
            var passed := is_instance_valid(main) and is_instance_valid(branch) and absf(pressure-.5)<.01 and absf(main.rotation.z+.70667)<.03 and absf(branch.rotation.z+.35333)<.03
            var state := 1. if passed else pressure*.47
            if absf(state-working)>.001:
                working=state
                line.set_shader_parameter("pressure",working)
        if is_instance_valid(fan) and cam.global_position.distance_squared_to(fan.global_position)<[92.,289.,676.][level]:
            fan.rotation.x=fposmod(fan.rotation.x+minf(.066,dt)*(.59+maxf(working,0.)*1.32),TAU)
