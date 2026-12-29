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
## The rows of the pages that aren't plans (isles.gd: PLANS): what they are called, and what they mean.
const WORDS := {
	"build": ["BUILD DEFENSES", "Guns, launchers, a radar and power for this island, placed by you. It takes no day."],
	"above": ["LOOK FROM ABOVE", "Our satellite sees every gun on this island, and what they reach."],
	"send": ["SEND SUPPLIES", "One route leaves every island. Set it once: every night it takes along what is lying here."],
	"rebuild": ["REBUILD THE FACTORY", "Four crates. In two days it makes crates again."],
	"rocket": ["LAUNCH THE ROCKET", "A satellite, supplies from above, or the small shuttle. It goes up at first light: the day is still yours."],
	"fly": ["FLY IT YOURSELF", "You launch it, and you bring home what comes home. Land it, and the next rocket is ready a day sooner."],
	"plane": ["FLY BESIDE THEM", "In a plane of your choice, over the open water between the two islands."],
	"auk": ["TAKE GREAT AUK", "The last battleship. Guns, flak and wheel are yours, and command loads three times as much. What breaks on her stays broken until the dock has mended it."],
	"leave": ["LEAVE IT TO COMMAND", "It goes up while you do something else. But they land it only every other time, and what they leave up there lasts a day less."],
	"go": ["GO", "On to the plane."],
	"stay": ["NOTHING LEAVES", "Everything stays on this island."],
	"auto": ["COMMAND DECIDES", "Oil to the refinery, fuel to the launch site, crates to the front. For all islands."],
}

var w: Isles
var sel := 0
var t := 0.0
var page := "isles"
var news: Array = []              # what happened last: [text, "good" / "bad" / "plain"]
var plans: Array = []             # on the page "orders": what can be done here, and which of it is chosen
var plan := 0
var extras: Array = []            # what the attack is given on the way: Supply.SUPPORT
var left_over := 99.0             # so much room is left below the words of an order (the control test looks at it)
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
	if w.hit() >= 0:
		return w.hit()
	if int(w.d.bombers) >= 0:
		return int(w.d.bombers)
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
		if int(w.d.isles[i].works) > 0 or w.d.isles[i].gives != "":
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
	for r: Array in Supply.routes(w):
		_convoy(int(r[0]), int(r[1]))
	for i in w.d.isles.size():                        # what feeds their islands at the front: we can go after it
		if not w.ours(i) and w.front(i) and Supply.feeds(w, i) >= 0:
			_convoy(Supply.feeds(w, i), i, true)
	for i in w.d.isles.size():
		if i != sel:
			_island(i)
	_island(sel)
	Pix.panel(self, Rect2(beside - Vector2(0, 2), Vector2(SIDE, WIDE + 4)), Color(0.05, 0.06, 0.11, 0.92))
	if page == "isles":
		_about(beside + Vector2(8, 6))
	elif page in ["orders", "with", "route", "how", "load", "beside"]:
		_orders(beside + Vector2(8, 6))
	else:
		_sure(beside + Vector2(8, 6))


## The line on top: which war, which day; or who is coming.
func _head() -> void:
	var hit := w.hit()
	var y := at.y - 16.0
	if hit >= 0:
		var on := fmod(t, 1.0) < 0.6
		draw_rect(Rect2(at.x - 2, y - 4, WIDE + SIDE + 10, 14), Color(0.62, 0.10, 0.08, 0.95 if on else 0.75))
		Pix.text(self, Vector2(at.x + 4, y - 1), ("THEY ARE COMING FOR %s" if int(w.d.raid_in) <= 1 else "IN TWO DAYS THEY COME FOR %s") % w.title(hit), Color.WHITE)
		Pix.text(self, Vector2(beside.x + SIDE - 6, y - 1), "ITS CHANCES WITHOUT YOU: %d%%" % roundi(w.alone(hit) * 100.0), Color(1.0, 0.86, 0.80), 1, 2)
	else:
		var soon := w.next_hit()                      # (OWL has found it out)
		Pix.text(self, Vector2(at.x, y - 1), "IN %d DAYS THEY COME FOR %s" % [w.next_in(), w.title(soon)] if soon >= 0 else ("ISLAND WAR" if int(w.d.no) < 2 else "ISLAND WAR %d" % int(w.d.no)), Pix.PAPER if soon < 0 else Pix.FIRE)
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


