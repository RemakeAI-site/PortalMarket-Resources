extends RefCounted
## No inventory authority here. One local encounter at a time, never serialized.
## Exact casts are guaranteed. Between lanes, weather and water choose a pair.
const GROUNDS := ["west","east","reef"]
const PLACES := ["Западный причал","У «Иволги»","Коралловая бухта"]
const BAITS := ["Бусина","Блесна"]
const LANES := ["Влево","Прямо","Вправо"]
const REACH := ["Ближний","Дальний"]
const WEATHER := ["Отлив","Прилив","Ветер","Штиль","Луна","Дождь"]
const DIST := [[2.28,3.83],[2.75,5.22],[3.44,4.78]]
const ANGLE := [.20944,.22689,.22689]
const GEAR := ["Удочка","Катушка","Морская снасть"]
# id, bearing 0..2, reach 0..1, bait, smallest/largest cm, resistance,
# preferred conditions 0..5; all times, every tier and every tide are eligible.
const SPECIES := [
	["hf_01",1,0,0,12,26,.23,0],
	["hf_02",0,0,1,19,38,.39,3],
	["hf_03",2,1,0,35,72,.62,1],
	["hf_04",0,1,1,38,64,.76,2],
	["hf_05",2,0,1,40,79,.46,2],
	["hf_06",0,0,0,48,94,.58,0],
	["hf_07",1,1,1,15,32,.82,4],
	["hf_08",2,1,0,12,27,.92,5],
	["hf_09",1,0,1,16,39,.38,3],
	["hf_10",2,0,0,22,46,.54,1],
	["hf_11",0,1,1,31,63,.76,5],
	["hf_12",1,1,0,43,99,.99,4],
]
const AIR:=.83
const EXPIRE:=32.
var zone:=0
var lane:=1
var reach:=0
var lure:=0
var tier:=0
var phase:="aim"
var age:=0.
var line:=0.
var stress:=0.
var waiting:=1.65
var strike_time:=4.5
var fatigue:=0.
var species:=0
var cm:=0
var drag:=.5
var failure:=""
var pulls:=0
var favored:=false
var action_delay:=0.
var motion:=0.
var braking:=false
var input_age:=0.

static func route(index:int) -> String:
	var a:Array=SPECIES[index]
	return "%s · %s · %s"%[LANES[a[1]],REACH[a[2]].to_lower(),BAITS[a[3]].to_lower()]

static func index_of(k:String) -> int:
	for i in SPECIES.size():
		if SPECIES[i][0]==k:return i
	return -1

func place(key:String,gear:int) -> void:
	zone=maxi(0,GROUNDS.find(key))
	tier=clampi(gear,0,2)
	lane=1
	reach=0
	lure=int(zone==2)
	reset()

func reset() -> void:
	phase="aim"
	age=0.
	line=0.
	stress=0.
	pulls=0
	motion=0.
	action_delay=0.
	braking=false
	input_age=0.
	failure=""
	cm=0

func direction() -> Vector3:
	var heading:=Vector3.RIGHT if zone==2 else Vector3.BACK
	return heading.rotated(Vector3.UP,(1-lane)*ANGLE[zone])

func distance() -> float:
	return DIST[zone][reach]

func forecast(conditions:Array) -> int:
	var best:=-1
	var score:=-1.
	for i in range(zone*4,zone*4+4):
		var a:Array=SPECIES[i]
		if a[1]==lane and a[2]==reach and a[3]==lure:return i
		var weight:=float(a[2]==reach)*3.+float(a[3]==lure)*2.+float(a[1]==lane)*1.6
		weight+=1.55 if conditions[a[7]] else 0.
		if score<weight:
			score=weight
			best=i
	return best

func cast(conditions:Array,seed_value:int) -> bool:
	if phase!="aim":return false
	reset()
	species=forecast(conditions)
	var def:Array=SPECIES[species]
	drag=def[6]
	favored=conditions[def[7]]
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_value
	var weight:=clampf(.04+rng.randf()*.81+.12*int(favored)+.019*tier,0.,1.)
	cm=roundi(lerpf(def[4],def[5],weight))
	waiting=clampf(1.22+drag*.76+.46*rng.randf()+.19*reach-.48*int(favored)-.15*tier,.77,2.66)
	strike_time=4.8+.7*tier
	phase="cast"
	return true

func burst() -> bool:
	return phase=="fight" and fposmod(age*(.95+.22*drag)+.06*species,3.43)>2.33

func cost() -> float:
	return (.215+.115*drag+(.106 if burst() else 0.))*(1.-.067*tier)

func danger() -> bool:
	return phase=="fight" and stress+cost()>=.968

func lose(text:String) -> String:
	phase="lost"
	age=0.
	failure=text
	return "escape"

func strike() -> String:
	if phase!="bite":return ""
	phase="fight"
	age=0.
	stress=.20+.04*drag
	line=0.
	action_delay=.21
	motion=1.
	return "reel"

func pull() -> String:
	if phase!="fight" or action_delay>0.:return ""
	action_delay=.315
	input_age=0.
	motion=1.
	braking=false
	stress+=cost()
	if stress>=1.:return lose("Слишком туго. Дайте леске слабину при рывке.")
	pulls+=1
	line+=clampf(.3-.132*drag+.013*tier-(.042 if burst() else 0.),.127,.294)
	if line>=1.:
		line=1.
		phase="landed"
		age=0.
		return "catch"
	return "tension" if danger() else "reel"

func ease() -> String:
	if phase!="fight" or action_delay>.16:return ""
	action_delay=.24
	input_age=0.
	motion=1.
	braking=true
	stress=maxf(.065,stress-.54)
	line=maxf(0.,line-.027)
	return "reel"

func advance(dt:float) -> String:
	# Long frames never swallow the whole strike window. No passive landing.
	dt=clampf(dt,0.,.25)
	age+=dt
	action_delay=maxf(0.,action_delay-dt)
	motion=maxf(0.,motion-dt*2.8)
	input_age+=dt
	match phase:
		"cast":
			if age>=AIR:
				age=0.
				phase="wait"
				return "splash"
		"wait":
			if age>=waiting:
				age=0.
				phase="bite"
				return "bite"
		"bite":
			if age>=strike_time:return lose("Рыба ушла. Подсекайте, когда нырнёт поплавок.")
		"fight":
			stress=clampf(stress+dt*((.066+.025*drag) if burst() else (-.11-.018*tier)),.08,.985)
			if age>=EXPIRE:return lose("Рыба ушла в глубину. Новый заброс бесплатный.")
	return ""
