extends "res://scripts/portal_goods_mesh.gd"

# Built on the same opaque product pass as every shop good, including real LOD,
# wood grain and glass reflections. No emitters, transparent passes or scripts
# run on the bottles. The complete silhouette is a single batchable surface.
const Catalog = preload("res://scripts/alc_products.gd")
const TRIM := ["977257", "c08b68", "c1d9e2", "f7c77b", "ffe594"]
const DARK := "253f49"
const GOLD := "edbd70"
const LIGHT := "fff3c9"
# Hand-blown proportions and neck cuts, indexed by recipe, not grade.
const WIDTH := [1., .86, 1.09, 1.08, .93, 1., 1.13, .86, 1.12, .9, 1.08, .81, .93, 1.13, 1.01, 1.15, 1.18, .97, .94, .94, 1.03, 1.21, .87, 1.1, 1.29]
const CUT := [1., .87, .84, 1.28, 1.18, .79, .84, 1.08, 1.31, .9, .88, .75, 1.18, 1.08, .95, .82, 1.28, .9, .9, .94, 1.26, 1.22, 1.23, .86, 1.45]
const PROFILES := [
	# foot, widest radius, badge axis, upper shoulder, neck radius
	[5.1, 9.5, 9.5, 17.4, 2.85], [5.4, 8.6, 8.2, 17.6, 2.3],
	[5.8, 6.7, 10.1, 18.1, 3.9], [4.8, 8.0, 10.0, 17.3, 3.1],
	[3.9, 4.8, 10.1, 17.9, 1.65]
]

func node_name() -> String:
	return "LumoriaAlchemy"

func finish_for(c: Color) -> Vector4:
	if c.r > c.g * 1.05 and c.g > c.b * 1.18:
		return FINISH.BRASS if c.v > .53 else FINISH.WOOD
	if c.v < .39: return FINISH.CERAMIC
	if c.v > .93 and c.s < .32: return FINISH.LUMEN
	if c.g > c.r * 1.35 and c.g > c.b * 1.4: return FINISH.ORGANIC
	return FINISH.CRYSTAL if c.v > .77 else FINISH.GLASS

func design(index: int) -> void:
	# Hand-tuned profiles and segment counts keep tiny neck rings cheap; do
	# not let the generic close-up mesher subdivide every detail threefold.
	var near := enhanced
	enhanced = false
	var count := Catalog.GRADES.size()
	var split := Catalog.PRODUCTS.size() * count
	if index >= split:
		_find(index - split, near)
	else:
		_flask(floori(float(index) / count), index % count, near)
	enhanced = near