## What is under way between two islands of ours: small crates, running from one to the other.
func _convoy(a: int, b: int, theirs := false) -> void:
	var p := dot(a)
	var d := dot(b) - p
	var many := maxi(int(d.length() / 26.0), 1)
	var from := isle_has(a) or theirs
	for i in many:
		var q := (p + d * ((i + fmod(t * 0.35, 1.0)) / many)).round()
		draw_rect(Rect2(q - Vector2(2, 2), Vector2(5, 5)), DARK)
		draw_rect(Rect2(q - Vector2(1, 1), Vector2(3, 3)), (Color(1.0, 0.42, 0.34) if theirs else Pix.GOLD) if from else Color(0.55, 0.60, 0.70))


## Is there anything lying here that could leave?
func isle_has(i: int) -> bool:
	var q: Dictionary = w.d.isles[i]
	return int(q.crates) + int(q.oil) + int(q.fuel) > 0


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
		chimney(_stack(i), int(q.works) == 1, float(q.fit) >= 1.0)
	elif q.gives != "":
		sign_of(q.gives, _stack(i), float(q.fit) >= 1.0)
	if w.hit() == i:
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


## An oil field (a derrick), a refinery (a tower and a tank) or the launch site (a rocket).
func sign_of(what: String, p: Vector2, works: bool) -> void:
	draw_rect(Rect2(p - Vector2(1, 6), Vector2(11, 12)), Color(DARK, 0.9))
	var col := Color(0.95, 0.88, 0.72) if works else Color(0.42, 0.43, 0.48)
	var parts: Array = {
		"oil": [Rect2(4, -5, 1, 2), Rect2(3, -3, 3, 1), Rect2(3, -2, 1, 3), Rect2(5, -2, 1, 3), Rect2(2, 1, 5, 1), Rect2(2, 2, 1, 3), Rect2(6, 2, 1, 3), Rect2(4, 2, 1, 3)],
		"refinery": [Rect2(1, -4, 2, 9), Rect2(4, 1, 5, 4), Rect2(5, 0, 3, 1), Rect2(3, -2, 3, 1), Rect2(5, -2, 1, 2)],
		"launch": [Rect2(4, -5, 1, 1), Rect2(3, -4, 3, 6), Rect2(2, 0, 1, 3), Rect2(6, 0, 1, 3), Rect2(1, 4, 7, 1)],
	}[what]
	for r: Rect2 in parts:
		draw_rect(Rect2(p + r.position, r.size), col)
	if what == "launch" and works:
		draw_rect(Rect2(p + Vector2(3, 2 + int(t * 4.0) % 2), Vector2(3, 1)), Pix.FIRE)


