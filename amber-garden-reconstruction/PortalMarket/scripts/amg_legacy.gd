extends RefCounted
## Dress original three valves and Living Amber stations without replacing triggers.
const WOOD:="694d38"
const STONE:="777b68"
const IVORY:="c8bc93"
const BRASS:="b2935b"
const JADE:="385b4d"
const DARK:="263b35"
const BARK:="43372b"

static func guide(a,sign:Node3D)->Label3D:
	var plate:Node3D=a.group(sign)
	plate.name="AmberValveInstructions"
	for x:float in [-.47,.47]:
		a.part(plate,"cap",Vector3(x,.10,0),Vector3(.32,.20,.49),STONE)
		a.part(plate,"cap",Vector3(x,.59,0),Vector3(.101,1.10,.134),WOOD)
		a.beam(plate,Vector3(x,.22,-.273),Vector3(x,.86,-.056),.067,BARK)
		a.part(plate,"cap",Vector3(x,1.535,0),Vector3(.085,.091,.11),BRASS)
	a.box(plate,Vector3(0,1.25,0),Vector3(1.38,.552,.152),DARK)
	for y:float in [1.01,1.515]:a.box(plate,Vector3(0,y,-.007),Vector3(1.46,.035,.178),BRASS)
	for z:float in [-.083,.083]:
		a.box(plate,Vector3(0,1.156,z),Vector3(1.23,.019,.016),IVORY)
		for x:float in [-.59,.59]:
			for y:float in [1.08,1.431]:
				a.part(plate,"gem",Vector3(x,y,z),Vector3(.045,.054,.03),BRASS,Vector3(0,0,.79))
	var front:Label3D=a.label(plate,Vector3(0,1.329,.091),"СХЕМА УЗЛОВ",.00425,"fff0c8")
	front.outline_size=3;front.visibility_range_end=10.4
	var note:Label3D=a.label(plate,Vector3(0,1.084,.091),"СЕМЯ / КАПЛЯ / ЛИСТ",.0025,"d9cdb5")
	note.font_size=24;note.outline_size=2;note.visibility_range_end=7.6
	var rear:Label3D=a.label(plate,Vector3(0,1.326,-.091),"САДОВЫЙ КОНТУР",.0037,"eddfc3",PI)
	rear.font_size=32;rear.outline_size=3;rear.visibility_range_end=9
	var sub:Label3D=a.label(plate,Vector3(0,1.082,-.091),"№ 08   •   ВРАТА",.0024,"d9cdb5",PI)
	sub.font_size=26;sub.outline_size=2;sub.visibility_range_end=7
	a.batch(plate)
	return front

static func station(a,body:Node3D,i:int,q:int)->MeshInstance3D:
	var base:Node3D=a.group(body)
	base.name="AmberOriginalValve"+str(i)
	a.part(base,"cap",Vector3(0,.088,0),Vector3(1.05,.176,.93),STONE)
	a.part(base,"cap",Vector3(0,.212,.0),Vector3(.82,.13,.74),IVORY)
	a.tube(base,Vector3(0,.49,0),Vector3(.43,.48,.43),JADE)
	for side:float in [-1.,1.]:
		a.beam(base,Vector3(side*.31,.22,.187),Vector3(side*.288,.78,.066),.084,WOOD)
		a.tube(base,Vector3(side*.305,.78,.055),Vector3(.205,.063,.205),BRASS)
		a.part(base,"gem",Vector3(side*.33,.78,.18),Vector3(.077,.095,.068),"d9ab67")
	a.tube(base,Vector3(0,.855,0),Vector3(.825,.108,.785),DARK)
	a.tube(base,Vector3(0,.935,0),Vector3(.59,.051,.63),BRASS)
	for j:int in (6 if q>0 else 4):
		var th:=TAU*float(j)/float(6 if q>0 else 4)
		var d:=Vector3(cos(th),0.,sin(th))
		a.part(base,"cap",Vector3(0,.91,0)+d*.362,Vector3(.053,.039,.053),IVORY)
	var lumen:MeshInstance3D=a.part(base,"gem",Vector3(0,1.116,0),Vector3(.29,.335,.268),"bb984f",Vector3(.14,i*.27,.10))
	a.batch(base)
	return lumen

static func item_stand(a,stand:Node3D,q:int)->void:
	var tray:Node3D=a.group(stand)
	tray.name="AmberBarkInlay"
	for y:float in [.083,.192]:
		a.part(tray,"cap",Vector3(0,y,0),Vector3(.78 if y<.1 else .73,.15,.75 if y<.1 else .69),STONE if y<.1 else WOOD)
	a.tube(tray,Vector3(0,.275,0),Vector3(.59,.028,.59),DARK)
	a.ring(tray,Vector3(0,.291,0),.573,BRASS,0.)
	for i:int in (6 if q>0 else 4):
		var dt:=TAU*float(i)/float(6 if q>0 else 4)
		var p:=Vector3(.302*cos(dt),.275,.302*sin(dt))
		a.part(tray,"gem",p,Vector3(.052,.031,.067),IVORY,Vector3(0,-dt,0))
	a.batch(tray)
