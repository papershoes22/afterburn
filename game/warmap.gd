class_name WarMap
extends Control
## The island war's map: the whole world with Haven in its middle, who holds which island, and beside it what there is to know. It only
## shows (and knows which island lies in which direction); what happens then: screens.gd. The rules: isles.gd.

const WIDE := 222.0               # the map, in the lettering's pixels; it shows a little more than the whole world
const PER := 158.0                # metres for one of them
const SIDE := 188.0               # the panel beside it
const LAND := {"islands": "THE ISLANDS", "desert": "THE DESERT", "north": "THE FROZEN NORTH", "jungle": "THE JUNGLE"}
const BLUE := Color(0.36, 0.68, 1.0)
const RED := Color(0.93, 0.25, 0.20)
const DARK := Color(0.04, 0.05, 0.09)

var w: Isles
var sel := 0
var t := 0.0
var page := "isles"
var news: Array = []              # what happened last: [text, "good" / "bad" / "plain"]
var plans: Array = []             # on the page "orders": what can be done here, and which of it is chosen
var plan := 0
var chart: ColorRect
var at := Vector2.ZERO            # the map's upper left corner, and the panel's
var beside := Vector2.ZERO
var names: Array[Rect2] = []      # where each island's name found room


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	chart = ColorRect.new()
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://chart.gdshader")
	sm.set_shader_parameter("world_map", World.world_tex)
	sm.set_shader_parameter("cover_map", World.cover_tex)
	sm.set_shader_parameter("mid", World.home)
	sm.set_shader_parameter("per", PER)
	sm.set_shader_parameter("size", Vector2(WIDE, WIDE))
	sm.set_shader_parameter("corner", Vector2(World.LEFT, World.TOP))
	chart.material = sm
	chart.size = Vector2(WIDE, WIDE)
	chart.show_behind_parent = true
	chart.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(chart)
	visible = false


## The war as it stands, and what happened last night.
func open(war: Isles, told: Array) -> void:
	w = war
	news = told if not told.is_empty() or int(war.d.day) > 1 else [["TAKE ALL EIGHT ISLANDS TO WIN.", "plain"], ["YOU CAN ONLY ATTACK ISLANDS BESIDE YOUR OWN.", "plain"]]
	names.clear()


## The island a player most likely wants: the one they are coming for, else the weakest we can reach.
func likely() -> int:
	if int(w.d.raid) >= 0:
		return int(w.d.raid)
	var best := 0
	var least := 9.0
	for i in w.d.isles.size():
		if not w.ours(i) and not w.plans(i).is_empty() and float(w.d.isles[i].guns) < least:
			least = float(w.d.isles[i].guns)
			best = i
	return best


## The nearest island in this direction, or the one we are on if there is none. Whoever lies straight ahead is nearer than who lies aside.
static func toward(war: Isles, from: int, step: Vector2i) -> int:
	var best := from
	var least := 1e12
	for i in war.d.isles.size():
		var to := war.place(i) - war.place(from)
		var on := to.dot(Vector2(step))
		if i == from or on < 200.0:
			continue
		var aside := absf(to.dot(Vector2(-step.y, step.x)))
		var far := on + aside * 1.7
		if far < least:
			least = far
			best = i
	return best


func tick(dt: float, up: bool) -> void:
	visible = up and w != null
	if not visible:
		return
	t += dt
	var x := maxf(roundf((size.x - WIDE - SIDE - 6.0) * 0.5), 2.0)
	at = Vector2(x, roundf(maxf((size.y - WIDE) * 0.5 + 3.0, 22.0)))
	beside = Vector2(x + WIDE + 6.0, at.y)
	chart.position = at
	if names.size() != w.d.isles.size():
		_name_them()
	queue_redraw()


## Where an island lies on the screen.
func dot(i: int) -> Vector2:
	return (at + Vector2(WIDE, WIDE) * 0.5 + w.place(i) / PER).round()