## A factory: a hall and a chimney. Working ones smoke, burnt ones are crossed out.
func chimney(p: Vector2, works: bool, smokes := true) -> void:
	draw_rect(Rect2(p - Vector2(1, 6), Vector2(11, 12)), Color(DARK, 0.9))
	var col := Color(0.95, 0.88, 0.72) if works else Color(0.42, 0.43, 0.48)
	draw_rect(Rect2(p + Vector2(0, 1), Vector2(9, 4)), col)
	draw_rect(Rect2(p + Vector2(1, -3), Vector2(2, 4)), col)
	draw_rect(Rect2(p + Vector2(5, -1), Vector2(2, 2)), col)
	if works and not smokes:
		return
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
	Pix.text(self, Vector2(p.x, y), "GUNS" if not mine else "DEFENSES", Pix.DIM)
	Pix.bar(self, Vector2(p.x + SIDE - 16.0 - 99.0, y + 1), 20, clampf(float(q.guns), 0.05, 1.0), BLUE if mine else Pix.RED)
	y += 11.0
	_row(p.x, y, "RUNWAY", ["READY", "HARD, READY", "VERY HARD, READY"][int(q.tarmac)] if w.strip_ok(sel) else ("BROKEN, 1 DAY" if w.days(sel, "strip") == 1 else "BROKEN, 2 DAYS"), Pix.PAPER if w.strip_ok(sel) else Pix.FIRE)
	y += 11.0
	var next := w.sky_name(sel, 1)
	_row(p.x, y, "WEATHER", w.sky_name(sel) + (", THEN %s" % next if next != w.sky_name(sel) else ", TOMORROW TOO"), Pix.PAPER if w.sky(sel) == "clear" else Pix.GOLD)
	y += 11.0
	if int(q.hangar) > 0:
		_row(p.x, y, "HANGARS", "%d JETS" % (Supply.JETS + int(q.hangar)))
		y += 11.0
	if int(q.works) > 0:
		if int(q.works) == 1 and float(q.fit) < 1.0:
			_row(p.x, y, "FACTORY", "READY IN %d DAY%s" % [w.days(sel, "fit"), "S" if w.days(sel, "fit") > 1 else ""], Pix.PAPER)
		else:
			_row(p.x, y, "FACTORY", ["", "WORKS FOR US" if mine else "WORKS FOR THEM", "BURNT DOWN"][int(q.works)], [Pix.DIM, Pix.GREEN if mine else Pix.FIRE, Pix.DIM][int(q.works)])
		y += 11.0
	if q.gives != "":
		_row(p.x, y, {"oil": "OIL FIELD", "refinery": "REFINERY", "launch": "LAUNCH SITE"}[q.gives], ("WORKS" if mine else "THEIRS") if float(q.fit) >= 1.0 else "BROKEN", (Pix.GREEN if mine else Pix.FIRE) if float(q.fit) >= 1.0 else Pix.DIM)
		y += 11.0
	if mine:
		var some := []
		for what: String in ["crates", "oil", "fuel"]:
			if int(q[what]) > 0 or what == "crates":
				some.append("%d %s" % [int(q[what]), what.to_upper()])
		_row(p.x, y, "STORE", ", ".join(some), Pix.GOLD)
		y += 11.0
		_row(p.x, y, "SENDS TO", w.title(int(q.route)) if int(q.route) in Supply.ways(w, sel) else "NOBODY", Pix.PAPER if int(q.route) in Supply.ways(w, sel) else Pix.DIM)
		y += 11.0
		if not Supply.lit(w, sel):
			Pix.text(self, Vector2(p.x, y), "NOT ENOUGH POWER", Pix.RED)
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
	if y + 4.0 + near.size() * 10.0 < beside.y + WIDE - 118.0:                # (if there is room)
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
		out.append(["CUT OFF: NO SUPPLIES COME" if mine else "CUT OFF: WEAKER EVERY DAY", Pix.RED if mine else Pix.GREEN])
	if int(w.d.bombers) == sel and Supply.may_run(w):
		out.append(["BOMBERS COME AT FIRST LIGHT", Pix.RED])
	if w.hit() == sel:
		out.append([("ENEMY SHIPS OFF THE COAST" if int(w.d.raid_in) <= 1 else "THEY COME IN TWO DAYS") + (", AT NIGHT" if w.d.dark else ""), Pix.RED])
		if int(w.d.seen_to) >= int(w.d.day):
			out.append(["OWL HAS COUNTED %d SHIPS" % int(w.d.force), Pix.GOLD])
	elif w.next_hit() == sel:
		out.append(["OWL: THEY COME HERE NEXT", Pix.FIRE])
		out.append(["IN %d DAYS, %d SHIPS%s" % [w.next_in(), w.next_force(), ", AT NIGHT" if w.d.next_dark else ""], Pix.FIRE])
	return out


## What can be done here, and with which button.
func _hint(mine: bool) -> Array:
	if w.plans(sel).has("sea"):
		return ["%s: DEFEND IT" % Main.key("ok"), Pix.GOLD]
	if mine:
		return ["%s: BUILD, SEND, WAIT" % Main.key("ok") if not _rocket_waits() else "%s: THE ROCKET IS READY" % Main.key("ok"), Pix.PAPER if not _rocket_waits() else Pix.GOLD]
	if not w.plans(sel).is_empty():
		return ["%s: PLAN THE ATTACK" % Main.key("ok"), Pix.GOLD]
	if int(w.d.sky_ours) > 0:
		return ["%s: LOOK FROM ABOVE" % Main.key("ok"), Pix.PAPER]
	return ["OUT OF REACH. TAKE AN ISLAND BESIDE IT FIRST", Pix.DIM]


