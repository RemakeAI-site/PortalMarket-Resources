"""Replace only the visual designs for the four pre-existing Storm SKUs."""
from pathlib import Path
import re
r=Path(__file__).resolve().parents[1]
src=r/'source/PortalMarket/scripts'; dst=r/'build/PortalMarket/scripts'
find=(src/'expedition_finds.gd').read_text()
relic=(src/'world_relics.gd').read_text()
def swap(t,n,replacement):
    x=rf'^func {n}\(\) -> void :\n.*?(?=^func |\Z)'
    out,count=re.subn(x,replacement.strip()+'\n\n',t,flags=re.M|re.S)
    assert count==1,n
    return out
find=swap(find,'lightning_glass',r'''
func lightning_glass() -> void :
	# A hollow fork formed in dark gravel, not a row of interchangeable gems.
	pebble(Vector3(0,2.1,0),Vector3(8.7,2.0,6.1),"363d45",11)
	var root:=Vector3(-3.9,3.8,-1.7)
	var node:=Vector3(.1,10.4,.4)
	var branches:Array=[
		[root,node,Vector3(2.7,14.4,-.1),Vector3(5.3,21.9,2.8)],
		[node,Vector3(-4.3,13.2,2.4),Vector3(-6.1,18.3,2.9)],
		[Vector3(2.4,14.1,.1),Vector3(5.6,16.3,-1.9),Vector3(8.4,18.4,-2.8)]
	]
	for i:int in branches.size():
		var flow:Array=branches[i]
		var radius:float=[2.92,1.94,1.37][i]
		_stf_hollow(flow,radius,10 if enhanced else 7,i)
		if enhanced:
			for j:int in range(1,flow.size()):
				var a:Vector3=flow[j-1]
				var b:Vector3=flow[j]
				var v:=Vector3(.65,-.13,1.).normalized()*radius*.87
				cord([a+v,a.lerp(b,.55)+v+Vector3(.62,-.3,0),b+v*.78],.18,"a3d8e6",.72,4)
	for j:int in (9 if enhanced else 5):
		var th:float=j*2.399963
		var p:=Vector3(7.23*cos(th),2.05+j%3*.45,4.7*sin(th))
		pebble(p,Vector3(1.+.21*(j%3),.65,.83),["66666d","899897","55666d"][j%3],7)

func _stf_hollow(path:Array,r:float,count:int,seed_id:int)->void:
	var outside:Array[PackedVector3Array]=[]
	var inside:Array[PackedVector3Array]=[]
	for j:int in path.size():
		var p:Vector3=path[j]
		var first:Vector3=path[maxi(0,j-1)]
		var last:Vector3=path[mini(path.size()-1,j+1)]
		var axis:Vector3=(last-first).normalized()
		var e1:=axis.cross(Vector3.BACK).normalized()
		var e2:=axis.cross(e1).normalized()
		var outside_ring:=PackedVector3Array()
		var inner_ring:=PackedVector3Array()
		for q:int in count:
			var a:float=TAU*q/count+.31*seed_id+.15*j
			var w:float=r*(1.-.33*float(j)/float(path.size()-1))*(1.+.14*sin(2.27*q+1.01*j+seed_id))
			var d:=e1*cos(a)+e2*sin(a)
			var edge:=axis*(.17+.28*float(j==path.size()-1))*sin(q*1.72+j)
			outside_ring.append(p+d*w+edge)
			inner_ring.append(p+d*w*.55+edge*.76)
		outside.append(outside_ring)
		inside.append(inner_ring)
	for j:int in range(path.size()-1):
		for q:int in count:
			var n:=posmod(q+1,count)
			var col:=Color(["596676","7f9898","46545e","9fb7bd"][posmod(q+j+seed_id,4)])
			quad(outside[j][q],outside[j][n],outside[j+1][n],outside[j+1][q],col)
			quad(inside[j][q],inside[j+1][q],inside[j+1][n],inside[j][n],Color("293542"))
	for k:int in [0,path.size()-1]:
		for q:int in count:
			var n:=posmod(q+1,count)
			quad(outside[k][q],inside[k][q],inside[k][n],outside[k][n],Color("c2d6d5") if q%3==0 else Color("8ba1a5"))
''')
find=swap(find,'induction',r'''
func induction() -> void :
	# Squat cast transport shoes, two rings and a copper filament round an
	# imagined central material, arranged as a compact horizontal object.
	block_bevel(Vector3(0,2.23,0),Vector3(23.4,4.42,13.5),"303d45",Vector3.ZERO)
	block_bevel(Vector3(0,4.54,0),Vector3(20.3,1.8,11.8),"a08361",Vector3.ZERO)
	spoke(Vector3(-7.3,10.2,0),Vector3(7.3,10.2,0),2.68,2.68,"536161")
	for side:float in [-1.,1.]:
		var x:=side*7.6
		block_bevel(Vector3(x,7.61,0),Vector3(2.8,7.46,9.3),"465862",Vector3.ZERO)
		hoop(Vector3(x,10.3,0),4.8,4.86,.97,"b1ae92",Vector3(0,PI*.5,0))
		hoop(Vector3(x+side*1.12,10.3,0),3.49,3.57,.52,"71878b",Vector3(0,PI*.5,0))
		for z:float in [-4.84,4.84]:
			pebble(Vector3(x,5.61,z),Vector3(.80,.41,.8),"cfb583",7)
	var helix:Array=[]
	var count:=48 if enhanced else 23
	for j:int in range(count+1):
		var s:=float(j)/count
		var t:=TAU*5.*s
		helix.append(Vector3(lerpf(-6.93,6.93,s),10.27+3.46*cos(t),3.47*sin(t)))
	cord(helix,.645,"b48152",1.0,5 if enhanced else 4)
	block_bevel(Vector3(0,7.22,5.1),Vector3(6.6,2.55,1.52),"36545c",Vector3.ZERO)
	for j:int in 3:
		block(Vector3(-1.97+1.97*j,7.27,5.92),Vector3(1.05,.46,.12),["8fcdd1","e5c080","648a8e"][j])
''')
find=swap(find,'phosphor',r'''
func phosphor() -> void :
	# A specimen prism captured between the brass base and its two sentinel
	# arms; the interior is stratified storm light, not another plain orb.
	foot(6.85,4.95,"33444c","ad9065")
	var oblique:=Vector3(.08,-.24,.26)
	block_bevel(Vector3(0,12.05,0),Vector3(9.7,14.13,6.75),"435d65",oblique)
	for j:int in (10 if enhanced else 5):
		var y:float=6.9+1.09*j
		var s:float=1.0+.066*sin(j*2.71)
		block_bevel(Vector3(.29*sin(j*.95),y,.53),Vector3(9.06*s,.86,6.36*s),["567a80","779d9e","90b5ad","b5c5a5"][j%4],oblique)
	for side:float in [-1.,1.]:
		spoke(Vector3(side*4.29,3.28,-2.22),Vector3(side*6.28,12.5,-2.22),.71,1.03,"9a825d")
		spoke(Vector3(side*6.28,12.5,-2.22),Vector3(side*3.4,20.05,-2.22),.69,.99,"6c8190")
		diamond(Vector3(side*5.7,12.17,3.1),.59,1.38,"cbb584")
	for j:int in (12 if enhanced else 6):
		var p:=Vector3(3.41*sin(j*2.3),7.4+j*.79,3.91+cos(j*1.72)*.32)
		diamond(p,.27+.1*sin(j+1.),.43+.15*cos(j*2.9),["b7d9ca","f1d8a1","7dccd5"][j%3])
	hoop(Vector3(0,20.3,0),4.95,3.19,.47,"948b74",Vector3(PI*.48,.18,-.21))
''')
relic=swap(relic,'spark_core',r'''
func spark_core() -> void :
	# Vault artifact: a double-suspended manmade cage around a fractured
	# iridescent core. Its warm tines read clearly even in a dim cabinet.
	foot(7.9,5.45,"303e49","b88d5e")
	var centre:=Vector3(.28,11.6,.18)
	for i:int in 4:
		var az:float=TAU*i/4.+.39
		var d:=Vector3(cos(az),0,sin(az))
		var e:=Vector3(-d.z,0,d.x)
		spoke(d*6.45+Vector3.UP*2.8,d*8.15+Vector3.UP*9.85,1.43,1.83,"54636a")
		spoke(d*8.15+Vector3.UP*9.85,d*5.75+Vector3.UP*19.68,1.32,1.81,"a18d67")
		block_bevel(d*5.87+Vector3.UP*19.64,Vector3(3.36,1.15,3.36),"b7a577",Vector3.ZERO)
		for j:int in (4 if enhanced else 2):
			block_bevel(d*(7.95-.23*j)+Vector3.UP*(10.78+j*1.27),Vector3(2.08,.38,2.08),"d5d9c6",Vector3(0,az,0))
		if enhanced:
			var origin:=d*5.65+Vector3.UP*19.13
			var end:=centre+d*1.64+Vector3.UP*3.03
			cord([origin,origin.lerp(end,.39)+e*.63,origin.lerp(end,.69)-e*.79,end],.28,"a7dcf2",.66,5)
	hoop(centre,7.15,6.12,.53,"b4a078",Vector3(.41,.34,.86))
	hoop(centre,6.61,6.11,.36,"829d9f",Vector3(.13,1.26,-.44))
	crystal(Vector3(-.6,4.75,.12),Vector3(1.05,15.11,-.39),3.39,"3e6677","b2e4df")
	pebble(centre,Vector3(3.39,3.65,3.02),"87b6bd",11)
	for j:int in (7 if enhanced else 4):
		var p:=centre+Vector3(2.49*sin(j*1.85),-.6+j*.61,3.02+cos(j*2.2)*.75)
		diamond(p,.46,.69,"e9ca92" if j%3==0 else "b8e4ee")
''')
for path,text in [('expedition_finds.gd',find),('world_relics.gd',relic)]:
    f=dst/path
    tmp=f.with_suffix('.gd.storm-temp')
    tmp.write_text(text)
    tmp.replace(f)
