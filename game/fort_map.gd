class_name FortMap
extends Control
## One island from close up: where its guns stand and what they reach, from which sides ships can land, and a cursor to build with. It lies over the
## big map (warmap.gd). What can be built and what it costs: supply.gd. Where something can stand and what it sees: cover.gd.

const WIDE := 222.0               # the map, in the lettering's pixels, as big as the other one
const PER := 14.0                 # metres for one of them
const SIDE := 188.0
const CELL := 2                   # the shading is drawn in squares of so many pixels
const RAYS := 120
const STEP := 40.0
const ONE := Color(0.40, 0.78, 1.0, 0.30)        # one gun reaches this place ...
const MORE := Color(1.0, 0.82, 0.30, 0.42)       # ... or two and more: crossfire
const MINE := Color(0.75, 1.0, 0.72, 0.34)       # the one in his hand
const BETTER := "better"          # the rows below the kinds (and between them the runway and the hangars: Supply.FIELD)
const TAKE := "take"
const AUTO := "auto"

var w: Isles
var isle := 0
var theirs := false               # seen from our satellite: only to look at
var mode := "list"                # "list", "place", "take" or "better"
var sel := 0
var spot := Vector2.ZERO          # the cursor: metres from the middle of the runway
var held := 0.0                   # how long he has been pushing it
var t := 0.0
var says := ""                    # why not, or what has just happened
var says_t := 0.0
var says_col := Pix.PAPER
var chart: ColorRect
var at := Vector2.ZERO
var beside := Vector2.ZERO
var posts: Array = []             # [kind, place, how good]
var stands: Array = []            # theirs: [what, east, south, turned by]
var ways: Array = []
var fire: Array = []              # seconds under fire on each of them
var taken_way := -1               # the one they are coming on, if we know it
var shown := ""                   # what the shading was made for
var stamp := 0                    # counts up whenever something is built or taken down
var shade_img: Image
var shade_tex: ImageTexture
var task := -1                    # the shading is worked out beside the picture, on another core of the processor ...
var painted := PackedByteArray()  # ... which leaves it here
var masks := {}                   # what each gun reaches, once it is known (belongs to the task while there is one)
var paint_ms := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	chart = ColorRect.new()
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://chart.gdshader")
	sm.set_shader_parameter("world_map", World.world_tex)
	sm.set_shader_parameter("cover_map", World.cover_tex)
	sm.set_shader_parameter("per", PER)
	sm.set_shader_parameter("fine", 1.0)
	sm.set_shader_parameter("size", Vector2(WIDE, WIDE))
	sm.set_shader_parameter("corner", Vector2(World.LEFT, World.TOP))
	chart.material = sm
	chart.size = Vector2(WIDE, WIDE)
	chart.show_behind_parent = true
	chart.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(chart)
	var n := int(WIDE / CELL)
	shade_img = Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	shade_tex = ImageTexture.create_from_image(shade_img)
	visible = false


func open(war: Isles, i: int) -> void:
	w = war
	isle = i
	theirs = not w.ours(i)
	mode = "list"
	sel = 0
	says = ""
	says_t = 0.0
	var c := _middle()
	(chart.material as ShaderMaterial).set_shader_parameter("mid", Vector2(c.x, c.z))
	stands = Orders.stands_on(w, i) if theirs else Cover.gear(w, i)
	ways = Cover.ways(w.d.isles[i].site)
	_look_again()


func _middle() -> Vector3:
	return Cover.middle(w.d.isles[isle].site)


## Something has been built or taken down.
func _look_again() -> void:
	posts = [] if theirs else Cover.posts(w, isle)
	taken_way = Cover.way_taken(w, isle) if w.hit() == isle and int(w.d.sky_ours) > 0 else -1
	fire.clear()
	var guns := posts.filter(func(p: Array) -> bool: return p[0] == "coast").map(func(p: Array) -> Vector2: return p[1])
	for way: Array in ways:
		fire.append(Cover.under_fire(w.d.isles[isle].site, way, guns) if Supply.lit(w, isle) else 0.0)
	stamp += 1


# ---------------------------------------------------------------- the list, and the cursor

func rows() -> Array[String]:
	var out: Array[String] = []
	if not theirs:
		out.assign(Supply.ORDER)
		out.append(BETTER)
		out.append_array(Supply.FIELD.keys())
		out.append_array([TAKE, AUTO])
	return out