## ... and its factory: beside it, on the side where there is room.
func _stack(i: int) -> Vector2:
	var p := dot(i)
	return p + Vector2(8 if p.x - at.x < WIDE - 22.0 else -17, -6)


## Finds a place for every name that covers no island and no other name. (Counted from the map's corner.)
func _name_them() -> void:
	names.clear()
	var taken: Array[Rect2] = []
	for i in w.d.isles.size():
		taken.append(Rect2(dot(i) - at - Vector2(9, 9), Vector2(19, 19)))
		if int(w.d.isles[i].works) > 0:
			taken.append(Rect2(_stack(i) - at - Vector2(1, 6), Vector2(11, 12)))
	for i in w.d.isles.size():
		var p := dot(i) - at
		var s := Vector2(Pix.wide(w.title(i)), 8)
		var best := Rect2()
		var least := 1e9
		for q: Vector2 in [Vector2(-s.x * 0.5, 13), Vector2(-s.x * 0.5, -21), Vector2(14, -4), Vector2(-s.x - 14, -4), Vector2(-8, 13), Vector2(8 - s.x, 13), Vector2(-8, -21), Vector2(8 - s.x, -21), Vector2(14, 6), Vector2(-s.x - 14, 6), Vector2(14, -14), Vector2(-s.x - 14, -14)]:
			var r := Rect2((p + q).round(), s)
			var bad := absf(clampf(r.position.x, 3.0, WIDE - s.x - 3.0) - r.position.x) * 0.5
			r.position.x = clampf(r.position.x, 3.0, WIDE - s.x - 3.0)
			bad += 0.0 if r.position.y > 1.0 and r.end.y < WIDE - 1.0 else 5000.0
			for o in taken:
				bad += o.intersection(r.grow(1.0)).get_area() * 10.0
			for k in w.d.isles.size():                # nearer to another island than to its own: then nobody knows whose it is
				if k != i and r.get_center().distance_to(dot(k) - at) < r.get_center().distance_to(p):
					bad += 60.0
			bad += absf(r.get_center().y - p.y) * 0.1
			if bad < least:
				least = bad
				best = r
		names.append(best)
		taken.append(best)


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	if w == null or names.size() != w.d.isles.size():
		return
	draw_rect(Rect2(at - Vector2(2, 2), Vector2(WIDE + 4, 2)), Color(0.36, 0.40, 0.50))      # (the map itself lies behind this)
	draw_rect(Rect2(at + Vector2(-2, WIDE), Vector2(WIDE + 4, 2)), Color(0.20, 0.23, 0.30))
	draw_rect(Rect2(at - Vector2(2, 0), Vector2(2, WIDE)), Color(0.32, 0.36, 0.45))
	draw_rect(Rect2(at + Vector2(WIDE, 0), Vector2(2, WIDE)), Color(0.20, 0.23, 0.30))
	_head()
	for l: Array in w.d.links:
		_link(int(l[0]), int(l[1]))
	for i in w.d.isles.size():
		if i != sel:
			_island(i)
	_island(sel)
	Pix.panel(self, Rect2(beside - Vector2(0, 2), Vector2(SIDE, WIDE + 4)), Color(0.05, 0.06, 0.11, 0.92))
	if page == "isles":
		_about(beside + Vector2(8, 6))
	elif page == "orders":
		_orders(beside + Vector2(8, 6))
	else:
		_sure(beside + Vector2(8, 6))


## The line on top: which war, which day; or who is coming.
func _head() -> void:
	var hit := int(w.d.raid)
	var y := at.y - 16.0
	if hit >= 0:
		var on := fmod(t, 1.0) < 0.6
		draw_rect(Rect2(at.x - 2, y - 4, WIDE + SIDE + 10, 14), Color(0.62, 0.10, 0.08, 0.95 if on else 0.75))
		Pix.text(self, Vector2(at.x + 4, y - 1), "THEY ARE COMING FOR %s" % w.title(hit), Color.WHITE)
		Pix.text(self, Vector2(beside.x + SIDE - 6, y - 1), "ITS CHANCES WITHOUT YOU: %d%%" % roundi(w.alone(hit) * 100.0), Color(1.0, 0.86, 0.80), 1, 2)
	else:
		Pix.text(self, Vector2(at.x, y - 1), "ISLAND WAR" if int(w.d.no) < 2 else "ISLAND WAR %d" % int(w.d.no), Pix.PAPER)
		Pix.text(self, Vector2(beside.x + SIDE, y - 1), "DAY %d" % int(w.d.day), Pix.GOLD, 1, 2)


