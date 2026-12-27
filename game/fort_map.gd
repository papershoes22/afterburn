class_name FortMap
extends Control
## One island from close up: where its guns stand and what they reach, from which sides ships can land, and a cursor to build with. The island itself is a
## model that can be tilted and turned (table.gd); here is what is written on it, and the panel beside it. What can be built and what it costs: supply.gd. Where
## something can stand and what it sees: cover.gd. What there is to know about the one in his hand: fort_card.gd.

const WIDE := 222.0               # the map, in the lettering's pixels, as big as the other one
const SIDE := 188.0
const LANE := [Color(0.98, 0.26, 0.20), Color(0.36, 0.76, 1.0), Color(0.36, 0.76, 1.0), Color(1.0, 0.80, 0.30)]      # a piece of a way in: nobody sees it, one gun, more, crossfire
const BETTER := "better"          # the rows below the kinds (and between them the runway and the hangars: Supply.FIELD)
const TAKE := "take"
const TRY := "try"                # watch them land on the table
const AUTO := "auto"

var w: Isles
var isle := 0
var theirs := false               # seen from our satellite: only to look at
var mode := "list"                # "list", "place", "take" or "better"
var sel := 0
var base := Vector2.ZERO          # what the table shows in its middle
var spot := Vector2.ZERO          # the cursor: metres from the middle of the runway
var held := 0.0                   # how long he has been pushing it
var t := 0.0
var says := ""                    # why not, or what has just happened
var says_t := 0.0
var says_col := Pix.PAPER
var at := Vector2.ZERO
var beside := Vector2.ZERO
var posts: Array = []             # [kind, place, how good]
var stands: Array = []            # theirs: [what, east, south, turned by]
var ways: Array = []
var taken_way := -1               # the one they are coming on, if we know it
var shown := ""                   # what the guns' view was worked out for
var stamp := 0                    # counts up whenever something is built or taken down
var task := -1                    # what the guns see is worked out beside the picture, on another core of the processor ...
var found := {}                   # ... which leaves it here (_work)
var known := {}                   # ... and this is what we go by meanwhile
var masks := {}                   # what each gun sees, once it is known (belongs to the task while there is one)
var paint_ms := 0.0
var stop_task := -1               # the same for where something can stand ...
var stop_found := PackedByteArray()
var stop_for := ""
var table: Table
var turned := false               # he has taken the table into his own hands while they land
var before := []                  # how it stood before that
var show: Rehearsal               # their landing, played through on the table
var glass: TextureRect            # where main.gd shows the table, under the lettering
var hole: ColorRect               # nothing is written there: one sees through to it

static var no_go := {}            # site and kind -> where it can't stand
static var view := [0.52, 0.0]    # how he last had the table tilted and turned


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	hole = ColorRect.new()
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://hole.gdshader")
	hole.material = sm
	hole.size = Vector2(WIDE, WIDE)
	hole.show_behind_parent = true
	hole.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(hole)
	table = Table.new()
	add_child(table)
	visible = false


func open(war: Isles, i: int) -> void:
	w = war
	isle = i
	theirs = not w.ours(i)
	mode = "list"
	sel = 0
	says = ""
	says_t = 0.0
	stands = Orders.stands_on(w, i) if theirs else Cover.gear(w, i)
	ways = Cover.ways(w.d.isles[i].site)
	known = {}
	var box := Rect2(-450, -650, 900, 1300)           # so that every beach is in the picture, and the water before it
	for way: Array in ways:
		box = box.expand(Cover.on_way(way, 620.0))
	base = box.get_center()
	table.lay(w.d.isles[i].site, w.strip_ok(i))
	table.mat.set_shader_parameter("enemy", theirs)
	table.near = clampf(Table.NEAR * 2.0 / maxf(box.size.x, box.size.y), 0.62, 1.05)
	table.tilt = view[0]
	table.turn = view[1]
	table.focus = base
	table.snap()
	table.put_down(_buildings())
	_look_again()


