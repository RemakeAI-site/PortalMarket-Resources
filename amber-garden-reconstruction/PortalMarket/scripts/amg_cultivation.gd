extends RefCounted
## The ledger is the sole authority. Evaluated at load and on either side of
## a transaction. Future versions and incoherent receipts are never erased.
const H=preload("res://scripts/amg_hybrid.gd")
const KEY:="amber_cultivation_v1"
const MAX:=100000000
const ROWS:=["seeds","collected","crosses","stored","sown","grown"]
const TAP:=["idle","placed","filling","ready","cooldown"]
const CAST:=["empty","flask","clear","casting","ready"]

static func empty_plot()->Dictionary:
	return {"prepared":false,"id":0,"kind":-1,"stage":-1,"water":false,"lens":-1,"knot":false,
		"pollinated":false,"until":0.0}

static func empty_pair()->Dictionary:
	return {"a":-1,"b":-1,"lens":-1,"until":0.0,"ready":false}

static func empty_tap()->Dictionary:
	return {"phase":"idle","until":0.0,"bottled":0}

static func empty_cast()->Dictionary:
	return {"phase":"empty","resin":-1,"shape":-1,"until":0.0}

static func fresh()->Dictionary:
	var d:={"v":1,"picked":[0,0,0,0,0,0,0,0,0],"due":[0.,0.,0.,0.,0.,0.,0.,0.,0.],
		"issued":[0,0,0,0],"paid":[0,0,0,0],"outputs":[0,0,0,0,0,0],
		"plots":[empty_plot(),empty_plot(),empty_plot(),empty_plot()],
		"pair":empty_pair(),"prism":false,"route":0,"pump_until":0.,
		"sample":-1,"taps":[empty_tap(),empty_tap()],"flask":empty_cast(),"drawn":[0,0]}
	for key:String in ROWS:d[key]=[0,0,0,0,0,0,0,0,0,0,0,0]
	return d

static func n(v:Variant,lo:=0,hi:=MAX)->bool:
	return v is int and v>=lo and v<=hi

static func counts(v:Variant,size:int)->bool:
	if not v is Array or v.size()!=size:return false
	for x:Variant in v:
		if not n(x):return false
	return true

static func total(a:Array)->int:
	var count:=0
	for k:int in a:count+=k
	return count

static func stamp(v:Variant,latest:float)->bool:
	return (v is int or v is float) and is_finite(float(v)) and v>=0.0 and v<=latest+.015

static func _plot(d:Dictionary,i:int,t:float)->bool:
	var p:Variant=d.plots[i]
	if not p is Dictionary or not p.has_all(empty_plot().keys()):return false
	for k:String in ["water","prepared","knot","pollinated"]:
		if not p[k] is bool:return false
	if not n(p.kind,-1,11) or not n(p.stage,-1,4) or not n(p.lens,-1,1) or not n(p.id):return false
	if not stamp(p.until,t+3.):return false
	if p.kind==-1:
		var blank:=empty_plot()
		blank.prepared=p.prepared
		return d.issued[i]==d.paid[i] and blank==p
	if not p.prepared or p.id!=d.issued[i] or p.id!=d.paid[i]+1 or p.stage<0:return false
	if p.pollinated and p.stage<3:return false
	if p.knot and (p.stage!=2 or not H.KNOT[p.kind] or p.until>0.):return false
	if p.stage==0:return p.lens==-1 and p.water==(p.until>0.)
	if not p.water:return false
	if p.stage==1:return (p.lens==H.LIGHT[p.kind])==(p.until>0.)
	return p.lens==H.LIGHT[p.kind] and (p.stage!=4 or p.until==0.)

static func _pair(d:Dictionary,t:float)->bool:
	var q:Variant=d.pair
	if not q is Dictionary or not q.has_all(empty_pair().keys()):return false
	if not n(q.a,-1,3) or not n(q.b,-1,3) or not n(q.lens,-1,1) or not q.ready is bool:return false
	if not stamp(q.until,t+H.LINK_TIME):return false
	if q.a==-1:return q==empty_pair()
	for i:int in [q.a,q.b]:
		if i<0:continue
		var p:Dictionary=d.plots[i]
		if p.stage!=3 or p.until>0. or p.pollinated:return false
	if q.b==-1:return q.lens==-1 and q.until==0. and not q.ready
	var h:=H.child(d.plots[q.a].kind,d.plots[q.b].kind)
	if h<0 or (q.ready and q.until>0.):return false
	if q.ready or q.until>0.:
		if H.TOOL[h] and not d.prism:return false
		return q.lens==H.LIGHT[h]
	return true