## step: one press of an arrow, push: the stick as it is held (y up). Returns false when he wants to leave.
func steer(dt: float, step: Vector2i, push: Vector2, ok: bool, no: bool) -> bool:
	says_t -= dt
	if theirs:
		return not (no or ok)
	match mode:
		"list":
			if step.y != 0:
				sel = posmod(sel + step.y, rows().size())
				Snd.play("move", -12.0)
			if no:
				return false
			if ok:
				_pick(rows()[sel])
		"place": _hold(dt, push, ok, no)
		"take", "better": _choose(step, ok, no)
	return true


func _tell(s: String, col := Pix.RED) -> void:
	says = s
	says_t = 2.6
	says_col = col


func _pick(what: String) -> void:
	if what == AUTO:
		Supply.let_command(w, not w.d.auto)
		_tell("COMMAND BUILDS AND SENDS FROM NOW ON" if w.d.auto else "FROM NOW ON YOU BUILD YOURSELF", Pix.GREEN)
		Snd.play("accept", -8.0)
	elif what == TAKE or what == BETTER:
		mode = what
		if _ones().is_empty():
			mode = "list"
			_tell("THERE IS NOTHING HERE YET" if posts.is_empty() or what == TAKE else "NO GUN HERE CAN GET ANY BETTER")
			Snd.play("empty", -6.0)
			return
		spot = posts[_ones()[0]][1]
		Snd.play("accept", -8.0)
	elif Supply.FIELD.has(what):
		var why := Supply.why_not_field(w, isle, what)
		if why == "" and Supply.extend(w, isle, what):
			Snd.play("clunk", -4.0, 0.9)
			_tell("%s: %s" % [Supply.FIELD[what].name, Supply.FIELD[what].text[int(w.d.isles[isle][what]) - 1].to_upper()], Pix.GREEN)
			_look_again()
		else:
			_tell(why)
			Snd.play("empty", -6.0)
	else:
		var why := Supply.why_not(w, isle, what)
		if why != "":
			_tell(why)
			Snd.play("empty", -6.0)
			return
		mode = "place"
		spot = _good_spot(what)
		Snd.play("accept", -8.0)


## Where command would put it: a start for the cursor.
func _good_spot(kind: String) -> Vector2:
	var site: String = w.d.isles[isle].site
	for s: Vector2 in Cover.slots(site, kind):
		if Cover.why_not(site, kind, s, posts) == "":
			return s
	return Vector2(-220, 0)


func _hold(dt: float, push: Vector2, ok: bool, no: bool) -> void:
	var kind := rows()[sel]
	held = held + dt if push.length() > 0.2 else 0.0
	var fast := lerpf(18.0, 105.0, clampf((held - 0.25) * 1.6, 0.0, 1.0)) * PER      # a tap: one step, held: faster and faster
	spot += Vector2(push.x, -push.y).limit_length(1.0) * fast * dt
	var most := WIDE * 0.5 * PER - 20.0
	spot = spot.clamp(Vector2(-most, -most), Vector2(most, most))
	if no:
		mode = "list"
		Snd.play("move", -10.0, 0.8)
	elif ok:
		var why := Cover.why_not(w.d.isles[isle].site, kind, spot, posts)
		if why == "":
			Cover.settle(w, isle)
		if why == "" and Supply.build(w, isle, kind, spot):
			Snd.play("clunk", -4.0, 0.9)
			_tell("%s IS READY" % Supply.KINDS[kind].name, Pix.GREEN)
			mode = "list"
			_look_again()
			if not Supply.lit(w, isle):
				_tell("NOT ENOUGH POWER: BUILD A GENERATOR")
		else:
			_tell(why)
			Snd.play("empty", -6.0)


## Which of the posts the cursor can go to: all of them to take one down, guns that aren't at their best to make one better.
func _ones() -> Array:
	return range(posts.size()).filter(func(i: int) -> bool: return mode != BETTER or Supply.UP.has(posts[i][0]) and int(posts[i][2]) < Supply.BEST)