func _flask(id: int, grade: int, near: bool) -> void:
	var record: Dictionary = Catalog.PRODUCTS[id]
	var shape: int = record.form
	var dims: Array = PROFILES[shape]
	var foot: float = dims[0] * WIDTH[id]
	var r: float = dims[1] * WIDTH[id]
	var y: float = dims[2]
	var top: float = dims[3]
	var neck: float = dims[4] * CUT[id]
	var trim: String = TRIM[grade]
	var colour := Color(record.color).lerp(Color("877e72"), [0.46, 0.21, 0.07, 0.02, 0.0][grade])
	var dark := colour.darkened(.48)
	var gleam := colour.lightened(.22)
	var glass := gleam.lerp(Color("88b9c9"), .57)
	var sides := 8 if shape == 3 else (14 if near else 8)
	var angle := PI / 8.0 if shape == 3 else 0.0
	var profile := [[0, foot * .91, foot * .86, DARK], [.52, foot, foot * .92, trim],
		[1.14, foot, foot * .92, dark]]
	if near:
		profile.append([1.62, foot * .974, foot * .9, colour.darkened(.36)])
	match shape:
		0: profile.append_array([[4.2, r * .8, r * .71, colour.darkened(.22)], [7.6, r * .978, r * .84, colour.darkened(.04)], [y, r, r * .86, colour], [12.4, r * .953, r * .81, gleam], [14.5, r * .82, r * .72, glass], [top, neck * 1.47, neck * 1.33, glass]])
		1: profile.append_array([[3.4, r * .91, r * .8, colour.darkened(.24)], [5.8, r, r * .86, colour], [y, r, r * .86, colour], [11.6, r * .86, r * .75, gleam], [14, r * .65, r * .56, glass], [top, neck * 1.22, neck * 1.19, glass]])
		2: profile.append_array([[2.6, r, r * .86, colour.darkened(.24)], [6, r, r * .86, colour], [14.3, r, r * .86, gleam], [15.1, r, r * .86, glass], [16.4, r * .93, r * .8, glass], [top, neck, neck, glass]])
		3: profile.append_array([[5.6, r, r * .86, colour.darkened(.22)], [y, r, r * .86, colour], [13.7, r, r * .86, gleam], [15.5, r * .75, r * .64, glass], [top, neck, neck, glass]])
		4: profile.append_array([[3.8, r, r * .86, colour.darkened(.15)], [6.8, r, r * .86, colour], [14.4, r, r * .86, gleam], [15.1, r, r * .86, glass], [16.2, r * .87, r * .75, glass], [top, neck * 1.15, neck * 1.15, glass]])
	profile.append_array([[top + .56, neck, neck, dark], [top + 1.0, neck * 1.1, neck * 1.1, trim],
		[19.3, neck * 1.1, neck * 1.1, glass], [20.6, neck, neck, trim],
		[20.9, neck * 1.24, neck * 1.24, trim], [21.72, neck * 1.24, neck * 1.24, DARK],
		[22.1, neck * .9, neck * .9, "975436"], [23.84, neck, neck, "cf9560"], [24.14, neck * .88, neck * .88, trim]])
	lathe(Vector3.ZERO, profile, sides, angle, shape != 3)
	# The face badge stays legible in a full mixed rack. Its pictogram
	# identifies the recipe; the collar colour and pin count express grade.
	var z := r * (.805 if shape == 3 else .86)
	var p := Vector3(0, y, z)
	var badge := minf(3.28, .54 * r)
	pebble(p, Vector3(badge * 1.07, badge * 1.21, .71), trim, 8 if near else 6)
	var pin := p + Vector3.BACK * .72
	if near:
		pebble(pin, Vector3(badge * .89, badge * 1.04, .35), DARK, 8)
		_mark(pin + Vector3.BACK * .42, badge * .68, id)
		for i in grade + 1:
			var a := (i - grade * .5) * .38
			var h := neck * 1.25
			diamond(Vector3(sin(a) * h, 21.3, cos(a) * h), minf(.39, neck * .17), .54, DARK)
		for side in [-1, 1]:
			var path := []
			for layer in profile:
				if layer[0] < 1.0: continue
				if layer[0] > top + 1.0: break
				var t := .68 + .47 * sin(PI * (float(layer[0]) - .25) / top)
				path.append(Vector3(side * sin(t) * float(layer[1]), layer[0], cos(t) * float(layer[2])))
			cord(path, .15 if shape == 4 else .22, trim, 1.0, 4)
		# Distinctively paired copper handles, fronds and crown-cut stoppers.
		var high := top + .92
		if id in [1, 2, 4, 8, 9, 11, 15, 16, 20, 23]:
			var stem := Vector3(0, high, 0)
			for side in [-1, 1]:
				var direction := Vector3(side, 0, .28)
				var reach := .86 * r if id in [1, 9, 15, 16] else .67 * r
				var rise := 2.5 if id in [1, 11, 23] else 4.7
				var end := stem + direction * (neck + reach) + Vector3.UP * rise
				leaf(stem + direction * neck, end, reach * .28, trim if id in [4, 9, 20] else colour.to_html(false), .84, LIGHT)
				if id in [15, 16, 20]:
					leaf(stem + direction * neck, end - Vector3.UP * 4.3, reach * .15, trim, .48)
		elif id in [3, 5, 6, 12, 14, 17, 18, 21, 24]:
			for side in [-1, 1]:
				if side == -1 and id in [3, 5, 14, 21]: continue
				var x: Vector3 = Vector3.RIGHT * side
				var loop := [x * neck + Vector3.UP * high, x * (.89*r) + Vector3.UP * (high + .4), x * (r + 1.72) + Vector3.UP * (high - 1.7), x * (r + 1.) + Vector3.UP * (y+3.1), x * (.87*r) + Vector3.UP * (y+1.5)]
				cord(loop, .52, trim, .83, 5)
		elif id in [10, 13, 19, 22]:
			for i in 5:
				var a := TAU * i / 5.0
				var pos := Vector3(sin(a),0,cos(a))
				crystal(Vector3.UP * 23.88 + pos * neck * .72, pos * .88 + Vector3.UP * 1.53, .59, trim, LIGHT)
		var gem := Vector3(0, 24.24, 0)
		if record.rarity >= 4:
			diamond(gem, neck * .84, 2.05, colour.lightened(.18).to_html(false))
		elif record.rarity >= 2:
			pebble(gem, Vector3(neck * .62, .68, neck * .62), trim, 6)
	else:
		diamond(pin, badge * .56, badge * .7, DARK)