func _middle() -> Vector3:
	return Cover.middle(w.d.isles[isle].site)


## Something has been built or taken down.
func _look_again() -> void:
	posts = [] if theirs else Cover.posts(w, isle)
	taken_way = Cover.way_taken(w, isle) if w.hit() == isle and int(w.d.sky_ours) > 0 else -1
	stamp += 1
	if not theirs:
		w.d.isles[isle]["ground"] = Cover.worth(w, isle)


## What stands there besides the guns, as blocks: [place, how big (east, up, south), colour].
func _buildings() -> Array:
	var out := []
	for s: Array in stands:
		if s[0] in ["hq", "works", "rocket", "cracker", "sphere", "tank", "pump"]:
			var big: Vector3 = {"hq": Vector3(110, 46, 90), "works": Vector3(96, 38, 80), "rocket": Vector3(34, 110, 34), "cracker": Vector3(60, 60, 60), "sphere": Vector3(46, 40, 46)}.get(s[0], Vector3(34, 22, 34))
			out.append([Vector2(s[1], s[2]), big, Color(0.95, 0.88, 0.72)])
	if not theirs:
		for b: Array in Stage.SHEDS:
			out.append([Vector2(b[0], b[1]), Vector3(float(b[2]) * 1.5, 26.0, float(b[3]) * 1.5), Color(0.80, 0.84, 0.90)])
	return out


## The right stick (or I J K L) tilts and turns the table, the triggers (or the wheel) go closer. (screens.gd, at every frame)
func look(dt: float, by: Vector2, closer: float) -> void:
	if show:                                          # over our own guns out to sea, where they come from
		var to: Vector2 = ways[show.way][0]
		if by.length() < 0.05 and absf(closer) < 0.05 and not turned:
			table.tilt = move_toward(table.tilt, 0.78, dt)
			table.turn = lerp_angle(table.turn, to.angle() + PI * 0.5, 1.0 - exp(-3.0 * dt))
			table.near = lerpf(table.near, 0.80, 1.0 - exp(-3.0 * dt))
		else:
			turned = true
		table.focus = to * (float(ways[show.way][1]) * 0.62 + 260.0)
		table.move(dt, by, closer)
		return
	table.focus = base.lerp(spot, clampf((table.near - 0.95) * 1.6, 0.0, 1.0) if mode in ["place", "take", "better"] else 0.0)
	table.move(dt, by, closer)
	view = [table.tilt, table.turn]


# ---------------------------------------------------------------- the list, and the cursor

func rows() -> Array[String]:
	var out: Array[String] = []
	if not theirs:
		out.assign(Supply.ORDER)
		out.append(TRY)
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
		"show":
			show.tick(dt, ok or step != Vector2i.ZERO)
			if no:
				mode = "list"
				show = null
				table.tilt = before[0]
				table.turn = before[1]
				table.near = before[2]
				Snd.play("move", -10.0, 0.8)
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
	elif what == TRY:
		if known.get("lanes", []).size() < ways.size():
			Snd.play("empty", -6.0)
			return
		mode = "show"
		show = Rehearsal.new(self)
		turned = false
		before = [table.tilt, table.turn, table.near]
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
	var fast := lerpf(250.0, 1470.0, clampf((held - 0.25) * 1.6, 0.0, 1.0)) / maxf(table.near, 1.0)      # a tap: one step, held: faster and faster
	spot += table.across(push.limit_length(1.0)) * fast * dt
	var most := Cover.FAR_OUT + 30.0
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
			var d: Vector2 = ((posts[i][1] - posts[now][1]) as Vector2).rotated(-table.turn)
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
		known = found
		table.guns(known.guns, known.hand)
	var kind := rows()[sel] if mode == "place" else ""
	_where_not(kind)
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
		if p[0] == "coast" and on or p[0] in ["flak", "sam"] and (p[0] == "flak" or on):
			guns.append([p[0], p[1]])
	task = WorkerThreadPool.add_task(_work.bind(w.d.isles[isle].site, guns, kind, hand, against == "air", ways))