## Taking something down or making it better: from one to the next in that direction.
func _choose(step: Vector2i, ok: bool, no: bool) -> void:
	var now := _nearest(spot)
	if step != Vector2i.ZERO:
		var least := 1e12
		var to := now
		for i: int in _ones():
			var d: Vector2 = posts[i][1] - posts[now][1]
			var on := d.dot(Vector2(step))
			if i != now and on > 1.0 and on + absf(d.dot(Vector2(-step.y, step.x))) * 1.7 < least:
				least = on + absf(d.dot(Vector2(-step.y, step.x))) * 1.7
				to = i
		spot = posts[to][1]
		Snd.play("move" if to != now else "tick", -12.0)
	if no:
		mode = "list"
		Snd.play("move", -10.0, 0.8)
	elif ok and mode == BETTER:
		var why := Supply.why_not_better(w, isle, now)
		if why == "":
			Cover.settle(w, isle)
		if why == "" and Supply.improve(w, isle, now):
			Snd.play("clunk", -4.0, 0.9)
			_look_again()
			_tell("%s: LEVEL %d OF %d" % [Supply.KINDS[posts[now][0]].name, int(posts[now][2]), Supply.BEST], Pix.GREEN)
			if _ones().is_empty():                    # (otherwise straight on to the next one)
				mode = "list"
		else:
			_tell(why)
			Snd.play("empty", -6.0)
	elif ok:
		_tell("%s TAKEN DOWN" % Supply.KINDS[posts[now][0]].name, Pix.PAPER)
		Cover.settle(w, isle)                         # (the others stay where they are)
		Supply.remove(w, isle, now)
		Snd.play("clunk", -6.0, 0.7)
		mode = "list"
		_look_again()


func _nearest(p: Vector2) -> int:
	var best := -1
	for i: int in _ones():
		if best < 0 or (posts[i][1] as Vector2).distance_squared_to(p) < (posts[best][1] as Vector2).distance_squared_to(p):
			best = i
	return best


# ---------------------------------------------------------------- what the guns reach

## Which kind of target the shading is about now: ships, unless he is looking at something against planes.
func _against() -> String:
	if theirs:
		return "air"
	var r := rows()[sel]
	return "air" if Supply.KINDS.has(r) and Supply.KINDS[r].against == "air" else "sea"


func _shading() -> void:
	if task >= 0:
		if not WorkerThreadPool.is_task_completed(task):
			return
		_wait()
		var n := int(WIDE / CELL)
		shade_img.set_data(n, n, false, Image.FORMAT_RGBA8, painted)
		shade_tex.update(shade_img)
	var kind := rows()[sel] if mode == "place" else ""
	if not kind in ["flak", "sam", "coast"]:
		kind = ""
	var hand := spot.snapped(Vector2(8, 8)) if kind != "" else Vector2.ZERO
	var against := _against()
	var key := "%s %d %d %s %s" % [against, isle, stamp, kind, hand]
	if key == shown:
		return
	shown = key
	var guns := []
	var on := theirs or Supply.lit(w, isle)
	for s: Array in stands.filter(func(q: Array) -> bool: return q[0] in ["flak", "sam"]) if theirs else []:
		guns.append([s[0], Vector2(s[1], s[2])])
	for p: Array in posts:
		if p[0] == "coast" and against == "sea" and on or p[0] in ["flak", "sam"] and against == "air" and (p[0] == "flak" or on):
			guns.append(p)
	task = WorkerThreadPool.add_task(_paint.bind(_middle(), guns, kind, hand, theirs, against == "air"))


func _wait() -> void:
	if task >= 0:
		WorkerThreadPool.wait_for_task_completion(task)
		task = -1


func _exit_tree() -> void:
	_wait()


## (Runs beside the game: it only reads the land, and `masks`, which nobody else touches meanwhile.) All guns together, and the one in his hand.
func _paint(c: Vector3, guns: Array, kind: String, hand: Vector2, enemy: bool, air: bool) -> void:
	var from := Time.get_ticks_usec()
	var n := int(WIDE / CELL)
	var counts := PackedByteArray()
	counts.resize(n * n)
	for g: Array in guns:
		var m := _reach(c, g[0], g[1], true)
		for k in n * n:
			counts[k] += m[k]
	var mine := _reach(c, kind, hand, false) if kind != "" else PackedByteArray()
	var data := PackedByteArray()
	data.resize(n * n * 4)
	for k in n * n:
		var in_hand := kind != "" and mine[k] == 1
		if counts[k] == 0 and not in_hand:
			continue
		var col := ONE if counts[k] == 1 else MORE
		if enemy:
			col = Color(1.0, 0.25, 0.18, minf(0.08 + 0.045 * counts[k], 0.42))
		elif in_hand:
			col = MINE if counts[k] == 0 else MORE
		elif air:
			col.a *= 0.5
		data.encode_u32(k * 4, col.to_abgr32())
	painted = data
	paint_ms = (Time.get_ticks_usec() - from) / 1000.0