## A dotted line between two neighbours. Between us and them it runs towards them: that is where the next attack goes.
func _link(a: int, b: int) -> void:
	var front := w.ours(a) != w.ours(b)
	if front and not w.ours(a):
		var was := a
		a = b
		b = was
	var p := dot(a)
	var d := dot(b) - p
	var n := int(d.length() / 5.0)
	var col := Pix.GOLD if front else (Color(BLUE, 0.85) if w.ours(a) else Color(RED, 0.60))
	for i in n:
		var q := p + d * ((i + (fmod(t * 1.6, 1.0) if front else 0.5)) / n)
		draw_rect(Rect2(q.round() - Vector2.ONE * 0.0, Vector2(2, 2)), Color(DARK, 0.7))
		draw_rect(Rect2(q.round() - Vector2.ONE, Vector2(2, 2)), col)


func _island(i: int) -> void:
	var q: Dictionary = w.d.isles[i]
	var p := dot(i)
	var mine := w.ours(i)
	var can := not w.plans(i).is_empty()
	var col := BLUE if mine else RED
	if not mine and not can:
		col = col.darkened(0.32)
	if can and not mine and i != sel:                 # today we can go there
		var r := 9.0 + roundf(fmod(t * 1.2, 1.0) * 2.0)
		for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var e := p + s * r
			draw_rect(Rect2(e.x - (0.0 if s.x < 0 else 2.0), e.y, 3, 1), Pix.GOLD)
			draw_rect(Rect2(e.x, e.y - (0.0 if s.y < 0 else 2.0), 1, 3), Pix.GOLD)
	if i == sel:
		for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var e := p + s * 11.0
			draw_rect(Rect2(e.x - (0.0 if s.x < 0 else 4.0), e.y - (0.0 if s.y < 0 else 1.0), 5, 2), Color.WHITE)
			draw_rect(Rect2(e.x - (0.0 if s.x < 0 else 1.0), e.y - (0.0 if s.y < 0 else 4.0), 2, 5), Color.WHITE)
	draw_rect(Rect2(p - Vector2(6, 5), Vector2(13, 11)), DARK)
	draw_rect(Rect2(p - Vector2(5, 6), Vector2(11, 13)), DARK)
	draw_rect(Rect2(p - Vector2(5, 4), Vector2(11, 9)), col)
	draw_rect(Rect2(p - Vector2(4, 5), Vector2(9, 11)), col)
	draw_rect(Rect2(p - Vector2(4, 5), Vector2(9, 1)), col.lightened(0.35))
	if q.head:
		_star(p, Color.WHITE if can or mine else Color(0.92, 0.85, 0.82))
	elif w.strip_ok(i):                               # a runway, from above
		draw_rect(Rect2(p - Vector2(1, 4), Vector2(3, 9)), DARK)
		for k in 3:
			draw_rect(Rect2(p + Vector2(0, -3 + k * 3), Vector2(1, 2)), Color.WHITE)
	else:
		_broken(p)
	if int(q.works) > 0:
		chimney(_stack(i), int(q.works) == 1)
	if int(w.d.raid) == i:
		_coming(p)
	var r := names[i]
	var bright := Color.WHITE if i == sel else (Pix.PAPER if can or mine else Color(0.74, 0.76, 0.82))
	draw_rect(Rect2(at + r.position - Vector2(2, 1), r.size + Vector2(3, 2)), Color(DARK, 0.62))
	Pix.text(self, at + r.position, w.title(i), bright)