## Can anything be launched from here today?
func _rocket_waits() -> bool:
	return w.plans(sel).any(func(what: String) -> bool: return what in Supply.CARRIES)


## The lower half: how the war stands, and the last night.
func _the_war(p: Vector2, y: float) -> void:
	var low := beside.y + WIDE - 6.0
	y = maxf(y, low - 108.0)
	draw_rect(Rect2(p.x, y, SIDE - 16, 1), Color(Pix.FIRE, 0.8))
	y += 6.0
	var us := w.count(Isles.OURS)
	for i in Isles.MANY:                              # one square for each island
		draw_rect(Rect2(p.x + i * 9.0, y, 7, 7), BLUE if i < us else RED.darkened(0.1))
	Pix.text(self, Vector2(p.x + SIDE - 16.0, y - 1.0), "%d OURS, %d THEIRS" % [us, w.count(Isles.THEIRS)], Pix.PAPER, 1, 2)
	y += 13.0
	var n := w.factories(Isles.THEIRS)
	_row(p.x, y, "%d FACTOR%s" % [n, "Y" if n == 1 else "IES"], ["FEW ATTACKS", "SOME ATTACKS", "MANY ATTACKS", "MANY ATTACKS"][mini(n, 3)], [Pix.GREEN, Pix.PAPER, Pix.FIRE, Pix.RED][mini(n, 3)])
	y += 11.0
	var sky := _sky()
	_row(p.x, y, sky[0], sky[1], sky[2])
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


## The satellites, or how it stands with the next rocket.
func _sky() -> Array:
	if int(w.d.sky_theirs) > 0:
		return ["THEIR SATELLITE", "SEES US", Pix.RED]
	if int(w.d.sky_ours) > 0:
		return ["OUR SATELLITE", "%d MORE DAY%s" % [int(w.d.sky_ours), "" if int(w.d.sky_ours) == 1 else "S"], Pix.GREEN]
	var i := Supply.pad(w)
	if i < 0:
		return ["ROCKET", "NO LAUNCH SITE", Pix.DIM]
	if not w.ours(i):
		return ["LAUNCH SITE", w.title(i), Pix.FIRE]
	var why := Supply.why_no_launch(w)
	if why == "":
		return ["ROCKET", "READY", Pix.GREEN]
	if int(w.d.day) < int(w.d.pad):
		return ["ROCKET", "IN %d DAY%s" % [int(w.d.pad) - int(w.d.day), "S" if int(w.d.pad) - int(w.d.day) > 1 else ""], Pix.PAPER]
	return ["ROCKET", "FUEL %d OF %d" % [int(w.d.isles[i].fuel), Supply.LAUNCH] if float(w.d.isles[i].fit) >= 1.0 else "SITE IS BROKEN", Pix.PAPER]


## What a row of these pages is called.
func label(what: String) -> String:
	if Isles.PLANS.has(what):
		return Isles.PLANS[what].name
	if Supply.SUPPORT.has(what):
		return Supply.SUPPORT[what].name
	if what.is_valid_int():                           # the route to this island
		return w.title(int(what))
	return WORDS[what][0] if WORDS.has(what) else what


func _meaning(what: String) -> String:
	if Isles.PLANS.has(what):
		return Isles.PLANS[what].text
	if Supply.SUPPORT.has(what):
		return Supply.SUPPORT[what].text
	if what.is_valid_int():
		var risk := Supply.risk(w, sel, int(what))
		return "Every night up to 4 crates, 3 oil and 3 fuel. %s" % ("Safe: no enemy beside it." if risk <= 0.0 else ("A coast gun watches the way: %d%% get lost." if risk < Supply.SUNK else "Beside the enemy %d%% get lost. A coast gun would help.") % roundi(risk * 100.0))
	return WORDS[what][1] if WORDS.has(what) else "Give this war up and begin another one, on other islands."


static func shade(how: String) -> Color:
	return {"good": Pix.GREEN, "bad": Color(1.0, 0.45, 0.38)}.get(how, Pix.PAPER)


