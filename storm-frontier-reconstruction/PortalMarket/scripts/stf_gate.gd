extends RefCounted
## Existing progression barrier stays authoritative. This framework remains
## physically beside the gateway when the old record frees the closed lattice.
const PALE:="69787e"
const IRON:="33454f"
const COAL:="28343d"
const AMBER:="b48f61"
const CERAMIC:="b7c8c0"
const Z:=-9.6
static func frame(a,parent:Node3D,q:int)->void:
	var gantry:Node3D=a.group(parent,Vector3(0,0,Z))
	gantry.name="StormBoundaryGantry"
	for side:float in [-1.,1.]:
		var x:=side*2.52
		a.part(gantry,"cap",Vector3(x,.122,0),Vector3(.899,.244,.981),COAL,Vector3(0,side*.08,0))
		a.part(gantry,"cap",Vector3(x,.275,0),Vector3(.745,.137,.77),PALE,Vector3(0,side*.13,0))
		a.box(gantry,Vector3(x,1.598,0),Vector3(.366,2.52,.403),IRON)
		a.box(gantry,Vector3(x,2.949,0),Vector3(.615,.291,.536),PALE)
		for z:float in [-.338,.338]:
			a.beam(gantry,Vector3(side*2.86,.312,z),Vector3(side*2.46,2.556,z),.106,COAL)
			a.beam(gantry,Vector3(side*2.88,.337,z),Vector3(side*2.47,2.557,z),.038,AMBER)
			for y:float in [1.459,2.364,2.912]:
				a.box(gantry,Vector3(x,y,z),Vector3(.44,.108,.073),AMBER)
		for j:int in (5 if q>0 else 3):
			var py:=.63+.142*j
			a.part(gantry,"cap",Vector3(side*2.749,py,.209),Vector3(.168,.046,.16),CERAMIC)
		var lum:=Vector3(side*2.483,2.123,.367)
		a.box(gantry,lum,Vector3(.325,.385,.158),COAL)
		for dy:float in [-.102,.109]:
			a.box(gantry,lum+Vector3(0,dy,.084),Vector3(.211,.061,.041),"+e5b16a")
		for ax:float in [-.25,.25]:
			for az:float in [-.29,.29]:
				a.part(gantry,"cap",Vector3(x+ax,.369,az),Vector3(.103,.087,.104),AMBER)
		a.solid(gantry,Vector3(x,1.303,0),Vector3(.55,2.55,.59))
	for z:float in [-.262,.262]:
		for py:float in [2.786,3.126]: a.beam(gantry,Vector3(-2.51,py,z),Vector3(2.51,py,z),.126,PALE)
		for j:int in 8:
			var x:float=(j-4)*.626
			a.beam(gantry,Vector3(x,2.82,z),Vector3(x+.626,3.087,z),.064,AMBER)
	a.box(gantry,Vector3(0,2.936,.344),Vector3(1.63,.163,.078),COAL)
	var clear:Label3D=a.label(gantry,Vector3(0,2.935,.388),"СЕВЕРНЫЙ ПЕРЕХОД",.0035,"f0e2c4")
	clear.font_size=31
	clear.outline_size=3
	clear.visibility_range_end=18
	a.batch(gantry)

static func shutters(a,gate:Node3D,q:int,sample:Callable)->void:
	var controls:Node3D=a.group(gate)
	controls.name="StormLockLattice"
	for side:float in [-1.,1.]:
		var tint:="384b54"
		for j:int in 5:
			var x:=side*(.205+.395*j)
			a.box(controls,Vector3(x,1.24,0),Vector3(.318,2.32,.224),tint)
			a.box(controls,Vector3(x,1.36,.129),Vector3(.194,.661,.037),"536472")
			a.box(controls,Vector3(x,.382,.123),Vector3(.259,.076,.026),AMBER)
			if q>0:
				for k:int in 3:
					a.box(controls,Vector3(x,.64+k*.083,.138),Vector3(.163,.035,.038),COAL)
		for j:int in 8:
			var x:=side*(3.92+j*1.95)
			var py:=float(sample.call(x,Z))
			var post:=Vector3(x,py,0)
			a.part(controls,"cap",post+Vector3(0,.086,0),Vector3(.365,.171,.41),COAL)
			a.box(controls,post+Vector3(0,.623,0),Vector3(.118,1.15,.095),PALE)
			a.box(controls,post+Vector3(0,1.209,0),Vector3(.181,.133,.16),AMBER)
			if j<7:
				var nx:=side*(5.87+j*1.95)
				var npy:=float(sample.call(nx,Z))
				for y:float in [.39,.87]:
					a.beam(controls,post+Vector3(0,y,0),Vector3(nx,npy+y,0),.044,"536472")
				if j%2==0:
					a.box(controls,post+Vector3(side*.947,(npy-py)*.5+.72,.035),Vector3(.337,.17,.073),COAL)
					a.box(controls,post+Vector3(side*.947,(npy-py)*.5+.77,.085),Vector3(.214,.043,.027),"+9786a7")
		a.beam(controls,Vector3(side*2.11,.85,0),Vector3(side*3.93,float(sample.call(side*3.93,Z))+.86,0),.055,PALE)
	for py:float in [.22,2.43]:
		a.beam(controls,Vector3(-2.14,py,-.108),Vector3(2.14,py,-.108),.079,PALE)
	a.box(controls,Vector3(0,1.671,.176),Vector3(2.69,.258,.06),COAL)
	var l:Label3D=a.label(controls,Vector3(0,1.671,.219),"СЕКТОР ОБЕСТОЧЕН",.0045,"e7d0ac")
	l.font_size=36
	l.outline_size=4
	l.visibility_range_end=19
	a.batch(controls)