func _star(p: Vector2, col: Color) -> void:
	for r: Rect2 in [Rect2(0, -4, 1, 3), Rect2(-1, -2, 3, 1), Rect2(-4, -1, 9, 1), Rect2(-3, 0, 7, 1), Rect2(-2, 1, 5, 1), Rect2(-3, 2, 3, 1), Rect2(1, 2, 3, 1), Rect2(-3, 3, 2, 1), Rect2(2, 3, 2, 1)]:
		draw_rect(Rect2(p + r.position, r.size), col)


## A runway in two pieces, with a hole between them.
func _broken(p: Vector2) -> void:
	draw_rect(Rect2(p - Vector2(1, 4), Vector2(3, 3)), DARK)
	draw_rect(Rect2(p + Vector2(-1, 2), Vector2(3, 3)), DARK)
	draw_rect(Rect2(p - Vector2(2, 1), Vector2(5, 3)), Pix.FIRE)
	draw_rect(Rect2(p - Vector2(1, 0), Vector2(3, 1)), Pix.GOLD)


## A factory: a hall and a chimney. Working ones smoke, burnt ones are crossed out.
func chimney(p: Vector2, works: bool) -> void:
	draw_rect(Rect2(p - Vector2(1, 6), Vector2(11, 12)), Color(DARK, 0.9))
	var col := Color(0.95, 0.88, 0.72) if works else Color(0.42, 0.43, 0.48)
	draw_rect(Rect2(p + Vector2(0, 1), Vector2(9, 4)), col)
	draw_rect(Rect2(p + Vector2(1, -3), Vector2(2, 4)), col)
	draw_rect(Rect2(p + Vector2(5, -1), Vector2(2, 2)), col)
	if works:
		var k := int(t * 3.0) % 3
		draw_rect(Rect2(p + Vector2(1 + k, -5), Vector2(2, 1)), Color(1, 1, 1, 0.8))
		draw_rect(Rect2(p + Vector2(3 + k, -4), Vector2(2, 1)), Color(1, 1, 1, 0.5))
	else:
		for k in 9:
			draw_rect(Rect2(p + Vector2(k, 4 - k), Vector2.ONE), Pix.RED)
			draw_rect(Rect2(p + Vector2(k, k - 4), Vector2.ONE), Pix.RED)


## Ships on their way to it, from both sides, and a red alarm round it.
func _coming(p: Vector2) -> void:
	var far := 21.0 - fmod(t * 5.0, 6.0)
	var ring := 8.0 + floorf(fmod(t * 1.4, 1.0) * 9.0)
	var c := Color(Pix.RED, 1.0 - (ring - 8.0) / 12.0)
	for s: float in [-1.0, 1.0]:
		draw_rect(Rect2(p.x - ring + 2, p.y + s * ring, ring * 2.0 - 3, 1), c)
		draw_rect(Rect2(p.x + s * ring, p.y - ring + 2, 1, ring * 2.0 - 3), c)
	for s: float in [-1.0, 1.0]:
		var q := p + Vector2(s * far, 3.0 * s).round()
		draw_rect(Rect2(q - Vector2(4, 2), Vector2(9, 5)), Color(DARK, 0.8))
		draw_rect(Rect2(q - Vector2(3, 0), Vector2(7, 2)), Pix.RED)
		draw_rect(Rect2(q - Vector2(1, 2), Vector2(3, 2)), Pix.RED)


# ---------------------------------------------------------------- the panel

func _name_of_it(p: Vector2) -> float:
	var mine := w.ours(sel)
	Pix.text(self, p, w.title(sel), Pix.PAPER, 2)
	Pix.text(self, p + Vector2(0, 21), "OURS" if mine else "THEIRS", BLUE if mine else Pix.RED)
	Pix.text(self, p + Vector2(SIDE - 16, 21), LAND[w.area(sel)], Pix.DIM, 1, 2)
	return p.y + 34.0