## The plans for this island, the chosen one with what it means.
func _orders(p: Vector2) -> void:
	var y := _name_of_it(p) + 1.0
	var from := w.base_for(sel)
	if page == "with":                                # what the attack can be given on the way
		Pix.text(self, Vector2(p.x, y), "%d CRATES ON %s" % [int(w.d.isles[from].crates) - _spent(), w.title(from)], Pix.GOLD)
		y += 13.0
	elif page == "route":
		Pix.text(self, Vector2(p.x, y), "WHERE TO, EVERY NIGHT?", Pix.GOLD)
		y += 13.0
	var row := 17.0 if plans.size() < 7 else (15.0 if plans.size() < 8 else 13.0)
	var high := minf(row, 15.0)
	for i in plans.size():
		var on := i == plan
		var what: String = plans[i]
		Pix.panel(self, Rect2(p.x, y, SIDE - 16, high), Color(Pix.FIRE, 0.92) if on else Color(0.10, 0.12, 0.20, 0.9))
		if Supply.SUPPORT.has(what):                  # a box to tick, and its price
			draw_rect(Rect2(p.x + 5, y + 4, 7, 7), Color(0.02, 0.03, 0.06))
			if extras.has(what):
				draw_rect(Rect2(p.x + 6, y + 5, 5, 5), Pix.GREEN)
			Pix.text(self, Vector2(p.x + 17, y + 4), label(what), Color.WHITE if on else Pix.PAPER)
			Pix.text(self, Vector2(p.x + SIDE - 21, y + 4), str(int(Supply.SUPPORT[what].cost)), Color.WHITE if on else Pix.GOLD, 1, 2)
		else:
			Pix.text(self, Vector2(p.x + 6, y + 4 - (15.0 - high) * 0.5), label(what), Color.WHITE if on else Pix.PAPER)
			if page == "route" and (what == "auto" and w.d.auto_routes or not w.d.auto_routes and (what == str(int(w.d.isles[sel].route)) or what == "stay" and int(w.d.isles[sel].route) < 0)):
				Pix.text(self, Vector2(p.x + SIDE - 21, y + 4), "NOW", Color.WHITE if on else Pix.GREEN, 1, 2)
		y += row
	y += 4.0
	var it: String = plans[plan]
	var notes := _where_from(it)
	var need := 5.0
	for l: Array in notes:
		need += Pix.wrap(l[0], 29).size() * 10.0 + 2.0
	for l in _that_fits(_meaning(it), beside.y + WIDE - y - need):
		Pix.text(self, Vector2(p.x, y), l, Color(0.86, 0.88, 0.94))
		y += 10.0
	y += 5.0
	for l: Array in notes:
		for one in Pix.wrap(l[0], 29):
			Pix.text(self, Vector2(p.x, y), one, l[1])
			y += 10.0
		y += 2.0
	left_over = beside.y + WIDE + 2.0 - y


## So many whole sentences of it as there is room for, in lines. (What an order costs and what it means today stands below, and that has to be seen.)
func _that_fits(words: String, room: float) -> PackedStringArray:
	var all := words.split(". ", false)
	for n in range(all.size(), 0, -1):
		var some := ". ".join(all.slice(0, n))
		var lines := Pix.wrap(some if some.ends_with(".") or some.ends_with("?") else some + ".", 29)
		if lines.size() * 10.0 <= room:
			return lines
	return PackedStringArray()


## Crates that the ticked boxes cost.
func _spent() -> int:
	var n := 0
	for k: String in extras:
		n += int(Supply.SUPPORT[k].cost)
	return n


