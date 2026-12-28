class_name FortCard
## What a commander wants to know before he puts a gun somewhere: how high the ground is and what kind of ground, a cut through the land along its line of
## sight, what it can't see, and what it changes on each way in. `facts` works it out (on another core, with the rest: fort_map.gd), `draw` writes it down.

const COLS := 86                  # the cut has so many columns, two pixels each
const TALL := 40.0
const LONG := {"N": "NORTH", "NE": "NORTH EAST", "E": "EAST", "SE": "SOUTH EAST", "S": "SOUTH", "SW": "SOUTH WEST", "W": "WEST", "NW": "NORTH WEST"}


## Everything about one of this kind at p. so_far: the lanes without and with it.
static func facts(site: String, kind: String, p: Vector2, guns: Array, ways: Array, so_far: Dictionary) -> Dictionary:
	var c := Cover.middle(site)
	var k: Dictionary = Supply.KINDS[kind]
	var sea := kind == "coast"
	var form := Cover.form(site, p)
	var out := {"kind": kind, "at": p, "what": form[0], "above": form[1], "high": form[2], "rows": [], "look": -1, "blind": 0.0, "cut": [], "helped": 0, "covers": []}
	# ---- the ways in, before and after
	var most := -1.0
	for i in ways.size():
		var was := Cover.seconds(so_far.lanes[i], ways[i])
		var now := Cover.seconds(so_far.with[i], ways[i])
		out.rows.append([LONG[AirMap.compass(ways[i][0])], was, now])
		var worth: float = (now[0] - was[0]) if sea else -absf(Cover.on_way(ways[i], 0.0).angle_to(p))
		if worth > most or out.look < 0:
			most = worth
			out.look = i
	if out.look < 0:
		return out
	# ---- the cut: from here to the water of the way it sees best
	var reach: float = k.get("reach", 1500.0)
	var to := Cover.on_way(ways[out.look], minf(1100.0, float(ways[out.look][2]) - float(ways[out.look][1]))) - p
	var dir := to.normalized()
	out["dir"] = dir
	out["reach"] = reach
	var eye := World.floor_y(c.x + p.x, c.z + p.y) + float(Cover.EYES.get(kind, 6.0))
	out["eye"] = eye
	var steep := -1e9
	for i in COLS:
		var far := (i + 0.5) * reach / COLS
		var at := Vector2(c.x + p.x + dir.x * far, c.z + p.y + dir.y * far)
		var y := World.land(at.x, at.y)
		var top := maxf(y, 0.0)
		var trees := World.treetops(at.x, at.y) if y > 5.0 else 0.0
		var line := eye + maxf(steep, -9.0) * far             # below this height it sees nothing here
		out.cut.append([y, trees, line if steep > -1e8 else 0.0])
		if far > 20.0:
			steep = maxf(steep, (top + trees - eye) / far)
	# ---- what is hidden from it, all round
	if sea or k.against == "air":
		var fan := Cover.fan(c, p, kind, Cover.SHIP if sea else Cover.PLANE, 60, 100.0)
		var all := 0
		var seen := 0
		for r in 60:
			var way := Vector2.from_angle(r * TAU / 60.0)
			for i in fan[r].size():
				var q := p + way * (i + 1) * 100.0
				if not sea or World.land(c.x + q.x, c.z + q.y) <= 0.0:
					all += 1
					seen += fan[r][i]
		out.blind = 1.0 - float(seen) / maxf(all, 1.0)
	if not sea:
		for g: Array in guns:                             # guns that cover each other: whoever comes for one of them is shot at by the next
			if g[0] in ["flak", "sam"] and (g[1] as Vector2).distance_to(p) < float(Supply.KINDS[g[0]].reach) * 0.8 and Cover.sees(c, g[1], g[0], p, World.floor_y(c.x + p.x, c.z + p.y) + 60.0):
				out.helped += 1
	if k.against == "air":
		for q: Array in [["THE RUNWAY", Vector2.ZERO], ["THE HANGARS", Vector2(134, 20)]]:
			if (q[1] as Vector2).distance_to(p) < reach and Cover.sees(c, p, kind, q[1], World.floor_y(c.x + q[1].x, c.z + q[1].y) + 120.0):
				out.covers.append(q[0])
		for g: Array in guns:
			if g[0] == "power" and (g[1] as Vector2).distance_to(p) < reach:
				out.covers.append("A GENERATOR")
				break
	return out