## One byte for each square of the map: 1 = a gun of this kind at p can shoot at it.
func _reach(c: Vector3, kind: String, p: Vector2, keep: bool) -> PackedByteArray:
	var key := "%s %s %s" % [c, kind, p]
	if masks.has(key):
		return masks[key]
	var n := int(WIDE / CELL)
	var out := PackedByteArray()
	out.resize(n * n)
	var per := PER * CELL
	var half := Vector2.ONE * WIDE * PER * 0.5
	var sea := kind == "coast"
	var water := "water %s" % c
	if sea and not masks.has(water):
		var wet := PackedByteArray()
		wet.resize(n * n)
		for k in n * n:
			var q := Vector2((k % n + 0.5) * per, (int(float(k) / n) + 0.5) * per) - half
			wet[k] = int(World.land(c.x + q.x, c.z + q.y) <= 0.0)
		masks[water] = wet
	var fan := Cover.fan(c, p, kind, Cover.SHIP if sea else Cover.PLANE, RAYS, STEP)
	var many := fan[0].size()
	for y in n:
		for x in n:
			if sea and masks[water][y * n + x] == 0:
				continue
			var d := Vector2((x + 0.5) * per, (y + 0.5) * per) - half - p
			var i := int(d.length() / STEP)
			if i < many:
				out[y * n + x] = fan[posmod(roundi(d.angle() / TAU * RAYS), RAYS)][i]
	if keep:
		masks[key] = out
	return out


# ---------------------------------------------------------------- drawing

func tick(dt: float, up: bool, corner: Vector2) -> void:
	visible = up and w != null
	if not visible:
		return
	t += dt
	at = corner
	beside = corner + Vector2(WIDE + 6.0, 0)
	chart.position = at
	_shading()
	queue_redraw()


func dot(p: Vector2) -> Vector2:
	return (at + Vector2(WIDE, WIDE) * 0.5 + p / PER).round()


func _draw() -> void:
	if w == null:
		return
	draw_texture_rect(shade_tex, Rect2(at, Vector2(WIDE, WIDE)), false)
	Pix.panel(self, Rect2(at - Vector2(2, 2), Vector2(WIDE + 4, WIDE + 4)), Color(0, 0, 0, 0))
	_ground()
	for i in ways.size():
		_way(i)
	if theirs:
		for s: Array in stands:
			if s[0] in ["flak", "sam", "mast"]:
				icon({"flak": "flak", "sam": "sam", "mast": "radar"}[s[0]], dot(Vector2(s[1], s[2])), Pix.RED)
	for i in posts.size():
		var dark: bool = int(Supply.KINDS[posts[i][0]].power) < 0 and not Supply.lit(w, isle)
		icon(posts[i][0], dot(posts[i][1]), Color(0.50, 0.52, 0.58) if dark and fmod(t, 1.0) < 0.6 else WarMap.BLUE)
	for p: Array in posts:                            # better ones have gold marks under them, on top of everything
		for k in int(p[2]) - 1:
			draw_rect(Rect2(dot(p[1]) + Vector2(-4 + k * 5, 5), Vector2(5, 4)), Color(0.04, 0.05, 0.09, 0.9))
			draw_rect(Rect2(dot(p[1]) + Vector2(-3 + k * 5, 6), Vector2(3, 2)), Pix.GOLD)
	if mode != "list":
		_cursor()
	Pix.panel(self, Rect2(beside - Vector2(0, 2), Vector2(SIDE, WIDE + 4)), Color(0.05, 0.06, 0.11, 0.96))
	if theirs:
		_from_above(beside + Vector2(8, 6))
	else:
		_list(beside + Vector2(8, 6))
	Pix.text(self, at + Vector2(0, -17), "%s FROM ABOVE" % w.title(isle) if theirs else "DEFENSES OF %s" % w.title(isle), Pix.PAPER)
	Pix.text(self, Vector2(beside.x + SIDE, at.y - 17), "%d CRATES" % int(w.d.isles[isle].crates) if not theirs else "DAY %d" % int(w.d.day), Pix.GOLD, 1, 2)