## Where this kind can't stand on this island: worked out once, then known.
func _where_not(kind: String) -> void:
	var site: String = w.d.isles[isle].site
	var key := "%s %s %s" % [site, kind, str(Cover.gear(w, isle).size())] if kind != "" and not theirs else ""
	if stop_task >= 0 and WorkerThreadPool.is_task_completed(stop_task):
		WorkerThreadPool.wait_for_task_completion(stop_task)
		stop_task = -1
		no_go[stop_for] = stop_found
	if key != "" and not no_go.has(key) and stop_task < 0:
		stop_for = key
		stop_task = WorkerThreadPool.add_task(_find_no_go.bind(site, kind))
	var put: PackedByteArray = no_go.get(key, PackedByteArray())
	table.stops(put)


func _find_no_go(site: String, kind: String) -> void:
	var n := Table.NO_GO
	var out := PackedByteArray()
	out.resize(n * n)
	for i in n * n:
		var p := (Vector2(i % n + 0.5, floorf(float(i) / n) + 0.5) / n * 2.0 - Vector2.ONE) * Table.NEAR
		out[i] = 0 if Cover.why_not(site, kind, p, []) in ["", "THAT IS WATER"] else 255
	stop_found = out


func _wait() -> void:
	if task >= 0:
		WorkerThreadPool.wait_for_task_completion(task)
		task = -1


func _exit_tree() -> void:
	_wait()
	if stop_task >= 0:
		WorkerThreadPool.wait_for_task_completion(stop_task)
		stop_task = -1


## What all guns see, how each way in is covered, and what the one in his hand would change. (Runs beside the game: it only reads the land, and `masks`,
## which nobody else touches meanwhile.)
func _work(site: String, guns: Array, kind: String, hand: Vector2, air: bool, on: Array) -> void:
	var from := Time.get_ticks_usec()
	var c := Cover.middle(site)
	var out := {"guns": [], "hand": kind in ["flak", "coast", "sam"], "lanes": [], "with": []}
	for q: Array in guns:
		if (q[0] == "coast") != air:
			out.guns.append(_seen_by(c, q[0], q[1], true))
	if out.hand:
		out.guns = (out.guns as Array).slice(0, Table.BLOCKS - 1)
		out.guns.append(_seen_by(c, kind, hand, false))
	var big := guns.filter(func(q: Array) -> bool: return q[0] == "coast").map(func(q: Array) -> Vector2: return q[1])
	for way: Array in on:
		out.lanes.append(Cover.lane(site, way, big))
		out.with.append(Cover.lane(site, way, big + [hand]) if kind == "coast" else out.lanes.back())
	if kind != "":
		out["card"] = FortCard.facts(site, kind, hand, guns, on, out)
	found = out
	paint_ms = (Time.get_ticks_usec() - from) / 1000.0


## One gun for the table: [where it stands, how far it reaches and at what, what it sees].
func _seen_by(c: Vector3, kind: String, p: Vector2, keep: bool) -> Array:
	var key := "%s %s %s" % [c, kind, p]
	if masks.has(key):
		return masks[key]
	var sea := kind == "coast"
	var out := [Vector4(p.x, p.y, Supply.KINDS[kind].reach, 1.0 if sea else 2.0), Table.block(Cover.fan(c, p, kind, Cover.SHIP if sea else Cover.PLANE, Table.RAYS, Table.STEP))]
	if keep:
		masks[key] = out
	return out


# ---------------------------------------------------------------- drawing

func tick(dt: float, up: bool, corner: Vector2) -> void:
	visible = up and w != null
	table.render_target_update_mode = SubViewport.UPDATE_ALWAYS if visible else SubViewport.UPDATE_DISABLED
	if not visible:
		return
	t += dt
	at = corner
	beside = corner + Vector2(WIDE + 6.0, 0)
	hole.position = at
	_shading()
	queue_redraw()