## The verdict, in one or two sentences.
static func verdict(f: Dictionary) -> Array:
	if f.kind == "coast":
		var closed := ""
		var crossed := ""
		var gain := 0.0
		var cross := 14.0
		for r: Array in f.rows:
			gain += r[2][0] - r[1][0]
			if r[1][0] < 25.0 and r[2][0] >= 45.0:
				closed = r[0]
			if r[2][1] - r[1][1] >= cross:
				cross = r[2][1] - r[1][1]
				crossed = r[0]
		if gain < 20.0:
			return ["From here it sees hardly any of the water they cross.", Pix.RED]
		if crossed != "" and closed != "":
			return ["It closes the gap in the %s, and makes crossfire there: two sides hit at once." % closed.to_lower() if closed == crossed else "It closes the gap in the %s, and makes crossfire in the %s." % [closed.to_lower(), crossed.to_lower()], Pix.GREEN]
		if crossed != "":
			return ["Crossfire in the %s: they are hit from two sides at once." % crossed.to_lower(), Pix.GOLD]
		if closed != "":
			return ["It closes the gap in the %s. Nobody saw them there." % closed.to_lower(), Pix.GREEN]
		return ["More fire, but from the same side as the others.", Pix.PAPER]
	if f.kind in ["flak", "sam"]:
		if f.covers.is_empty():
			return ["It covers nothing that they come for.", Pix.RED]
		return ["It covers %s. %s" % [" and ".join(f.covers).to_lower(), "No other gun covers it." if f.helped == 0 else ("%d other gun%s this one." % [f.helped, " covers" if f.helped == 1 else "s cover"])], Pix.PAPER if f.helped == 0 else Pix.GREEN]
	var by := "No flak or launcher covers it." if f.helped == 0 else "%d gun%s it against planes." % [f.helped, " covers" if f.helped == 1 else "s cover"]
	return [by + (" Their bombers look for it first." if f.kind == "power" else ""), Pix.RED if f.helped == 0 and f.kind == "power" else (Pix.GREEN if f.helped > 1 else Pix.PAPER)]


static func draw(m: FortMap, p: Vector2, wide: float, tall: float) -> void:
	var kind := m.rows()[m.sel]
	var k: Dictionary = Supply.KINDS[kind]
	var why := Cover.why_not(m.w.d.isles[m.isle].site, kind, m.spot, m.posts)
	var f: Dictionary = m.known.get("card", {})
	var y := p.y
	Pix.text(m, Vector2(p.x, y), k.name, Pix.PAPER)
	Pix.text(m, Vector2(p.x + wide, y), str(int(k.cost)), Pix.GOLD, 1, 2)
	m._crate(Vector2(p.x + wide - 15.0, y), Pix.GOLD)
	y += 13.0
	if f.is_empty() or f.kind != kind:
		return
	Pix.text(m, Vector2(p.x, y), f.what, Pix.GOLD)
	Pix.text(m, Vector2(p.x + wide, y), "%d M UP" % roundi(f.high), Pix.PAPER, 1, 2)
	y += 10.0
	var a := roundi(f.above)
	Pix.text(m, Vector2(p.x, y), "LEVEL WITH THE LAND AROUND" if absi(a) < 3 else "%d M %s THE LAND AROUND" % [absi(a), "ABOVE" if a > 0 else "BELOW"], Pix.DIM)
	y += 13.0
	if f.has("dir"):
		_cut(m, Vector2(p.x, y), wide, f)
		y += TALL + 15.0
	if kind == "coast":
		Pix.text(m, Vector2(p.x, y), "SECONDS IN SIGHT", Pix.DIM)
		Pix.text(m, Vector2(p.x + wide - 42.0, y), "NOW", Pix.DIM, 1, 2)
		Pix.text(m, Vector2(p.x + wide, y), "THEN", Pix.DIM, 1, 2)
		y += 10.0
		for r: Array in f.rows:
			var was: Array = r[1]
			var now: Array = r[2]
			var more: bool = now[0] - was[0] > 4.0
			m.draw_rect(Rect2(p.x, y + 2, 4, 4), Pix.RED if now[0] < 25.0 else (Pix.GOLD if now[1] >= 25.0 else WarMap.BLUE))
			Pix.text(m, Vector2(p.x + 8, y), r[0], Pix.PAPER if more else Pix.DIM)
			if now[1] >= 9.0:
				Pix.text(m, Vector2(p.x + wide - 72.0, y), "CROSS", Pix.GOLD, 1, 2)
			Pix.text(m, Vector2(p.x + wide - 42.0, y), str(int(was[0])), Pix.DIM if was[0] >= 25.0 else Pix.RED, 1, 2)
			Pix.text(m, Vector2(p.x + wide, y), str(int(now[0])), Pix.GREEN if more else Pix.DIM, 1, 2)
			y += 10.0
		Pix.text(m, Vector2(p.x, y), "HOLDS WITHOUT YOU", Pix.DIM)
		Pix.text(m, Vector2(p.x + wide, y), "%d%%" % roundi(m.w.alone(m.isle) * 100.0), Pix.DIM, 1, 2)
		y += 13.0
	if f.kind in ["coast", "flak", "sam"]:
		Pix.text(m, Vector2(p.x, y), "BLIND SPOTS", Pix.DIM)
		Pix.text(m, Vector2(p.x + wide, y), "%d%%" % roundi(f.blind * 100.0), Pix.RED if f.blind > 0.6 else Pix.PAPER, 1, 2)
		y += 12.0
	m.draw_rect(Rect2(p.x, y, wide, 1), Color(Pix.FIRE, 0.8))
	y += 5.0
	var says: Array = [why, Pix.RED] if why != "" else verdict(f)
	if m.says_t > 0.0:
		says = [m.says, m.says_col]
	for l in Pix.wrap(says[0], 29):
		if y < m.beside.y + tall - 8.0:
			Pix.text(m, Vector2(p.x, y), l, says[1])
		y += 10.0


