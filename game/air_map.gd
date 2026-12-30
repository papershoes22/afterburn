class_name AirMap
extends Control
## The big map that opens in flight: where we are, where the runways are, whose they are, how far and which way. We are in its middle, north is
## up, and as the world repeats, whatever is shown is the nearest of its kind. The land comes from chart.gdshader, like on the war's map.

const WIDE := 222.0               # in the lettering's pixels, for a little more than the whole world
const PER := 150.0                # metres for one of them
const SIDE := 188.0
const DARK := Color(0.04, 0.05, 0.09)
const BLUE := Color(0.36, 0.68, 1.0)
const RED := Color(0.93, 0.25, 0.20)
const WAYS: Array[String] = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
const TOWNS := {"city": "PORT VESPER", "safran": "SAFRAN", "koldvik": "KOLDVIK", "mokara": "MOKARA", "trench": "MARIANA TRENCH"}

var g: Game
var t := 0.0
var chart: ColorRect
var at := Vector2.ZERO            # the map's upper left corner, and the list's
var beside := Vector2.ZERO
var here := Vector3.ZERO
var fields: Array = []            # airfields(), nearest first
var names: Array = []             # [text, where, colour]: what found room


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	chart = ColorRect.new()
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://chart.gdshader")
	sm.set_shader_parameter("world_map", World.world_tex)
	sm.set_shader_parameter("cover_map", World.cover_tex)
	sm.set_shader_parameter("per", PER)
	sm.set_shader_parameter("size", Vector2(WIDE, WIDE))
	sm.set_shader_parameter("corner", Vector2(World.LEFT, World.TOP))
	chart.material = sm
	chart.size = Vector2(WIDE, WIDE)
	chart.show_behind_parent = true
	chart.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(chart)
	visible = false


# ---------------------------------------------------------------- what there is

## Every runway of this sortie, the nearest copy of each: {name, at, ours, home (we can land, repair and reload there), whole}.
static func airfields(g: Game) -> Array:
	var me := g.player.position
	var out := []
	if g.data.has("isle"):
		var isle: Dictionary = g.data.isle
		var ours := {}
		for q: Array in g.beach.our_runways():
			ours[q[0]] = true
		var seen := {}
		for q: Array in [[g.data.home, Isles.OURS, not isle.nowhere and g.data.home != g.data.get("ruined", "")]] + isle.others + [[g.data.near, Isles.OURS if ours.has(g.data.near) or g.beach.taken or not isle.plan in ["blind", "cut", "low", "raid", "hunt"] else Isles.THEIRS, not g.beach.runway_gone()]]:
			if not seen.has(q[0]):
				seen[q[0]] = true
				out.append({"name": Isles.NAMES[q[0]][0], "at": World.near(Stage.site_at(q[0]), me), "ours": int(q[1]) == Isles.OURS, "home": ours.has(q[0]), "whole": bool(q[2])})
	else:
		out.append({"name": Sorties.home_name(g.home_at), "at": World.near(g.field, me), "ours": true, "home": true, "whole": g.strip.visible})
		var n := 0
		var mid := Vector3.ZERO
		for f in g.foes:
			if f.type == "runway" and f.side == 1 and f.alive():
				n += 1
				mid += f.position
		if n > 0:
			out.append({"name": "THEIR AIRFIELD", "at": World.near(mid / n, me), "ours": false, "home": false, "whole": n > 2})
	for q: Dictionary in out:
		q["far"] = Vector2(q.at.x - me.x, q.at.z - me.z).length()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.far < b.far)
	return out


## Which way from here, as eight points of the compass.
static func compass(d: Vector2) -> String:
	return WAYS[posmod(roundi(atan2(d.x, -d.y) / (TAU / 8.0)), 8)]


static func km(m: float) -> String:
	return "%.1f KM" % (m / 1000.0)


# ---------------------------------------------------------------- the page

func open(game: Game) -> void:
	g = game
	t = 0.0
	here = g.player.position
	fields = airfields(g)
	(chart.material as ShaderMaterial).set_shader_parameter("mid", Vector2(here.x, here.z))
	names.clear()


func tick(dt: float, up: bool) -> void:
	visible = up and g != null
	if not visible:
		return
	t += dt
	var x := maxf(roundf((size.x - WIDE - SIDE - 6.0) * 0.5), 2.0)
	at = Vector2(x, roundf(maxf((size.y - WIDE) * 0.5 + 3.0, 22.0)))
	beside = Vector2(x + WIDE + 6.0, at.y)
	chart.position = at
	if names.is_empty():
		_names()
	queue_redraw()