func _row(x: float, y: float, what: String, how: String, col := Pix.PAPER) -> void:
	Pix.text(self, Vector2(x, y), what, Pix.DIM)
	Pix.text(self, Vector2(x + SIDE - 16.0, y), how, col, 1, 2)


func _about(p: Vector2) -> void:
	var q: Dictionary = w.d.isles[sel]
	var mine := w.ours(sel)
	var y := _name_of_it(p)
	Pix.text(self, Vector2(p.x, y), "GUNS", Pix.DIM)
	Pix.bar(self, Vector2(p.x + SIDE - 16.0 - 99.0, y + 1), 20, clampf(float(q.guns), 0.05, 1.0), BLUE if mine else Pix.RED)
	y += 11.0
	_row(p.x, y, "RUNWAY", "READY" if w.strip_ok(sel) else ("BROKEN, 1 DAY" if float(q.strip) > 0.0 else "BROKEN, 2 DAYS"), Pix.PAPER if w.strip_ok(sel) else Pix.FIRE)
	y += 11.0
	_row(p.x, y, "FACTORY", ["NONE", "WORKS FOR US" if mine else "WORKS FOR THEM", "BURNT DOWN"][int(q.works)], [Pix.DIM, Pix.GREEN if mine else Pix.FIRE, Pix.DIM][int(q.works)])
	y += 11.0
	for line: Array in _notes(q, mine):
		Pix.text(self, Vector2(p.x, y), line[0], line[1])
		y += 11.0
	y += 2.0
	if not w.over():
		var what := _hint(mine)
		for l in Pix.wrap(what[0], 29):
			Pix.text(self, Vector2(p.x, y), l, what[1])
			y += 10.0
	var near := Pix.wrap("BESIDE " + ", ".join(w.beside(sel).map(w.title)), 29)
	if y + 4.0 + near.size() * 10.0 < beside.y + WIDE - 104.0:                # (if there is room)
		y += 4.0
		for l in near:
			Pix.text(self, Vector2(p.x, y), l, Pix.DIM)
			y += 10.0
	_the_war(p, y + 5.0)


## What is special about it.
func _notes(q: Dictionary, mine: bool) -> Array:
	var out := []
	if q.head:
		out.append(["THEIR HEADQUARTERS", Pix.FIRE])
	if w.cut_off(sel):
		out.append(["CUT OFF: WEAKER EVERY DAY", Pix.RED if mine else Pix.GREEN])
	if int(w.d.raid) == sel:
		out.append(["ENEMY SHIPS OFF THE COAST", Pix.RED])
	return out


## What can be done here, and with which button.
func _hint(mine: bool) -> Array:
	if int(w.d.raid) == sel:
		return ["%s: DEFEND IT" % Main.key("ok"), Pix.GOLD]
	if mine:
		return ["%s: WAIT A DAY, REPAIR" % Main.key("ok"), Pix.PAPER]
	if not w.plans(sel).is_empty():
		return ["%s: PLAN THE ATTACK" % Main.key("ok"), Pix.GOLD]
	return ["OUT OF REACH. TAKE AN ISLAND BESIDE IT FIRST", Pix.DIM]