## The runway, and the big things beside it.
func _ground() -> void:
	var r := Vector2(5, 78)
	draw_rect(Rect2(dot(Vector2.ZERO) - r * 0.5 - Vector2(1, 1), r + Vector2(2, 2)), Color(0.05, 0.06, 0.09, 0.8))
	draw_rect(Rect2(dot(Vector2.ZERO) - r * 0.5, r), Color(0.44, 0.46, 0.50) if w.strip_ok(isle) else Color(0.42, 0.24, 0.18))
	for k in 9:
		draw_rect(Rect2(dot(Vector2.ZERO) + Vector2(0, -35 + k * 9), Vector2(1, 4)), Color(0.88, 0.90, 0.92))
	for s: Array in stands:
		if s[0] in ["hq", "works", "rocket", "cracker", "sphere", "tank", "pump"]:
			var big: float = {"hq": 8.0, "works": 7.0, "rocket": 5.0, "cracker": 5.0, "sphere": 4.0}.get(s[0], 3.0)
			var p := dot(Vector2(s[1], s[2])) - Vector2.ONE * floorf(big * 0.5)
			draw_rect(Rect2(p - Vector2.ONE, Vector2.ONE * (big + 2)), Color(0.05, 0.06, 0.09, 0.85))
			draw_rect(Rect2(p, Vector2.ONE * big), Color(0.95, 0.88, 0.72))


## From here ships can come in. Green: our coast guns have them in their sights for a long time, red: no gun sees them.
func _way(i: int) -> void:
	var way: Array = ways[i]
	var to: Vector2 = way[0]
	var half := WIDE * 0.5 - 9.0
	var out := half / maxf(absf(to.x), absf(to.y))
	var head := (at + Vector2(WIDE, WIDE) * 0.5 + to * minf(out - 26.0, float(way[1]) / PER + 4.0)).round()
	var tail := (at + Vector2(WIDE, WIDE) * 0.5 + to * out).round()
	var secs: float = fire[i]
	var col := Color(0.86, 0.88, 0.94) if theirs else (Pix.RED if secs < 25.0 else (Pix.GOLD if secs < 110.0 else Pix.GREEN))
	if i == taken_way and fmod(t, 0.6) < 0.3:
		col = Color.WHITE
	for o: Vector2 in [Vector2.ONE, Vector2.ZERO]:
		var c := Color(0.03, 0.04, 0.07, 0.8) if o == Vector2.ONE else col
		Pix.line(self, tail + o, head + o, c, 2.0)
		for s: float in [-0.6, 0.6]:
			Pix.line(self, head + o, head + o + to.rotated(s) * 7.0, c, 2.0)
	if not theirs:
		var p := tail + Vector2(0, -12 if head.y > tail.y else 5)
		p = p.clamp(at + Vector2(18, 4), at + Vector2(WIDE - 18 if i != taken_way else WIDE - 32, WIDE - 12))
		Pix.text(self, p, "%d S" % int(secs) if i != taken_way else "THEY COME", col, 1, 1)


func _cursor() -> void:
	var p := dot(spot)
	var col := Color.WHITE
	if mode == "place":
		var kind := rows()[sel]
		var ok := Cover.why_not(w.d.isles[isle].site, kind, spot, posts) == ""
		col = Pix.GREEN if ok else Pix.RED
		icon(kind, p, col)
	elif mode == BETTER:
		col = Pix.GREEN if Supply.why_not_better(w, isle, _nearest(spot)) == "" else Pix.RED
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var e := p + s * (8.0 + roundf(absf(sin(t * 4.0)) * 2.0))
		draw_rect(Rect2(e.x - (0.0 if s.x < 0 else 3.0), e.y, 4, 1), col)
		draw_rect(Rect2(e.x, e.y - (0.0 if s.y < 0 else 3.0), 1, 4), col)