## Where a place on the island is written about: exactly there. up: metres above the ground.
func dot(p: Vector2, up := 0.0) -> Vector2:
	return (at + table.on_glass(p, up) * WIDE).round()


func _inside(p: Vector2, edge := 6.0) -> bool:
	return Rect2(at, Vector2(WIDE, WIDE)).grow(-edge).has_point(p)


func _draw() -> void:
	if w == null:
		return
	for i in ways.size():
		if show == null or show.way == i:
			_lane(i)
	_tops()
	if theirs:
		for s: Array in stands:
			if s[0] in ["flak", "sam", "mast"]:
				_flag({"flak": "flak", "sam": "sam", "mast": "radar"}[s[0]], Vector2(s[1], s[2]), Pix.RED)
	var near_first := range(posts.size())             # (what stands nearer is drawn on top of what stands behind it)
	near_first.sort_custom(func(a: int, b: int) -> bool: return dot(posts[a][1]).y < dot(posts[b][1]).y)
	for i: int in near_first:
		var dark: bool = int(Supply.KINDS[posts[i][0]].power) < 0 and not Supply.lit(w, isle)
		var plain: bool = mode == "list" and Supply.KINDS.has(rows()[sel]) and rows()[sel] != posts[i][0]      # (the kind the list is on stands out)
		var p := _flag(posts[i][0], posts[i][1], Color(0.50, 0.52, 0.58) if dark and fmod(t, 1.0) < 0.6 else (Color(0.27, 0.46, 0.68) if plain else WarMap.BLUE))
		for k in int(posts[i][2]) - 1:                # better ones have gold marks under them
			draw_rect(Rect2(p + Vector2(-4 + k * 5, 5), Vector2(5, 4)), Color(0.04, 0.05, 0.09, 0.9))
			draw_rect(Rect2(p + Vector2(-3 + k * 5, 6), Vector2(3, 2)), Pix.GOLD)
	for i in ways.size():
		if show == null or show.way == i:
			_way(i)
	if show:
		show.draw()
	elif mode != "list":
		_cursor()
	_scale()
	Pix.panel(self, Rect2(at - Vector2(2, 2), Vector2(WIDE + 4, WIDE + 4)), Color(0, 0, 0, 0))
	Pix.panel(self, Rect2(beside - Vector2(0, 2), Vector2(SIDE, WIDE + 4)), Color(0.05, 0.06, 0.11, 0.96))
	if theirs:
		_from_above(beside + Vector2(8, 6))
	elif show:
		show.panel(beside + Vector2(8, 6), SIDE - 16.0)
	elif mode == "place":
		FortCard.draw(self, beside + Vector2(8, 6), SIDE - 16.0, WIDE)
	else:
		_list(beside + Vector2(8, 6))
	Pix.text(self, at + Vector2(0, -17), "%s FROM ABOVE" % w.title(isle) if theirs else "DEFENSES OF %s" % w.title(isle), Pix.PAPER)
	Pix.text(self, Vector2(beside.x + SIDE, at.y - 17), "%d CRATES" % int(w.d.isles[isle].crates) if not theirs else "DAY %d" % int(w.d.day), Pix.GOLD, 1, 2)


## The highest places, with their metres.
func _tops() -> void:
	for p: Array in Table.peaks(w.d.isles[isle].site):
		var q := dot(p[0])
		if not _inside(q, 10.0) or q.x > at.x + WIDE - 26.0 or posts.any(func(o: Array) -> bool: return absf(dot(o[1]).x - q.x - 8.0) < 18.0 and absf(dot(o[1]).y - q.y) < 13.0):
			continue
		for k in 3:
			draw_rect(Rect2(q.x - k, q.y - 3 + k, 1 + k * 2, 1), Color(0.10, 0.06, 0.05, 0.9))
		var s := str(roundi(p[1]))
		Pix.text(self, q + Vector2(5, -5), s, Color(0.12, 0.08, 0.06), 1, 0, false)
		Pix.text(self, q + Vector2(4, -6), s, Color(1.0, 0.98, 0.90), 1, 0, false)