# Enamel badges use the actual recipe symbols, never a texture or text label.
func _mark(p: Vector3, r: float, id: int) -> void:
	var x := Vector3.RIGHT * r
	var y := Vector3.UP * r
	match id:
		0, 16:
			for d in [-1, 1]:
				leaf(p, p + (d * x + y * .65), r * .28, LIGHT, .13)
				if id == 16: leaf(p, p + (d * x * .73 - y * .55), r * .24, GOLD, .11)
			diamond(p - y * .3, r * .2, r * .59, GOLD)
		1, 8, 21:
			for i in 3:
				pebble(p + x * .56 * (i - 1) + y * (.37 if i == 1 else .08), Vector3(r * .43, r * .41, .18), LIGHT if id == 1 else GOLD, 5)
			if id == 21: diamond(p - y * .34, r * .72, r * .58, LIGHT)
			if id == 8: cord([p - x * .8 - y * .48, p + x * .8 - y * .48], .2, LIGHT, 1.0, 4)
		2, 4, 11, 20, 23:
			var lean := x * ([.18,.56,-.44,.0,.35][[2,4,11,20,23].find(id)] as float)
			var stem := p - y * .86
			cord([stem, p + y * .4 + lean], .19, GOLD, .7, 4)
			for d in [-1, 1]:
				leaf(p - .35 * y, p + lean * .3 + (d * x * .91 + y * .41), r * .27, LIGHT, .08)
			leaf(p + .09 * y, p + lean + y, r * .24, GOLD, .07)
			if id == 23: diamond(p - x * .73 + y * .72, .32, .44, LIGHT)
		3, 7, 5:
			var s := -1. if id == 3 else 1.
			if id == 5: cord([p - .91*x - .61*y,p + .55*y,p + .91*x - .61*y], .19,GOLD,1.,4)
			for i in 3:
				diamond(p + x * s * (i * .53 - .53) + y * (.59 if i == 1 else -.3), .43, .73, LIGHT if i != 1 else GOLD)
			if id == 7: moon(p, r * .8, LIGHT)
		6, 12, 17:
			for d in [-1,1]:
				var c: Vector3 = p + x * d * .48
				if id == 6: diamond(c, r * .39, r * .75, LIGHT)
				if id == 12: cord([c - .7 * y - d * x * .24, c + x * d * .15, c + .7 * y - d * x * .24], .2, LIGHT, 1., 4)
				if id == 17:
					leaf(c - .81 * y, c + .7 * y, .38 * r, LIGHT, .14)
					leaf(c - .65 * y, c + d * x * .49 + .11 * y, .21 * r, GOLD, .16)
		9, 15, 22:
			if id == 9:
				leaf(p - .62 * y - .56 * x, p + .91 * y + .81 * x, r * .39, LIGHT, .11)
				diamond(p - .53*y - .49*x, .56, .77, GOLD)
			else:
				for d in [-1, 1]:
					leaf(p - y * .45, p + d * x + y * .65, .33 * r, LIGHT, .18)
					if id == 22: leaf(p - y * .62, p + .84 * d * x - y * .1, .2 * r, GOLD, .14)
		10, 13, 14, 18, 19:
			if id == 19:
				for i in 6:
					var a := TAU * i / 6.
					diamond(p + (.76 * cos(a) * x + .76 * sin(a) * y), .31, .57, LIGHT)
				return
			if id in [14,18]: moon(p + y * .16, .79 * r, LIGHT)
			if id in [10,13]: pebble(p + .32 * y, Vector3(r * .56, r * .56, .26), GOLD, 6)
			if id != 18:
				var c := p - y * .51
				cord([c - .89 * x, c - .25 * x + .21 * y, c + .18 * x, c + .93 * x + .19 * y], .18, LIGHT, 1., 4)
			if id == 13: diamond(p, .22, r * .94, LIGHT)
		24:
			for d in [-1, 1]:
				pebble(p + x * d * .39 + y * .21, Vector3(.47 * r, .46 * r, .25), LIGHT, 5)
			diamond(p - y * .12, .8 * r, .83 * r, LIGHT)