## A sign for each kind, about nine pixels wide.
func icon(kind: String, p: Vector2, col: Color) -> void:
	var ink := Color(0.04, 0.05, 0.09, 0.9)
	draw_rect(Rect2(p - Vector2(5, 5), Vector2(11, 11)), ink)
	var parts: Array = {
		"flak": [Rect2(-3, 2, 7, 2), Rect2(-2, -4, 1, 6), Rect2(2, -4, 1, 6)],
		"coast": [Rect2(-4, 1, 6, 3), Rect2(-1, -1, 6, 1), Rect2(-1, 0, 2, 1)],
		"sam": [Rect2(-3, 3, 7, 1), Rect2(0, -4, 1, 7), Rect2(-1, -2, 3, 1), Rect2(-1, 1, 3, 1)],
		"radar": [Rect2(0, 0, 1, 4), Rect2(-3, -4, 1, 3), Rect2(3, -4, 1, 3), Rect2(-2, -1, 5, 1), Rect2(-2, 3, 5, 1)],
		"power": [Rect2(1, -4, 2, 2), Rect2(-1, -2, 3, 1), Rect2(-2, -1, 5, 1), Rect2(-1, 0, 2, 1), Rect2(-2, 1, 2, 3)],
		"tanks": [Rect2(-4, 1, 9, 3), Rect2(-2, -1, 4, 2), Rect2(2, -1, 3, 1)],
		"depot": [Rect2(-4, -1, 4, 5), Rect2(1, -1, 4, 5), Rect2(-2, -4, 5, 2)],
	}[kind]
	for r: Rect2 in parts:
		draw_rect(Rect2(p + r.position, r.size), col)


func _list(p: Vector2) -> void:
	var y := p.y
	var power := Supply.power(w, isle)
	var lit := power[1] <= power[0]
	Pix.text(self, Vector2(p.x, y), "HOLDS WITHOUT YOU", Pix.DIM)
	Pix.text(self, Vector2(p.x + SIDE - 16, y), "%d%%" % roundi(w.alone(isle) * 100.0), Pix.PAPER, 1, 2)
	y += 11.0
	Pix.text(self, Vector2(p.x, y), "POWER", Pix.DIM)
	Pix.text(self, Vector2(p.x + SIDE - 16, y), "%d OF %d USED" % [power[1], power[0]] if lit else "%d NEEDED, %d MADE: DARK" % [power[1], power[0]], Pix.PAPER if lit else Pix.RED, 1, 2)
	y += 14.0
	var all := rows()
	for i in all.size():
		var on := i == sel
		var what := all[i]
		if on:
			draw_rect(Rect2(p.x - 3, y - 2, SIDE - 10, 11), Color(Pix.FIRE, 0.92 if mode == "list" else 0.45))
		var col := Color.WHITE if on else Pix.PAPER
		if what == TAKE:
			Pix.text(self, Vector2(p.x, y), "TAKE SOMETHING DOWN", col)
		elif what == AUTO:
			Pix.text(self, Vector2(p.x, y), "COMMAND BUILDS", col)
			Pix.text(self, Vector2(p.x + SIDE - 16, y), "YES" if w.d.auto else "NO", col, 1, 2)
		elif what == BETTER:
			Pix.text(self, Vector2(p.x, y), "MAKE A GUN BETTER", col)
		elif Supply.FIELD.has(what):
			var n := int(w.d.isles[isle][what])
			var costs: Array = Supply.FIELD[what].cost
			_price(Vector2(p.x, y), Supply.FIELD[what].name, "%d/%d" % [n, costs.size()], int(costs[n]) if n < costs.size() else 0, Supply.why_not_field(w, isle, what) == "", on)
		else:
			var k: Dictionary = Supply.KINDS[what]
			_price(Vector2(p.x, y), k.name, "%d/%d" % [Supply.many(w, isle, what), k.most], int(k.cost), Supply.why_not(w, isle, what) == "", on)
		y += 11.0
	y += 3.0
	draw_rect(Rect2(p.x, y, SIDE - 16, 1), Color(Pix.FIRE, 0.8))
	y += 6.0
	if says_t > 0.0:
		for l in Pix.wrap(says, 29):
			Pix.text(self, Vector2(p.x, y), l, says_col)
			y += 10.0
		return
	var text: String = {TAKE: "All its crates but one come back.", AUTO: "Command builds and sends supplies every night. As soon as you build something yourself, it stops.",
		BETTER: "A better gun loads faster, aims and zooms better, takes more hits. Two steps each: 1 crate for flak, 2 and 3 for the others."}.get(all[sel], "")
	if Supply.FIELD.has(all[sel]):
		text = Supply.FIELD[all[sel]].text[int(w.d.isles[isle][all[sel]])]
	if mode == BETTER:
		var one: Array = posts[_nearest(spot)]
		var to := int(one[2]) + 1
		text = "%s: level %d of %d for %d crate%s. It loads %d%% faster than a new one, zooms %dX and takes %s." % [Supply.KINDS[one[0]].name, to, Supply.BEST, Supply.UP[one[0]][to], "" if int(Supply.UP[one[0]][to]) == 1 else "s", roundi(Supply.RATE[to] * 100.0 - 100.0), roundi(Post.POWER[one[0]][to]), "half as much again" if to == 2 else "twice as much"]
	if Supply.KINDS.has(all[sel]):
		var k: Dictionary = Supply.KINDS[all[sel]]
		text = k.text
	if mode == "place":
		var why := Cover.why_not(w.d.isles[isle].site, all[sel], spot, posts)
		text = why if why != "" else {"coast": "The bright water is what this gun reaches. Gold: two guns, crossfire.", "flak": "It reaches the bright ground and the air above it.", "sam": "It reaches the bright ground and the air above it."}.get(all[sel], "It can stand here.")
		if why == "" and all[sel] == "coast":
			text += " %d M UP" % int(World.land(_middle().x + spot.x, _middle().z + spot.y))
	for l in Pix.wrap(text, 29):
		if y < beside.y + WIDE - 8.0:
			Pix.text(self, Vector2(p.x, y), l, Color(0.86, 0.88, 0.94) if mode == "list" else Pix.PAPER)
		y += 10.0


