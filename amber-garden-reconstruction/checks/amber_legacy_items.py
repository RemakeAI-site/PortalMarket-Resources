"""Cosmetic geometry only for the four existing Amber SKUs; do not touch prices."""
from pathlib import Path
import re
r=Path(__file__).resolve().parents[1]
src=r/'source/PortalMarket/scripts'; dst=r/'build/PortalMarket/scripts'
find=(src/'expedition_finds.gd').read_text()
relic=(src/'world_relics.gd').read_text()
def replace(data,name,body):
    p=rf'^func {name}\(\) -> void :\n.*?(?=^func |\Z)'
    out,count=re.subn(p,lambda _:body.strip()+'\n\n',data,flags=re.M|re.S)
    assert count==1,name
    return out
find=replace(find,'amber_drop',r'''
func amber_drop() -> void :
	# Natural crooked drop, with a folded leaf suspended in the honeyed face.
	pebble(Vector3(-.72,2.1,0),Vector3(8.15,2.04,5.4),"625038",10)
	var body:Vector3=Vector3(.34,2.5,-.4)
	lathe(body,[[.15,2.35,1.98,"8a4b2d"],[2.2,5.67,4.27,"9f6237"],[6.1,8.35,6.21,"bc752f"],[10.26,7.88,5.67,"d08b3f"],[14.30,6.28,4.84,"edac5a"],[17.45,3.54,2.85,"e3a15a"],[20.75,.57,.60,"f5c780"]],15 if enhanced else 10,.43,true)
	var main:=Vector3(-3.64,7.95,6.01)
	var tip:=Vector3(3.41,16.67,4.47)
	cord([main,Vector3(.41,11.4,6.21),tip],.35,"746046",.71,5)
	leaf(main,tip,2.1,"918154",1.20,"c19851" if enhanced else "")
	leaf(Vector3(.91,10.32,6.42),Vector3(-4.81,10.70,5.85),1.32,"885731",.58)
	for i:int in (9 if enhanced else 4):
		var h:=5.3+i*1.14
		var pos:=Vector3(4.80*cos(.41+i*2.39),h,5.84-.065*absf(h-8.))
		pebble(pos,Vector3(.29+i%3*.15,.22+i%4*.13,.09),["efbe68","f8daa1","aa6335"][i%3],6)
	if enhanced:
		hoop(Vector3(1.7,12.58,5.87),3.75,4.98,.16,"efb979",Vector3(.15,-.08,-.24),.83,1.71)
''')
find=replace(find,'warm_mushroom',r'''
func warm_mushroom() -> void :
	pebble(Vector3(-.21,1.34,.0),Vector3(9.4,1.25,4.83),"746145",10)
	for i:int in 2:
		var low:=Vector3(-4.45+8.22*i,1.70,i*1.47-.43)
		var height:float=11.6-float(i)*4.1
		var top:=low+Vector3(-1.3+2.49*i,height,-1.2+1.25*i)
		var lean:=Vector3(-.95+1.91*i,0.,-.45+1.19*i)
		cord([low,low+Vector3(0.,2.05,0.),low.lerp(top,.72)+lean*.28,top],1.81-i*.27,"bf9f69",.86,7)
		var radius:float=6.9-i*2.01
		lathe(top,[[0,radius*.48,radius*.44,"9d7751"],[.63,radius*.82,radius*.81,"a75e3b"],[1.9,radius,radius*.91,"be6e4b"],[3.85,radius*.89,radius*.86,"d2865b"],[5.6,radius*.61,radius*.63,"da9a68"],[6.85,radius*.13,radius*.15,"f3c790"]],15 if enhanced else 10,.23,true)
		var count:=15 if enhanced else 8
		for j:int in count:
			var ang:=TAU*float(j)/count
			var f:=Vector3(cos(ang),0.,sin(ang))
			cord([top+Vector3.UP*.1+f*1.22,top+Vector3.UP*.37+f*radius*.55,top+Vector3.UP*.71+f*radius*.86],.14,["efd3a3","e2ae74","ab7d50"][j%3],.65,4)
			if enhanced and j%2==0:
				pebble(top+Vector3.UP*4.68+f*(radius*.47+.23*sin(j)),Vector3(.26+j%3*.13,.11,.26), "eaba84", 6)
''')
find=replace(find,'sun_seeds',r'''
func sun_seeds() -> void :
	# Bark cup and striped seeds, three different orientations.
	lathe(Vector3.ZERO,[[.35,5.40,4.10,"403b31"],[1.5,6.14,4.69,"795f47"],[2.89,6.83,4.96,"ad8a5e"],[3.65,7.26,5.25,"7b6348"]],13 if enhanced else 9)
	for i:int in 3:
		var p:=Vector3(-4.87+i*4.22,5.18+i%2*2.36,-.37+.88*sin(i*1.91))
		var m:=Vector3(2.46+i%2*.34,4.41-i*.25,1.72+i%2*.41)
		pebble(p,m,["d9a14e","efc16e","c99549"][i],13 if enhanced else 9)
		var cap:=p+Vector3(.95-i*.91,3.98,.5)
		cord([p-Vector3(.7,3.21,-1.44),p+Vector3(.51,-.88,1.95),p+Vector3(.37,2.22,1.37),cap],.23,"895d37",.87,5)
		leaf(cap,cap+Vector3(.55+i*.24,3.18,-.56+i*.46),.93,["749051","879259","a5a55f"][i],.74,"ddc477" if enhanced else "")
		if enhanced:
			for j:int in 3: diamond(p+Vector3(-.87+j*.75,.67*j-1.11,1.61-j*.21),.18+j*.03,.47,"f5d48d")
	for i:int in 6:
		var t:=TAU*i/6.0
		leaf(Vector3(cos(t)*3.94,3.42,sin(t)*3.3),Vector3(cos(t)*7.08,4.17,sin(t)*4.8),.75,"769273",.51)
''')
relic=replace(relic,'fossil_bloom',r'''
func fossil_bloom() -> void :
	# Arched fossil bloom set inside an asymmetric striated slate specimen.
	foot(8.77,5.59,"453f30","a98a52")
	var body:=Vector3(-.15,12.6,-1.5)
	pebble(body,Vector3(8.98,10.1,4.35),"735343",14 if enhanced else 10)
	pebble(body+Vector3(.36,-.30,2.63),Vector3(7.7,8.43,2.01),"b78452",16 if enhanced else 10)
	cord([Vector3(-2.70,5.86,2.95),Vector3(-2.05,8.74,3.38),Vector3(-.74,10.90,3.85),Vector3(.23,14.18,4.28)],.46,"7a6a4e",.75,5)
	var heart:=Vector3(.15,14.16,4.19)
	for i:int in 8:
		var th:=i*TAU/8+.17
		var d:=Vector3(cos(th),sin(th),0)
		var spread:=Vector3(-d.y,d.x,.0)
		var tip:=heart+d*(3.92+.83*sin(i*2.71))+spread*.72+Vector3(0,0,.61)
		leaf(heart+d*.57,tip,1.24+.17*cos(th*2.),["ca823c","e9b05d","de9b45"][i%3],.73,"e2bb79" if enhanced else "")
		if enhanced:
			cord([heart+d*.8,heart.lerp(tip,.60)+spread*.19,tip-spread*.13],.13,"b17639",.62,4)
	pebble(heart+Vector3(.06,.03,.69),Vector3(1.72,1.61,.64),"f1c477",11)
	for j:int in (8 if enhanced else 4):
		var angle:=j*TAU/(8.0 if enhanced else 4.0)
		pebble(heart+Vector3(cos(angle)*1.01,sin(angle)*.99,1.21),Vector3(.16,.18,.13),"866434",6)
	if enhanced:hoop(body+Vector3(0,0,3.17),7.50,8.61,.24,"e5c688",Vector3(-.09,.07,.17),-1.11,2.72)
''')
for path,data in [(dst/'expedition_finds.gd',find),(dst/'world_relics.gd',relic)]:
    tmp=path.with_suffix('.tmp');tmp.write_text(data);tmp.replace(path)