func dot(p: Vector3) -> Vector2:
	return (at + Vector2(WIDE, WIDE) * 0.5 + Vector2(p.x - here.x, p.z - here.z) / PER).round()


func _on_it(p: Vector2, edge := 4.0) -> bool:
	return Rect2(at, Vector2(WIDE, WIDE)).grow(-edge).has_point(p)


## Room for the names: beside, above or below what they belong to, and over nothing else.
func _names() -> void:
	var want := []
	var taken: Array[Rect2] = [Rect2(dot(here) - Vector2(7, 7), Vector2(15, 15))]
	for q: Dictionary in fields:
		want.append([q.name, dot(q.at), Pix.PAPER if q.ours else Color(1.0, 0.80, 0.76)])
		taken.append(Rect2(dot(q.at) - Vector2(6, 7), Vector2(13, 15)))
	for k: String in TOWNS:
		var p := dot(World.near(Stage.site_at(k), here))
		if _on_it(p):
			want.append([TOWNS[k], p, Color(0.80, 0.80, 0.84, 0.85)])
			taken.append(Rect2(p - Vector2(3, 3), Vector2(7, 7)))
	for w: Array in want:
		var p: Vector2 = w[1]
		var s := Vector2(Pix.wide(w[0]), 8)
		var best := Vector2.ZERO
		var least := 1e9
		for q: Vector2 in [Vector2(-s.x * 0.5, 10), Vector2(-s.x * 0.5, -17), Vector2(10, -4), Vector2(-s.x - 9, -4), Vector2(8, 7), Vector2(-s.x - 8, 7), Vector2(8, -14), Vector2(-s.x - 8, -14)]:
			var r := Rect2((p + q).round(), s)
			r.position.x = clampf(r.position.x, at.x + 3.0, at.x + WIDE - s.x - 3.0)
			var bad := 0.0 if r.position.y > at.y + 1.0 and r.end.y < at.y + WIDE - 1.0 else 5000.0
			for o in taken:
				bad += o.intersection(r.grow(1.0)).get_area() * 10.0
			for o: Array in want:                     # nearer to something else than to its own: then nobody knows what it belongs to
				if o != w and r.get_center().distance_to(o[1]) < r.get_center().distance_to(p):
					bad += 60.0
			bad += r.get_center().distance_to(p) * 0.4
			if bad < least:
				least = bad
				best = r.position
		names.append([w[0], best, w[2]])
		taken.append(Rect2(best, s))


func _draw() -> void:
	if g == null:
		return
	draw_rect(Rect2(at - Vector2(2, 2), Vector2(WIDE + 4, 2)), Color(0.36, 0.40, 0.50))
	draw_rect(Rect2(at + Vector2(-2, WIDE), Vector2(WIDE + 4, 2)), Color(0.20, 0.23, 0.30))
	draw_rect(Rect2(at - Vector2(2, 0), Vector2(2, WIDE)), Color(0.32, 0.36, 0.45))
	draw_rect(Rect2(at + Vector2(WIDE, 0), Vector2(2, WIDE)), Color(0.20, 0.23, 0.30))
	Pix.text(self, Vector2(at.x, at.y - 17.0), "THE MAP", Pix.PAPER)
	Pix.text(self, Vector2(beside.x + SIDE, at.y - 17.0), "%s: BACK" % (Main.key("no") if Main.by_pad else "M"), Pix.DIM, 1, 2)
	Pix.text(self, Vector2(at.x + WIDE - 10.0, at.y + 4.0), "N", Color(1, 1, 1, 0.7))
	for k: String in TOWNS:
		var p := dot(World.near(Stage.site_at(k), here))
		if _on_it(p):
			for q: Rect2 in [Rect2(-3, -1, 2, 3), Rect2(0, -3, 2, 5), Rect2(3, 0, 1, 2)]:
				draw_rect(Rect2(p + q.position - Vector2.ONE, q.size + Vector2(1, 1)), DARK)
				draw_rect(Rect2(p + q.position, q.size), Color(0.82, 0.82, 0.86))
	for f in g.foes:                                  # what we are after, and our ships
		if f.alive() and (not f.shut and (f.side == 0 or f.meant(g.goal_of)) or g.kit.finds(f)) and f.type != "bishop":
			var p := dot(World.near(f.position, here))
			if _on_it(p):
				draw_rect(Rect2(p, Vector2.ONE * 2.0), Pix.BLUE if f.side == 0 else (Pix.GOLD if f.meant(g.goal_of) else RED))
	for q: Dictionary in fields:
		_field(dot(q.at), q)
	if g.goal_of != "home" and _on_it(dot(World.near(g.middle, here))):      # where the sortie wants us
		var p := dot(World.near(g.middle, here))
		var r := 9.0 + roundf(fmod(t * 1.2, 1.0) * 2.0)
		for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var e := p + s * r
			draw_rect(Rect2(e.x - (0.0 if s.x < 0 else 3.0), e.y, 4, 1), Pix.GOLD)
			draw_rect(Rect2(e.x, e.y - (0.0 if s.y < 0 else 3.0), 1, 4), Pix.GOLD)
	for n: Array in names:
		draw_rect(Rect2((n[1] as Vector2) - Vector2(2, 1), Vector2(Pix.wide(n[0]) + 3.0, 10)), Color(DARK, 0.62))
		Pix.text(self, n[1], n[0], n[2])
	_we(dot(here))
	_list()


