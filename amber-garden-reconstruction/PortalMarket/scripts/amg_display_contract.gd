extends RefCounted
## Dress "Живой янтарь" stations without changing the universal contract.
const ASH:="776b56"
const WOOD:="815a39"
const WAX:="d6ad66"
const GLASS:="7ca99b"
const JADE:="324f45"
const ROOT:="4f4331"
const OCHRE:="c79b61"
const SAMPLE:=["d9ad60","aa6e42","a4bca3"]
static func apply(app,q:int)->void:
	var contract:Node=app.recon_activity
	if not is_instance_valid(contract) or int(contract.world)!=9:return
	for id:String in ["__guide","pollen","stock","graft"]:
		var bundle:Dictionary=contract.sites.get(id,{})
		if bundle.is_empty():continue
		var b:StaticBody3D=bundle.body
		if not is_instance_valid(b):continue
		var feet:=b.get_parent() as Node3D
		if feet.has_node("LivingAmberCabinet"):continue
		var actor:Node3D=app.a.group(feet)
		actor.name="LivingAmberCabinet"
		for n:Node in feet.get_children():
			if n is MeshInstance3D:n.hide()
		_stand(app.a,actor,id)
		if id=="__guide":_journal(app.a,actor)
		elif id=="pollen" or id=="stock":_tray(app.a,actor,id,q)
		else:_bench(app.a,actor,q)
		var rot:Node3D=actor.get_node_or_null("ContractNeedle") as Node3D
		if rot:
			_position(rot,contract,id)
			contract.action_feedback.connect(func(changed:String,_solved:bool):
				if changed==id and is_instance_valid(rot) and rot.is_inside_tree() and is_instance_valid(contract):
					_position(rot,contract,id))
static func _stand(a,actor:Node3D,id:String)->void:
	var width:=.85 if id=="graft" else .70
	for x:float in [-.25,.25]:
		for z:float in [-.17,.17]:
			a.part(actor,"cap",Vector3(x,.104,z),Vector3(.19,.198,.22),ASH)
			a.box(actor,Vector3(x,.460,z),Vector3(.088,.676,.084),ROOT)
			a.beam(actor,Vector3(x,.24,z),Vector3(x*.22,.761,z),.045,WOOD)
	a.box(actor,Vector3(0,.702,0),Vector3(width*.90,.104,.49),JADE)
	a.box(actor,Vector3(0,.778,0),Vector3(width,.068,.536),WOOD)
	for z:float in [-.27,.27]:
		a.box(actor,Vector3(0,.737,z),Vector3(width*.91,.027,.014),OCHRE)
		for x:float in [-.247,.247]:
			a.part(actor,"gem",Vector3(x,.702,z),Vector3(.041,.042,.024),WAX)
static func _journal(a,actor:Node3D)->void:
	var lies:float=-.265
	a.box(actor,Vector3(0,.854,.02),Vector3(.522,.074,.365),ROOT,Vector3(lies,0,.03))
	a.box(actor,Vector3(-.12,.904,.019),Vector3(.236,.043,.322),"d9c99e",Vector3(lies,0,.093))
	a.box(actor,Vector3(.124,.908,.019),Vector3(.229,.035,.320),"ead6a9",Vector3(lies,0,-.071))
	a.box(actor,Vector3(0,.929,.029),Vector3(.028,.016,.335),OCHRE,Vector3(lies,0,0))
	for side:float in [-1.,1.]:
		for j:int in 4:
			var z:=.127-.051*j
			a.box(actor,Vector3(side*.109,.932+z*.268,z),Vector3(.164-.014*j,.007,.010),"ae997a",Vector3(0,0,side*.074))
		a.part(actor,"gem",Vector3(side*.148,.964,-.102),Vector3(.083,.012,.095),JADE,Vector3(0,.40,0))
	a.box(actor,Vector3(.055,.923,.189),Vector3(.069,.019,.082),"8e5544",Vector3(.13,0,.10))
	a.batch(actor)
static func _tray(a,actor:Node3D,id:String,q:int)->void:
	for i:int in 3:
		var x:float=(float(i)-1.)*.197
		a.part(actor,"cap",Vector3(x,.845,0),Vector3(.187,.089,.215),DARK_PAINT(id))
		a.ring(actor,Vector3(x,.894,0),.171,OCHRE,0.)
		if id=="pollen":
			a.tube(actor,Vector3(x,.958,0),Vector3(.105,.145,.105),SAMPLE[i])
			a.part(actor,"cap",Vector3(x,1.04,0),Vector3(.131,.036,.13),WAX)
		else:
			var center:=Vector3(x,.954,-.02)
			a.part(actor,"gem",center,Vector3(.115,.109,.089),SAMPLE[i],Vector3(0,i*.54,.64))
			for j:int in (3 if q>0 else 2):
				var t:=j*TAU/3+.21*i
				a.part(actor,"gem",center+Vector3(.042*cos(t),-.024,.042*sin(t)),Vector3(.084,.034,.079),JADE,Vector3(.2,t,0))
	a.batch(actor)
	var needle:Node3D=a.group(actor,Vector3(-.197,.842,.209))
	needle.name="ContractNeedle"
	a.part(needle,"gem",Vector3.ZERO,Vector3(.054,.048,.045),"+d6af57")
static func DARK_PAINT(id:String)->String:
	return JADE if id=="stock" else ROOT
static func _bench(a,actor:Node3D,q:int)->void:
	a.part(actor,"cap",Vector3(0,.867,.021),Vector3(.562,.098,.456),ASH)
	a.tube(actor,Vector3(0,.930,.012),Vector3(.438,.049,.428),WOOD)
	a.ring(actor,Vector3(0,.961,.012),.425,OCHRE,0.)
	a.tube(actor,Vector3(0,1.044,.012),Vector3(.178,.137,.165),GLASS)
	a.part(actor,"gem",Vector3(0,1.137,.012),Vector3(.187,.159,.178),SAMPLE[1])
	for i:int in (8 if q>0 else 5):
		var th:float=TAU*float(i)/float(8 if q>0 else 5)
		a.part(actor,"cap",Vector3(.196*cos(th),.999,.196*sin(th)),Vector3(.026,.037,.03),WAX)
	a.batch(actor)
	var needle:Node3D=a.group(actor,Vector3(0.,1.0,.012))
	needle.name="ContractNeedle"
	a.beam(needle,Vector3.ZERO,Vector3(0,.005,.14),.033,"dba245")
static func _position(needle:Node3D,contract:Node,id:String)->void:
	if id=="graft":
		var power:=float(contract.module.indicator(id,contract.state,float(contract.app.s.time)))
		needle.rotation.y=lerpf(-1.11,1.12,power)
	else:
		var i:=clampi(int(contract.state.get(id,0)),0,2)
		needle.position.x=(float(i)-1.)*.197