## One line of the list: what, how many there are, what one more costs (0 = there is no more).
func _price(p: Vector2, what: String, have: String, cost: int, can: bool, on: bool) -> void:
	Pix.text(self, p, what, Color.WHITE if on else (Pix.PAPER if can else Pix.DIM))
	Pix.text(self, p + Vector2(112, 0), have, Color.WHITE if on else Pix.DIM, 1, 1)
	if cost > 0:
		Pix.text(self, p + Vector2(SIDE - 16, 0), str(cost), (Pix.GOLD if can else Pix.RED) if not on else Color.WHITE, 1, 2)
		_crate(p + Vector2(SIDE - 31, 0), Color(1, 1, 1, 0.9) if on else Pix.GOLD)


func _crate(p: Vector2, col: Color) -> void:
	draw_rect(Rect2(p, Vector2(7, 7)), Color(col, 0.35))
	for r: Rect2 in [Rect2(0, 0, 7, 1), Rect2(0, 6, 7, 1), Rect2(0, 0, 1, 7), Rect2(6, 0, 1, 7), Rect2(3, 1, 1, 5)]:
		draw_rect(Rect2(p + r.position, r.size), col)


## An island of theirs, as our satellite sees it.
func _from_above(p: Vector2) -> void:
	var y := p.y
	var q: Dictionary = w.d.isles[isle]
	for row: Array in [["flak", "FLAK GUNS"], ["sam", "LAUNCHERS"], ["mast", "RADAR MASTS"]]:
		var n := stands.filter(func(s: Array) -> bool: return s[0] == row[0]).size()
		icon({"flak": "flak", "sam": "sam", "mast": "radar"}[row[0]], Vector2(p.x + 5, y + 4), Pix.RED)
		Pix.text(self, Vector2(p.x + 16, y), row[1], Pix.PAPER)
		Pix.text(self, Vector2(p.x + SIDE - 16, y), str(n), Pix.GOLD, 1, 2)
		y += 15.0
	var also := []
	if q.head:
		also.append("THEIR HEADQUARTERS")
	if int(q.works) == 1:
		also.append("A FACTORY")
	if q.gives != "":
		also.append({"oil": "AN OIL FIELD", "launch": "THE LAUNCH SITE", "refinery": "THE REFINERY"}[q.gives])
	also.append("A WHOLE RUNWAY" if w.strip_ok(isle) else "A BROKEN RUNWAY")
	y += 4.0
	for s: String in also:
		Pix.text(self, Vector2(p.x, y), s, Pix.DIM)
		y += 11.0
	y += 6.0
	for l in Pix.wrap("Red: where a plane at 240 meters gets shot at. The darker, the more guns. Behind mountains nobody sees you. While our satellite is up, all of them are marked for you in the air, too.", 29):
		Pix.text(self, Vector2(p.x, y), l, Color(0.86, 0.88, 0.94))
		y += 10.0