## A runway from above on a patch in its owner's colour; the one we can land on in a white frame.
func _field(p: Vector2, q: Dictionary) -> void:
	if not _on_it(p, 7.0):
		p = Vector2(clampf(p.x, at.x + 7.0, at.x + WIDE - 8.0), clampf(p.y, at.y + 7.0, at.y + WIDE - 8.0))
	sign_of(self, p, BLUE if q.ours else RED, q.whole)
	if q.home:
		for s: float in [-1.0, 1.0]:
			draw_rect(Rect2(p.x - 6, p.y + (-7 if s < 0 else 7), 13, 1), Color.WHITE)
			draw_rect(Rect2(p.x + (-6 if s < 0 else 6), p.y - 7, 1, 15), Color.WHITE)


static func sign_of(c: CanvasItem, p: Vector2, col: Color, whole: bool) -> void:
	c.draw_rect(Rect2(p - Vector2(5, 6), Vector2(11, 13)), DARK)
	c.draw_rect(Rect2(p - Vector2(4, 5), Vector2(9, 11)), col)
	c.draw_rect(Rect2(p - Vector2(4, 5), Vector2(9, 1)), col.lightened(0.35))
	c.draw_rect(Rect2(p - Vector2(1, 4), Vector2(3, 9)), DARK)
	for k in 3:
		if whole or k != 1:
			c.draw_rect(Rect2(p + Vector2(0, -3 + k * 3), Vector2(1, 2)), Color.WHITE)
	if not whole:
		c.draw_rect(Rect2(p - Vector2(2, 1), Vector2(5, 3)), Pix.FIRE)


## Us: an arrow the way we fly.
func _we(p: Vector2) -> void:
	var f := Vector2(g.player.ahead().x, g.player.ahead().z).normalized()
	var s := f.orthogonal()
	for q: Array in [[DARK, 1.6], [Color.WHITE, 0.0]]:
		var grow: float = q[1]
		var tip := p + f * (7.0 + grow)
		draw_colored_polygon(PackedVector2Array([tip, p - f * (5.0 + grow) + s * (4.5 + grow), p - f * 2.0, p - f * (5.0 + grow) - s * (4.5 + grow)]), q[0])


func _list() -> void:
	Pix.panel(self, Rect2(beside - Vector2(0, 2), Vector2(SIDE, WIDE + 4)), Color(0.05, 0.06, 0.11, 0.92))
	var x := beside.x + 8.0
	var y := beside.y + 6.0
	Pix.text(self, Vector2(x, y), "AIRFIELDS", Pix.FIRE)
	y += 15.0
	for q: Dictionary in fields:
		var col: Color = BLUE if q.ours else RED
		sign_of(self, Vector2(x + 5, y + 7), col, q.whole)
		Pix.text(self, Vector2(x + 17, y), q.name, Color.WHITE if q.home else Pix.PAPER)
		Pix.text(self, Vector2(beside.x + SIDE - 8, y), "%s %s" % [km(q.far), compass(Vector2(q.at.x - here.x, q.at.z - here.z))], Pix.GOLD, 1, 2)
		var what: String = "OURS. LAND HERE TO RELOAD" if q.home else ("OURS" if q.ours else "THEIRS")
		if not q.whole:
			what += ", RUNWAY CUT"
		Pix.text(self, Vector2(x + 17, y + 9), what, Pix.GREEN if q.home and q.whole else Pix.DIM)
		y += 23.0
	g.kit.chart(self, Vector2(x, y + 2.0), SIDE - 16.0, beside.y + WIDE - 6.0)