func _find(id: int, near: bool) -> void:
	var row: Dictionary = Catalog.EXTRA["li%d" % id]
	var tint := Color(row.color)
	var c := tint.to_html(false)
	var pale := tint.lightened(.46).to_html(false)
	var dark := tint.darkened(.42).to_html(false)
	var n := 12 if near else 6
	var base := Vector3(0, 2.3, 0)
	match id:
		0: # A droplet caught on two leaves.
			for side in [-1, 1]:
				leaf(Vector3(0,.1,0), Vector3(10 * side, 6, 0), 3.2, "599969", 1.4, "c1de7b" if near else "")
			lathe(Vector3.ZERO, [[1.8,1,1,dark],[3.3,5.6,4.7,dark],[6.5,7.2,6.1,c],[10.7,6.7,5.6,c],[15.4,4.2,3.8,pale],[22.6,.24,.21,pale]], n, .03, true)
			if near: leaf(Vector3(-5.3,7.9,4.25),Vector3(-3.3,13.4,4.15),.62,LIGHT,.27)
		1: # Curled bark held with a linen tie.
			for j in 3:
				var p := Vector3((j - 1) * 5.4, 0, (j % 2) * 4.8)
				var h := 17.0 + 2.4 * j
				lathe(p, [[0,2.9,3.0,dark],[4.4,3.4,3.4,c],[h-2.2,3.0,2.96,c],[h,3.35,3.35,pale],[h+.06,1.8,1.8,dark]], n, .28)
				if near: cord([p + Vector3(-2,1.8,2.6),p + Vector3(-1,5,3.25),p + Vector3(-1.4,11.3,2.85),p + Vector3(.3,h-.36,3.27)], .19, "864637")
			lathe(Vector3(0,0,1.9), [[7.2,9.3,6.8,"cbd6aa"],[8.1,9.6,6.9,"738459"],[9.3,9.5,6.9,"e9cf9f"],[10,9.2,6.7,"cbd6aa"]], n)
		2: # A fern with a curled tip.
			cord([Vector3.ZERO,Vector3(.4,6,0),Vector3(-1,12,0),Vector3(0,19,0),Vector3(3.7,23,0),Vector3(7,22.2,0),Vector3(6,20.1,0)], .71, pale, .55, 5)
			for i in (5 if near else 3):
				var t := float(i) / (4.0 if near else 2.0)
				var p := Vector3(-.72*sin(PI*t),3.1+13.3*t,0)
				for side in [-1,1]:
					leaf(p,p + Vector3(side * (10.4-5.7*t), 5.4, .4), 2.05-t, c if side > 0 else dark, 1.6, pale if near else "")
		3: # A spool wound with star thread.
			lathe(Vector3.ZERO, [[0,7,6,"80583c"],[1.2,7.6,6.4,"db9962"],[2.2,5.5,4.6,dark],[15.7,5.5,4.6,GOLD],[16.4,7.4,6.5,"815636"],[17.4,7.2,6.5,"db9962"],[17.7,2.2,2.2,DARK]],n)
			var thread := []
			var steps := 60 if near else 25
			for i in steps+1:
				var t := float(i)/steps
				thread.append(Vector3(5.96*sin(10*PI*t), 2.6 + 12.26*t, 5.38*cos(10*PI*t)))
			cord(thread, .9, c, 1., 4)
			for i in 3: diamond(Vector3((i-1)*3.63, 5+i*4.9, 6.08-absf(i-1)*1.25), .72, 1.4, LIGHT)
		4: # Bell-shaped flower cup, golden nectar and an arching stem.
			cord([Vector3(-6,0,0),Vector3(-7,12,0),Vector3(-5,21,0),Vector3(-1,23,0),Vector3(3,21,0),Vector3(3,17,0)],.82,"619865",.69,5)
			leaf(Vector3(-7,10,0),Vector3(-13,19,0),2.6,"669c61",1.3,"def79d" if near else "")
			lathe(Vector3(3,0,0),[[6.2,6.9,6.2,pale],[8.8,4.8,4.3,c],[14.2,4.1,3.9,dark],[16.8,2.8,2.7,"487146"],[17.8,.81,.81,"90af77"]],n,.03,true)
			pebble(Vector3(3,4.8,1),Vector3(2.2,3.1,2.1),GOLD,n)
		5: # Nested standing waves and pearls.
			pebble(base,Vector3(10.2,2.3,5.4),dark,n)
			for i in 3:
				var path := []
				for j in n+1:
					var a := PI * float(j)/n
					path.append(Vector3(cos(a)*(9.3-2.9*i),2.53+sin(a)*(18.1-4.1*i),1.2*i))
				cord(path,1.06, [c,pale,c][i],1.,5)
			pebble(Vector3(0,6.8,3.1),Vector3(2.6,2.8,2.55),pale,n)
		6: # A moth with mirrored wings and two eyespots.
			var body := Vector3(0,9.1,0)
			pebble(body,Vector3(1.7,7.7,2.0),DARK,n)
			for side in [-1,1]:
				leaf(body,body+Vector3(12.6*side,11,0),5.2,c,2.2,pale if near else "")
				leaf(body,body+Vector3(8.7*side,-8.6,0),4.3,dark,2.1,c if near else "")
				diamond(body + Vector3(7.5*side,5.5,2.5), 1.4,2.3,GOLD)
				if near: cord([body + Vector3(0,6.0,0),body + Vector3(2.25*side,10.8,0),body + Vector3(5.6*side,12.48,0)],.28,GOLD)
		7: # Twin equinox crystal on opposing day/night prongs.
			lathe(Vector3.ZERO, [[0,4.1,4,DARK],[1.3,6,5,GOLD],[2.5,5.8,4.7,DARK],[3.2,4.75,4.1,GOLD]],n)
			for side in [-1,1]:
				crystal(base,Vector3(4.7*side,19,0),3.1,c if side > 0 else "684da6",pale if side > 0 else "b3ceff")
				cord([base,Vector3(side*7.7,6.9,.45),Vector3(side*10.4,14,.7),Vector3(side*9.1,18.3,.73)],.69,GOLD,.39,5)
			diamond(Vector3(0,12.34,3.3),3.2,6.6,LIGHT)