## A sign on a pole: when the table is tilted, it stands above its place. Returns where the sign is.
func _flag(kind: String, p: Vector2, col: Color) -> Vector2:
	var foot := dot(p)
	var pole := roundf(9.0 * smoothstep(0.08, 0.4, float(table.now[0])))
	if not _inside(foot, 2.0):
		return foot
	var top := foot - Vector2(0, pole)
	if pole > 5.0:
		draw_rect(Rect2(foot.x - 1, foot.y - pole, 3, pole + 1), Color(0.03, 0.04, 0.07, 0.8))
		draw_rect(Rect2(foot.x, foot.y - pole, 1, pole), col)
	icon(kind, top, col)
	return top


## How high the colours are, how far a kilometre is, and where north is.
func _scale() -> void:
	var p := at + Vector2(5, WIDE - 18)
	draw_rect(Rect2(p - Vector2(2, 3), Vector2(104, 19)), Color(0.03, 0.04, 0.08, 0.72))
	for i in 24:
		var f := i / 23.0 * 5.0
		var k := mini(int(f), 4)
		draw_rect(Rect2(p.x + 9 + i * 2, p.y + 1, 2, 5), table.ramp[k].lerp(table.ramp[k + 1], f - k))
	Pix.text(self, p + Vector2(0, -1), "0", Pix.PAPER)
	Pix.text(self, p + Vector2(100, -1), "%d M" % roundi(table.top), Pix.PAPER, 1, 2)
	Pix.text(self, p + Vector2(0, 8), "LINES EVERY %d M" % int(table.lines), Pix.DIM)
	var n := at + Vector2(WIDE - 13, 14)
	draw_circle(n, 9.0, Color(0.03, 0.04, 0.08, 0.72))
	var up := Vector2.UP.rotated(-float(table.now[1]))
	Pix.line(self, n, n + up * 7.0, Pix.RED, 1.0)
	Pix.line(self, n, n - up * 6.0, Pix.DIM, 1.0)
	draw_rect(Rect2((n + up * 7.0).round() - Vector2.ONE, Vector2(3, 3)), Pix.RED)


## The way in, piece by piece: red where nobody sees them, blue where a gun does, gold where they are hit from two sides.
func _lane(i: int) -> void:
	var way: Array = ways[i]
	var all: Array = known.get("with", [])
	var pieces: Array = all[i] if i < all.size() else []
	for k in pieces.size():
		var q: Array = pieces[k]
		var a := dot(Cover.on_way(way, Cover.PIECE * (k + 0.62)))
		var b := dot(Cover.on_way(way, Cover.PIECE * (k + 1.38)))
		if not _inside(a, 3.0) or not _inside(b, 3.0):
			continue
		var col: Color = Color(0.86, 0.88, 0.94, 0.8) if theirs else LANE[3 if q[1] >= Cover.CROSS else mini(q[0], 2)]
		if i == taken_way and fmod(t + k * 0.07, 0.7) > 0.55:
			col = Color.WHITE
		Pix.line(self, a + Vector2.ONE, b + Vector2.ONE, Color(0.03, 0.04, 0.07, 0.8), 2.0 if q[0] < 2 else 3.0)
		Pix.line(self, a, b, col, 2.0 if q[0] < 2 else 3.0)