## The lower half: how the war stands, and the last night.
func _the_war(p: Vector2, y: float) -> void:
	var low := beside.y + WIDE - 6.0
	y = maxf(y, low - 96.0)
	draw_rect(Rect2(p.x, y, SIDE - 16, 1), Color(Pix.FIRE, 0.8))
	y += 6.0
	var us := w.count(Isles.OURS)
	for i in Isles.MANY:                              # one square for each island
		draw_rect(Rect2(p.x + i * 9.0, y, 7, 7), BLUE if i < us else RED.darkened(0.1))
	Pix.text(self, Vector2(p.x + SIDE - 16.0, y - 1.0), "%d OURS, %d THEIRS" % [us, w.count(Isles.THEIRS)], Pix.PAPER, 1, 2)
	y += 13.0
	var n := w.factories(Isles.THEIRS)
	_row(p.x, y, "%d FACTOR%s" % [n, "Y" if n == 1 else "IES"], ["FEW ATTACKS", "SOME ATTACKS", "MANY ATTACKS", "MANY ATTACKS"][mini(n, 3)], [Pix.GREEN, Pix.PAPER, Pix.FIRE, Pix.RED][mini(n, 3)])
	y += 14.0
	if not news.is_empty():
		Pix.text(self, Vector2(p.x, y), "LAST NIGHT" if int(w.d.day) > 1 else "HOW IT GOES", Pix.DIM)
		y += 11.0
	for l: Array in news:
		for one in Pix.wrap(l[0], 29):
			if y > low - 8.0:
				return
			Pix.text(self, Vector2(p.x, y), one, shade(l[1]))
			y += 10.0


static func shade(how: String) -> Color:
	return {"good": Pix.GREEN, "bad": Color(1.0, 0.45, 0.38)}.get(how, Pix.PAPER)


## The plans for this island, the chosen one with what it means.
func _orders(p: Vector2) -> void:
	var y := _name_of_it(p) + 1.0
	for i in plans.size():
		var on := i == plan
		var what: String = plans[i]
		var text: String = Isles.PLANS[what].name if Isles.PLANS.has(what) else what
		Pix.panel(self, Rect2(p.x, y, SIDE - 16, 15), Color(Pix.FIRE, 0.92) if on else Color(0.10, 0.12, 0.20, 0.9))
		Pix.text(self, Vector2(p.x + 6, y + 4), text, Color.WHITE if on else Pix.PAPER)
		y += 18.0
	y += 3.0
	var it: String = plans[plan]
	var lines := Pix.wrap(Isles.PLANS[it].text if Isles.PLANS.has(it) else "Give this war up and begin another one, on other islands.", 29)
	for l in lines:
		Pix.text(self, Vector2(p.x, y), l, Color(0.86, 0.88, 0.94))
		y += 10.0
	y += 5.0
	for l: Array in _where_from(it):
		for one in Pix.wrap(l[0], 29):
			Pix.text(self, Vector2(p.x, y), one, l[1])
			y += 10.0
		y += 2.0


## From which island we start, and what happens to the one we leave alone.
func _where_from(it: String) -> Array:
	var out := []
	if Isles.PLANS.has(it) and it != "wait":
		var b := w.base_for(sel)
		if it == "low" or it == "sea":
			out.append(["YOU START IN THE AIR", Pix.GOLD])
		elif w.strip_ok(b):
			out.append(["YOU START FROM %s" % w.title(b), Pix.GOLD])
		else:
			out.append(["THE RUNWAY ON %s IS BROKEN: YOU START IN THE AIR" % w.title(b), Pix.FIRE])
	if int(w.d.raid) >= 0 and int(w.d.raid) != sel and Isles.PLANS.has(it):
		out.append(["%s IS LEFT TO COMMAND THEN. CHANCES: %d%%" % [w.title(int(w.d.raid)), roundi(w.alone(int(w.d.raid)) * 100.0)], Color(1.0, 0.45, 0.38)])
	return out


## Really give it up?
func _sure(p: Vector2) -> void:
	var y := p.y
	Pix.text(self, Vector2(p.x, y), "SURE?", Pix.PAPER, 2)
	y += 26.0
	for l in Pix.wrap("THIS WAR IS LOST FOR GOOD.", 29):
		Pix.text(self, Vector2(p.x, y), l, Color(1.0, 0.45, 0.38))
		y += 10.0
	y += 8.0
	for i in plans.size():
		var on := i == plan
		Pix.panel(self, Rect2(p.x, y, SIDE - 16, 15), Color(Pix.FIRE, 0.92) if on else Color(0.10, 0.12, 0.20, 0.9))
		Pix.text(self, Vector2(p.x + 6, y + 4), plans[i], Color.WHITE if on else Pix.PAPER)
		y += 18.0
