extends RefCounted
## Stylized seed-vault frontage. Door geometry mirrors existing world progress;
## this script never changes conditions, inventory, interaction or save state.
const JADE:="264a43"
const BRASS:="af905c"
const OAK:="644935"
const STONE:="777564"
const EDGE:="dac496"
const FLECK:="dca560"

static func frame(a,parent:Node3D,q:int)->void:
	var f:Node3D=a.group(parent,Vector3(0,.14,-9.6))
	f.name="AmberSeedVaultFrame"
	for side:float in [-1.,1.]:
		var x:=side*1.63
		a.part(f,"cap",Vector3(x,.13,0),Vector3(.88,.25,.89),STONE)
		a.part(f,"cap",Vector3(x,.29,0),Vector3(.65,.12,.72),EDGE)
		a.part(f,"cap",Vector3(x,1.31,0),Vector3(.37,1.98,.49),OAK)
		for z:float in [-.213,.213]:
			a.beam(f,Vector3(x,.38,z),Vector3(x,2.38,z),.045,BRASS)
		a.part(f,"cap",Vector3(x,2.39,0),Vector3(.56,.23,.53),JADE)
		a.beam(f,Vector3(x,2.44,0),Vector3(side*.96,3.04,0),.18,BRASS)
		a.beam(f,Vector3(side*.96,3.04,0),Vector3(side*.36,3.20,0),.13,BRASS)
		for i:int in (4 if q>0 else 2):
			var t:=float(i)*.19
			a.part(f,"gem",Vector3(side*(1.59-t*.7),2.52+t,-.11),Vector3(.11,.18,.07),FLECK,Vector3(0,0,side*(.4+t)))
	a.box(f,Vector3(0,3.157,.0),Vector3(1.09,.183,.194),JADE)
	a.box(f,Vector3(0,3.073,-.114),Vector3(1.08,.023,.032),BRASS)
	var plate:Label3D=a.label(f,Vector3(0,3.168,-.112),"СЕВЕРНЫЙ САД",.0037,"f4e3bf",PI)
	plate.outline_size=3;plate.visibility_range_end=13.0
	a.batch(f)
static func shutters(a,parent:Node3D,q:int)->void:
	var gate:Node3D=a.group(parent,Vector3(0,.14,0))
	gate.name="AmberClosedVault"
	for side:float in [-1.,1.]:
		for i:int in 6:
			var x:float=side*(.151+.222*i)
			var h:float=2.15+.18*cos(float(i)*.44)
			a.box(gate,Vector3(x,.17+h*.5,0),Vector3(.193,h,.15),JADE if i%2==0 else "325650")
			a.box(gate,Vector3(x,1.13,-.09),Vector3(.042,1.52,.04),BRASS)
			if q>0 and i%2==0:
				a.part(gate,"gem",Vector3(x,1.70-.14*i,-.133),Vector3(.074,.10,.045),FLECK,Vector3(0,0,.30))
		for y:float in [.28,2.16]:
			a.box(gate,Vector3(side*.72,y,-.092),Vector3(1.41,.054,.083),BRASS)
	a.box(gate,Vector3(0,1.13,-.118),Vector3(1.20,.213,.072),OAK)
	a.label(gate,Vector3(0,1.13,-.169),"САД ЗАПЕЧАТАН",.0037,"f9e9bd",PI).outline_size=4
	a.batch(gate)
