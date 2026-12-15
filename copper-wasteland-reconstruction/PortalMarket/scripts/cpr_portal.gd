extends RefCounted
## Riveted service portal. The original target/rotor is independent of this art.
static func build(a, frame: Node3D, q: int) -> void:
	var rig: Node3D = a.group(frame)
	rig.name = "CopperTransferBulkhead"
	for s: float in [-1.0,1.0]:
		a.part(rig,"gem",Vector3(s*1.57,.11,.04),Vector3(.96,.26,1.34),"805344",Vector3(0,s*.13,0))
		a.box(rig,Vector3(s*1.49,.29,.025),Vector3(.69,.26,.85),"33373b")
		a.box(rig,Vector3(s*1.49,.427,.02),Vector3(.61,.072,.79),"687375")
		a.beam(rig,Vector3(s*1.58,.45,.12),Vector3(s*1.51,1.92,.12),.25,"272e33")
		a.beam(rig,Vector3(s*1.50,1.82,.12),Vector3(s*.93,2.57,.12),.25,"272e33")
		a.beam(rig,Vector3(s*1.69,.48,-.22),Vector3(s*1.71,1.54,-.22),.087,"ae784f")
		a.beam(rig,Vector3(s*1.71,1.53,-.22),Vector3(s*1.44,1.88,-.22),.087,"ae784f")
		for y: float in [.68,1.18,1.73]:
			a.box(rig,Vector3(s*1.54,y,-.01),Vector3(.39,.09,.36),"715b4d")
			if q>0:
				for side: float in [-1.0,1.0]:
					a.part(rig,"cap",Vector3(s*1.54+side*.14,y,-.21),Vector3(.045,.044,.045),"b8946b",Vector3(PI*.5,0,0))
		for depth: float in [-.266,.27]:
			a.box(rig,Vector3(s*1.53,1.47,depth),Vector3(.17,.28,.074),"4d5554")
			for k: int in 3:
				a.box(rig,Vector3(s*1.53,1.38+.085*k,depth*1.20),Vector3(.077,.037,.02),"+d89859" if k<2 else "+79b6a5")
		a.solid(rig,Vector3(s*1.52,.55,.05),Vector3(.60,1.07,.69))
	a.box(rig,Vector3(0,2.69,.07),Vector3(1.97,.29,.40),"363d45")
	a.box(rig,Vector3(0,2.69,-.152),Vector3(1.65,.19,.039),"5b4b3b")
	a.box(rig,Vector3(0,2.599,-.180),Vector3(1.49,.019,.012),"+c98d58")
	for s: float in [-1.0,1.0]:
		a.box(rig,Vector3(s*.67,2.69,-.177),Vector3(.055,.10,.012),"b38a5e")
	var plate: Label3D = a.label(rig,Vector3(0,2.711,-.182),"В МАГАЗИН",.0034,"f4e5cc",PI)
	plate.font_size=29
	plate.outline_size=3
	plate.visibility_range_end=10
	var code: Label3D = a.label(rig,Vector3(1.56,.315,-.430),"ШЛЮЗ 06",.0022,"b9c0ba",PI)
	code.font_size=21
	code.outline_size=2
	code.visibility_range_end=4
	a.batch(rig)