## Where they come ashore, and at the other end of the way how long our guns have them.
func _way(i: int) -> void:
	var way: Array = ways[i]
	var col := Color(0.86, 0.88, 0.94)
	var all: Array = known.get("with", [])
	var secs: Array = Cover.seconds(all[i], way) if i < all.size() else [0.0, 0.0, 0.0]
	if not theirs:
		col = Pix.RED if secs[0] < 25.0 else (Pix.GOLD if secs[1] >= 25.0 else (Pix.GREEN if secs[0] >= 110.0 else WarMap.BLUE))
	if i == taken_way and fmod(t, 0.6) < 0.3:
		col = Color.WHITE
	var head := dot(Cover.on_way(way, 10.0))
	var back := (Vector2(dot(Cover.on_way(way, 420.0))) - head).normalized()
	for o: Vector2 in [Vector2.ONE, Vector2.ZERO] if _inside(head, 9.0) else []:      # (tilted or from close up the beach may lie beyond the map's edge)
		var c := Color(0.03, 0.04, 0.07, 0.8) if o == Vector2.ONE else col
		for s: float in [-0.65, 0.65]:
			Pix.line(self, head + o, head + o + back.rotated(s) * 8.0, c, 2.0)
	if theirs:
		return
	var tail := head
	for k in range(4, 26):
		var q := dot(Cover.on_way(way, k * 150.0))
		if not _inside(q, 14.0):
			break
		tail = q
	var s := "THEY COME" if i == taken_way else ("NO GUN" if secs[0] < 1.0 else "%d S" % int(secs[0]))
	var p := ((tail if tail.distance_to(head) > 12.0 else head + back * 12.0) + back * 9.0 + Vector2(0, -4)).clamp(at + Vector2(Pix.wide(s) * 0.5 + 4, 4), at + Vector2(WIDE - Pix.wide(s) * 0.5 - 4, WIDE - 30))
	draw_rect(Rect2(roundf(p.x - Pix.wide(s) * 0.5) - 2, p.y - 2, Pix.wide(s) + 4, 12), Color(0.03, 0.04, 0.08, 0.66))
	Pix.text(self, p, s, col, 1, 1)


func _cursor() -> void:
	var p := dot(spot)
	var col := Color.WHITE
	if mode == "place":
		var kind := rows()[sel]
		var ok := Cover.why_not(w.d.isles[isle].site, kind, spot, posts) == ""
		col = Pix.GREEN if ok else Pix.RED
		p = _flag(kind, spot, col)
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
			draw_rect(Rect2(p.x - 3, y - 1, SIDE - 10, 10), Color(Pix.FIRE, 0.92 if mode == "list" else 0.45))
		var col := Color.WHITE if on else Pix.PAPER
		if what == TAKE:
			Pix.text(self, Vector2(p.x, y), "TAKE SOMETHING DOWN", col)
		elif what == AUTO:
			Pix.text(self, Vector2(p.x, y), "COMMAND BUILDS", col)
			Pix.text(self, Vector2(p.x + SIDE - 16, y), "YES" if w.d.auto else "NO", col, 1, 2)
		elif what == BETTER:
			Pix.text(self, Vector2(p.x, y), "MAKE A GUN BETTER", col)
		elif what == TRY:
			Pix.text(self, Vector2(p.x, y), "REHEARSE THEIR LANDING", col)
		elif Supply.FIELD.has(what):
			var n := int(w.d.isles[isle][what])
			var costs: Array = Supply.FIELD[what].cost
			_price(Vector2(p.x, y), Supply.FIELD[what].name, "%d/%d" % [n, costs.size()], int(costs[n]) if n < costs.size() else 0, Supply.why_not_field(w, isle, what) == "", on)
		else:
			var k: Dictionary = Supply.KINDS[what]
			_price(Vector2(p.x, y), k.name, "%d/%d" % [Supply.many(w, isle, what), k.most], int(k.cost), Supply.why_not(w, isle, what) == "", on)
		y += 10.0
	y += 3.0
	draw_rect(Rect2(p.x, y, SIDE - 16, 1), Color(Pix.FIRE, 0.8))
	y += 6.0
	if says_t > 0.0:
		for l in Pix.wrap(says, 29):
			Pix.text(self, Vector2(p.x, y), l, says_col)
			y += 10.0
		return
	var text: String = {TRY: "Watch their ships come in on the table, from every side in turn, against the guns as they stand now. No planes, and without you.", TAKE: "All its crates but one come back.", AUTO: "Command builds and sends supplies every night. As soon as you build something yourself, it stops.",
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