static func _resin(d:Dictionary,t:float,day:float)->bool:
	var f:Variant=d.flask
	if not f is Dictionary or not f.has_all(empty_cast().keys()):return false
	if f.phase not in CAST or not n(f.resin,-1,1) or not n(f.shape,-1,1) or not stamp(f.until,t+H.CAST_TIME):return false
	if f.phase=="empty" and f!=empty_cast():return false
	if f.phase!="empty" and f.resin<0:return false
	if f.phase=="flask" and f.shape!=-1:return false
	if f.phase in ["casting","ready"] and f.shape!=f.resin:return false
	if (f.phase=="casting")!=(f.until>0.):return false
	if not d.taps is Array or d.taps.size()!=2 or not counts(d.drawn,2):return false
	for i:int in 2:
		var tap:Variant=d.taps[i]
		if not tap is Dictionary or not tap.has_all(empty_tap().keys()):return false
		if tap.phase not in TAP or not n(tap.bottled) or not stamp(tap.until,t+(day if tap.phase=="cooldown" else H.TAP_TIME)):return false
		if tap.phase=="cooldown" and tap.bottled==0:return false
		if (tap.phase in ["filling","cooldown"])!=(tap.until>0.):return false
		if tap.bottled+d.drawn[i]!=d.outputs[4+i]+int(f.resin==i):return false
	return true

static func audit(v:Variant,t:float,day:float)->bool:
	if not v is Dictionary or not v.has_all(fresh().keys()) or not n(v.v,1,1):return false
	var d:Dictionary=v
	for key:String in ROWS:
		if not counts(d[key],12):return false
	if not counts(d.picked,9) or not counts(d.issued,4) or not counts(d.paid,4) or not counts(d.outputs,6):return false
	if not d.due is Array or d.due.size()!=9 or not d.plots is Array or d.plots.size()!=4:return false
	if not n(d.sample,-1,11) or not d.prism is bool or not n(d.route,0,3) or not stamp(d.pump_until,t+2.):return false
	if total(d.seeds)>H.LIMIT or total(d.stored)>H.LIMIT:return false
	if not _resin(d,t,day):return false
	for i:int in 9:
		if not stamp(d.due[i],t+day) or (d.picked[i]>0)!=(d.due[i]>0.):return false
	if total(d.picked)!=total(d.collected):return false
	if d.sample>=0 and d.sown[d.sample]+d.seeds[d.sample]+d.stored[d.sample]<1:return false
	var live:=[0,0,0,0,0,0,0,0,0,0,0,0]
	var linked:=0
	for i:int in 4:
		if not _plot(d,i,t):return false
		var p:Dictionary=d.plots[i]
		if p.kind>=0:live[p.kind]+=1
		if p.pollinated:linked+=1
	if not _pair(d,t):return false
	var crops:=[0,0,0,0]
	for k:int in 12:
		var id:=H.WILD.find(k)
		if k<6 and (d.collected[k]<d.picked[id] or d.crosses[k]!=0):return false
		if k>=6 and d.collected[k]!=(d.picked[id] if id>=0 else 0):return false
		if d.sown[k]!=d.grown[k]+live[k]:return false
		if d.seeds[k]+d.stored[k]+d.sown[k]!=d.collected[k]+d.crosses[k]:return false
		crops[H.PRODUCTS.find(H.SKU[k])]+=d.grown[k]
	if total(d.crosses)*2>total(d.grown)+linked:return false
	if total(d.paid)!=total(d.grown) or total(d.issued)!=total(d.sown):return false
	if crops[0]!=d.outputs[0] or crops[1]!=d.outputs[1]+d.drawn[0]:return false
	if crops[2]+crops[3]!=d.outputs[2]+d.outputs[3]+d.drawn[1]:return false
	if crops[2]<d.outputs[2] or crops[3]<d.outputs[3]:return false
	return true