## From which island we start, and what happens to the one we leave alone.
func _where_from(it: String) -> Array:
	var out := []
	if it == "rocket":
		return [["IT TAKES NO DAY", Pix.GREEN]]
	if it in Supply.CARRIES:
		var cost := Supply.price(w, it)
		out.append(["IT COSTS %d FUEL%s, NO DAY" % [cost[0], " AND %d CRATES" % cost[1] if cost[1] > 0 else ""], Pix.GOLD])
		if Supply.why_no_launch(w, it) != "":
			out.append([Supply.why_no_launch(w, it), Color(1.0, 0.45, 0.38)])
		elif it == "shuttle":
			out.append(["THEIR SATELLITE IS UP THERE" if int(w.d.sky_theirs) > 0 else ("ONE STANDS READY" if Supply.has_shuttle(w) else "IT HAS TO BE BUILT FIRST"), Pix.BLUE])
		if it == "lift":
			out.append(["THEY COME DOWN ON %s" % w.title(Supply.lift_to(w)), Pix.GOLD])
		return out
	if it == "auk":
		var why := Supply.why_no_auk(w)
		out.append([why if why != "" else "SHE BURNS %d FUEL, WE HAVE %d" % [Supply.AUK, Supply.all_fuel(w)], Pix.GOLD if why == "" else Color(1.0, 0.45, 0.38)])
		out.append(["HER HULL: %d%%" % roundi(float(w.d.auk) * 100.0), Pix.BLUE])
		if w.d.big:
			out.append(["BEHEMOTH IS OUT THERE", Color(1.0, 0.45, 0.38)])
	if it in ["escort", "plane", "auk"]:
		var all := Supply.load_of(w, sel, true) if it != "auk" else Supply.auk_load(w, sel)
		for k: String in (all[1] if not all.is_empty() else {}):
			out.append(["%d %s TO %s" % [int(all[1][k]), k.to_upper(), w.title(all[0])], Pix.GOLD])
	elif it == "hunt":
		out.append(["THEY COME FROM %s" % w.title(Supply.feeds(w, sel)), Pix.GOLD])
	elif it == "bring":
		var all := Supply.by_air(w, sel)
		return [["%d CRATES FROM %s" % [int(all[1]), w.title(all[0])], Pix.GOLD], ["YOU START FROM THERE", Pix.GOLD], ["IT TAKES NO DAY", Pix.GREEN]] if not all.is_empty() else []
	if it == "move":
		return [["A GUN FROM %s" % w.title(Supply.claw_from(w, sel)), Pix.GOLD], ["YOU START FROM THERE", Pix.GOLD], ["IT TAKES NO DAY", Pix.GREEN]]
	if it == "drill":
		return [["IT TAKES NO DAY", Pix.GREEN]]
	if it == "guns":
		out.append(["%d SHIPS, ONE MORE THAN USUAL" % (int(w.d.force) + 1), Pix.GOLD])
		out.append_array(_in_the_air(it))
		return out
	if it == "wait" and Supply.pad(w) == sel and Supply.why_no_launch(w) != "":
		out.append([Supply.why_no_launch(w), Pix.GOLD])
	if Isles.PLANS.has(it) and it != "wait":
		var b := w.base_for(sel)
		if it == "low" or it == "sea":
			out.append(["YOU START IN THE AIR", Pix.GOLD])
		elif w.strip_ok(b):
			if b != sel:
				out.append(["YOU START FROM %s" % w.title(b), Pix.GOLD])
		else:
			out.append(["THE RUNWAY ON %s IS BROKEN: YOU START IN THE AIR" % w.title(b), Pix.FIRE])
	if Isles.PLANS.has(it) and it != "wait":
		out.append_array(_in_the_air(it))
	if it == "intercept":
		out.append(["WITHOUT YOU THE GUNS STOP %d%%" % roundi(w.umbrella(sel) * 100.0), Pix.GOLD])
	if it in ["hunt", "escort", "intercept", "plane", "auk"]:
		out.append(["IT TAKES NO DAY", Pix.GREEN])
	elif w.hit() >= 0 and w.hit() != sel and int(w.d.raid_in) <= 1 and Isles.PLANS.has(it):
		out.append(["%s IS LEFT TO COMMAND THEN. CHANCES: %d%%" % [w.title(w.hit()), roundi(w.alone(w.hit()) * 100.0)], Color(1.0, 0.45, 0.38)])
	return out


## What the weather and the night mean for this order.
func _in_the_air(it: String) -> Array:
	var out := []
	var sky := w.sky(sel)
	if sky != "clear":
		out.append(["%s: %s" % [w.sky_name(sel), "FEW FIGHTERS FLY" if sky == "storm" else "THEY SEE HALF AS FAR"], Pix.BLUE])
	if it in ["sea", "beach", "guns"] and w.d.dark:
		out.append(["THEY COME AT NIGHT. OUR RADAR SEES THEM" if Supply.eyes(w, sel) else "THEY COME AT NIGHT. OUR GUNS NEED A RADAR", Pix.GREEN if Supply.eyes(w, sel) else Pix.FIRE])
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