## The land between it and the water, cut open: what stands in the way, and how much lies in its shadow.
static func _cut(m: FortMap, p: Vector2, wide: float, f: Dictionary) -> void:
	var sea: bool = f.kind == "coast"
	var most := 60.0 if sea else 330.0
	for q: Array in f.cut:
		most = maxf(most, (q[0] + q[1]) * 1.12)
	most = maxf(most, f.eye * 1.15)
	var per := (TALL - 6.0) / most
	var foot := p.y + TALL - 4.0
	m.draw_rect(Rect2(p, Vector2(wide, TALL)), Color(0.09, 0.13, 0.22))
	var last := -1
	for i in COLS:
		var q: Array = f.cut[i]
		var x := p.x + i * 2.0
		var y := maxf(q[0], 0.0)
		var hidden: bool = q[2] > (Cover.SHIP if sea else y)
		if q[0] > 0.0:
			var k := clampf(y / m.table.top, 0.0, 1.0) * 5.0
			var n := mini(int(k), 4)
			var col := m.table.ramp[n].lerp(m.table.ramp[n + 1], k - n)
			m.draw_rect(Rect2(x, roundf(foot - y * per), 2, foot - roundf(foot - y * per) + 4.0), col * Color(0.86, 0.86, 0.86))
			m.draw_rect(Rect2(x, roundf(foot - y * per), 2, 1), col.lightened(0.35))
			if q[1] > 0.0:
				m.draw_rect(Rect2(x, roundf(foot - (y + q[1]) * per) - 1.0, 2, maxf(roundf(q[1] * per), 2.0)), Color(0.16, 0.34, 0.17))
		else:
			m.draw_rect(Rect2(x, foot, 2, 4), Color(0.90, 0.24, 0.18) if hidden and sea else (Color(0.34, 1.0, 0.52) if sea else Color(0.10, 0.26, 0.42)))
			if not hidden:
				last = i
		if not sea and q[2] > y + most * 0.02:            # planes that fly in here are not seen
			for h in range(int(foot - minf(q[2] * per, TALL - 5.0)), int(foot - y * per)):
				if (h + i) % 3 == 0:
					m.draw_rect(Rect2(x, h, 2, 1), Color(0.95, 0.26, 0.20, 0.75))
	var eye := Vector2(p.x + 1.0, roundf(foot - f.eye * per))
	if sea and last >= 0:
		Pix.line(m, eye, Vector2(p.x + last * 2.0, foot - Cover.SHIP * per), Color(0.40, 1.0, 0.56, 0.75), 1.0)
	m.draw_rect(Rect2(eye - Vector2(1, 2), Vector2(4, 4)), WarMap.BLUE)
	Pix.panel(m, Rect2(p - Vector2.ONE, Vector2(wide + 2, TALL + 2)), Color(0, 0, 0, 0))
	Pix.text(m, p + Vector2(0, TALL + 3), "TO THE %s" % LONG[AirMap.compass(f.dir)], Pix.DIM)
	Pix.text(m, p + Vector2(wide, TALL + 3), AirMap.km(f.reach), Pix.DIM, 1, 2)
