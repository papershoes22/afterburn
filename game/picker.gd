class_name Picker
extends RefCounted
## The page where a plane is picked for a mission (Screens "hangar"), in four designs to choose from: --hangar board, shelves, line or list. Without it: the page as it was. The plane itself flies behind
## the lettering (Game.rig "hangar"); right stick, mouse or I J K L turn the camera round it. The small pictures: album.gd.

const DARK := Color(0.03, 0.04, 0.09, 0.74)
const TW := 40                    # one small picture
const TH := 28
const SW := 33                    # ... and on a shelf, where twelve have to stand side by side

var s: Screens
var look := ""
var album: Album
var rows := []                    # the shelves: [title, [numbers in the fleet]]
var col := 0                      # the column he came from, going up and down
var beside := []                  # "line": his neighbours in the formation, [Craft, number]
var slide := 0.0                  # ... and how far they still have to move


func _init(screens: Screens) -> void:
	s = screens
	if Main.args.has("--hangar"):
		look = Main.args[Main.args.find("--hangar") + 1]


func opens() -> void:
	rows = []
	for k: Array in Planes.KINDS:
		var here := []
		for i in s.fleet.size():
			if s.fleet[i].id in k[1]:
				here.append(i)
		if not here.is_empty():
			rows.append([k[0], here])
	var given := range(s.fleet.size()).filter(func(i: int) -> bool: return not rows.any(func(r: Array) -> bool: return i in r[1]))
	if not given.is_empty():                          # (a mission of its own: the shuttle, the big rocket)
		rows.append(["FOR THIS MISSION", given])
	if look == "":
		return
	if album == null:
		album = Album.new()
		s.m.add_child(album)
	album.want(s.fleet, TW if look != "shelves" else SW, TH)
	_stand()


## In the order of the shelves, so that whoever stands beside another one here does so on the page as well.
func sorted(fleet: Array) -> Array:
	if look == "":
		return fleet
	var out := []
	for k: Array in Planes.KINDS:
		for id: String in k[1]:
			out.append_array(fleet.filter(func(p: Dictionary) -> bool: return p.id == id))
	out.append_array(fleet.filter(func(p: Dictionary) -> bool: return not p in out))
	return out


## Which shelf, and where on it.
func at() -> Vector2i:
	for r in rows.size():
		var c: int = (rows[r][1] as Array).find(s.sel)
		if c >= 0:
			return Vector2i(c, r)
	return Vector2i.ZERO


func after(step: Vector2i) -> int:
	if look == "" or look == "line" and step.x != 0:
		return posmod(s.sel + (step.x if step.x != 0 else step.y), s.items.size())
	var q := at()
	var here: Array = rows[q.y][1]
	if look == "list":                                # down the list, and on in the next shelf
		if step.x != 0:
			return (rows[posmod(q.y + step.x, rows.size())][1] as Array)[0]
		var all := []
		for r: Array in rows:
			all.append_array(r[1])
		return all[posmod(all.find(s.sel) + step.y, all.size())]
	if step.x != 0:
		col = posmod(q.x + step.x, here.size())
		return here[col]
	if look == "board":                               # shelves of more than six have two rows
		var flat := _board_rows()
		var r := 0
		for i in flat.size():
			if s.sel in flat[i]:
				r = i
		var c: int = (flat[r] as Array).find(s.sel)
		var to: Array = flat[posmod(r + step.y, flat.size())]
		return to[mini(c, to.size() - 1)]
	var to: Array = rows[posmod(q.y + step.y, rows.size())][1]
	return to[0] if look != "shelves" else to[mini(q.x, to.size() - 1)]


func _board_rows() -> Array:
	var out := []
	for r: Array in rows:
		for i in range(0, (r[1] as Array).size(), 6):
			out.append((r[1] as Array).slice(i, i + 6))
	return out


func tick(dt: float) -> void:
	var g := s.m.game
	var by := s.m._right()
	if by == Vector2.ZERO:
		by = Vector2(Press.axis("head_left", "head_right"), Press.axis("head_down", "head_up"))
	g.table_cam.turn(by, s.m.mouse_now, dt)
	s.m.mouse_now = Vector2.ZERO
	if album:
		album.tick()
	if look != "":
		_stand()
	if look == "line":
		_fly_beside(dt)


## Where the plane stands in the picture, so that nothing is written over it.
func _stand() -> void:
	var g := s.m.game.table_cam
	var w := maxf(s.size.x, 1.0)
	match look:
		"board": g.stands = Vector2((248.0 + w) / w - 1.0, 0.44)
		"shelves": g.stands = Vector2((190.0 + w) / w - 1.0, 0.16)
		"line": g.stands = Vector2(0.0, 0.26)
		"list": g.stands = Vector2((214.0 + w) / w - 1.0, 0.36)
		"bare": g.stands = Vector2.ZERO
	g.apart = {"board": 1.30, "shelves": 1.02, "line": 1.75, "list": 1.15}.get(look, 1.0)


func draws(w: float, h: float) -> bool:
	match look:
		"board": _board(w, h)
		"shelves": _shelves(w, h)
		"line": _line(w, h)
		"list": _list(w, h)
		"bare": pass                                 # (pictures of the plane alone)
		_: return false
	return true


# ---------------------------------------------------------------- pieces all four share

func _head(w: float) -> void:
	s.draw_rect(Rect2(0, 0, w, 17), DARK)
	var what: String = s._about().get("name", "ENDLESS")
	if s.pick == Sorties.FREE:
		what = "FREE FIRE: " + str(Sorties.PLACES[Sorties.place].town_name)
	elif s.pick == Sorties.ISLE:
		what += ": " + str(Isles.PLANS[Orders.order.plan].name)
	Pix.text(s, Vector2(8, 5), "CHOOSE YOUR PLANE" if s.fleet.size() > 1 else "YOUR PLANE FOR THIS ONE", Pix.PAPER)
	Pix.text(s, Vector2(w - 8, 5), what, Pix.FIRE, 1, 2)


func _foot(w: float, h: float, how: String) -> void:
	s.draw_rect(Rect2(0, h - 14, w, 14), DARK)
	Pix.text(s, Vector2(roundf(w * 0.5), h - 10), "%s   %s: TURN   %s: FLY   %s: BACK" % [how, "R STICK" if Main.by_pad else "MOUSE", Main.key("ok"), Main.key("no")], Pix.DIM, 1, 1)


## "" = nothing to say, else [one word, colour, the whole sentence]
func _state(p: Dictionary) -> Array:
	var about := s._about()
	if Ranks.locked(p, int(s.m.save.pilot)):
		return ["LOCKED", Pix.GOLD, "YOURS AS %s: %d POINTS TO GO" % [Ranks.LIST[int(p.earn)][0], int(Ranks.LIST[int(p.earn)][1]) - int(s.m.save.pilot)]]
	var no := Planes.why_not(p, about)
	if no != "":
		return ["NO", Pix.GOLD, no]
	if about.get("best", "") == p.id:
		return ["BEST", Pix.GREEN, "BEST FOR THIS MISSION"]
	return []


## One small picture. A green corner: best for this. Dark: not for this one, or not yet his.
func _card(i: int, x: float, y: float, on: bool, wide := TW) -> void:
	var p: Dictionary = s.fleet[i]
	var st := _state(p)
	var shut: bool = not st.is_empty() and st[0] in ["LOCKED", "NO"]
	var r := Rect2(x, y, wide, TH)
	s.draw_rect(r, Color(0.10, 0.12, 0.19, 0.85) if not on else Color(0.30, 0.20, 0.13, 0.95))
	var pic := Album.of(p.id, wide, TH)
	if pic:
		s.draw_texture(pic, r.position, Color.WHITE if not shut else Color(0.34, 0.36, 0.46))
	if not st.is_empty() and st[0] == "BEST":
		for k in 6:
			s.draw_rect(Rect2(x, y + k, 6 - k, 1), Pix.GREEN)
	elif not st.is_empty() and st[0] == "LOCKED":     # a small lock
		s.draw_rect(Rect2(x + wide - 9, y + TH - 7, 6, 5), Pix.GOLD)
		s.draw_rect(Rect2(x + wide - 8, y + TH - 10, 4, 3), Pix.GOLD, false)
	if on:
		s.draw_rect(Rect2(x - 1, y - 1, wide + 2, TH + 2), Pix.FIRE if fmod(s.t, 0.7) < 0.5 else Pix.GOLD, false)


## Everything there is to know about it, in a column. mine: a second mark on each bar for the plane he flies now.
func _info(p: Dictionary, x: float, y: float, wide: float, mine: Dictionary = {}) -> float:
	Pix.text(s, Vector2(x, y), p.name, Pix.PAPER, 2)
	if Pix.wide(p.name, 2) + 8 + Pix.wide(p.role) <= wide:
		Pix.text(s, Vector2(x + Pix.wide(p.name, 2) + 8, y + 8), p.role, Pix.FIRE)
		y += 20.0
	else:
		Pix.text(s, Vector2(x, y + 18), p.role, Pix.FIRE)
		y += 30.0
	var st := _state(p)
	if not st.is_empty():
		for l in Pix.wrap(st[2], int(wide / 6.0)):
			Pix.text(s, Vector2(x, y), l, st[1])
			y += 10.0
		y += 2.0
	for l in Pix.wrap(p.text, int(wide / 6.0)):
		Pix.text(s, Vector2(x, y), l, Color(0.82, 0.85, 0.92))
		y += 10.0
	y += 3.0
	var bars := Planes.bars(p) if not p.has("trident") and not p.has("shuttle") else []
	var his := Planes.bars(mine) if not mine.is_empty() else []
	var half := floorf(wide * 0.5)
	var cells := int((half - 56.0) / 5.0)
	for i in bars.size():
		var bx := x + (i % 2) * half
		var by := y + (i / 2) * 9.0
		var full := clampf(bars[i][1], 0.03, 1.0) if bars[i][0] != "GUN" or not p.gun.has("none") or p.has("crew") else 0.0
		Pix.text(s, Vector2(bx, by), bars[i][0], Pix.DIM)
		Pix.bar(s, Vector2(bx + 51, by + 1), cells, full * clampf(s.t * 3.0, 0.0, 1.0), Pix.GOLD)
		if not his.is_empty():
			s.draw_rect(Rect2(bx + 51 + clampf(his[i][1], 0.03, 1.0) * cells * 5.0 - 1.0, by - 1, 1, 9), Pix.BLUE)
	y += ceilf(bars.size() / 2.0) * 9.0 + 3.0
	var lx := x
	for k: String in p.load:
		var what := "%d %s" % [int(p.load[k]), Bomb.KINDS[k].one]
		if lx > x and lx + Pix.wide(what) > x + wide:
			lx = x
			y += 10.0
		Pix.text(s, Vector2(lx, y), what, Bomb.KINDS[k].col)
		lx += Pix.wide(what) + 12.0
	if not (p.load as Dictionary).is_empty():
		y += 10.0
	if p.has("card"):
		Pix.text(s, Vector2(x, y), p.card, Pix.GREEN)
		y += 10.0
	return y


# ---------------------------------------------------------------- 1: the board. Everything at a glance

func _board(w: float, h: float) -> void:
	s.draw_rect(Rect2(0, 17, 252, h - 31), DARK)
	var y := 20.0
	for r: Array in rows:
		Pix.text(s, Vector2(5, y), r[0], Pix.DIM if not s.sel in r[1] else Pix.FIRE)
		y += 9.0
		var here: Array = r[1]
		for i in here.size():
			if i > 0 and i % 6 == 0:
				y += TH + 1.0
			_card(here[i], 4.0 + (i % 6) * (TW + 1.0), y, here[i] == s.sel)
		y += TH + 2.0
	var x := 260.0
	var p: Dictionary = s.fleet[s.sel]
	s.draw_rect(Rect2(252, h - 142, w - 252, 128), DARK)
	_info(p, x, h - 139, w - x - 4.0)
	_head(w)
	_foot(w, h, "< > UP DOWN: CHOOSE" if not Main.by_pad else "L STICK: CHOOSE")


# ---------------------------------------------------------------- 2: shelves. One kind at a time, the plane as big as it gets

func _shelves(w: float, h: float) -> void:
	var q := at()
	var x := 6.0
	s.draw_rect(Rect2(0, 17, w, 15), Color(0.03, 0.04, 0.09, 0.55))
	for i in rows.size():
		var title := "%s %d" % [rows[i][0], (rows[i][1] as Array).size()]
		if i == q.y:
			s.draw_rect(Rect2(x - 4, 18, Pix.wide(title) + 8, 13), Pix.FIRE)
		Pix.text(s, Vector2(x, 21), title, Pix.PAPER if i == q.y else Pix.DIM)
		x += Pix.wide(title) + 13.0
	s.draw_rect(Rect2(0, 38, 190, h - 38 - 54), DARK)
	_info(s.fleet[s.sel], 8, 43, 176)
	s.draw_rect(Rect2(0, h - 50, w, 36), DARK)
	var here: Array = rows[q.y][1]
	var gap := minf(SW + 6.0, (w - 8.0 - SW) / maxf(here.size() - 1.0, 1.0))
	var from := roundf((w - gap * (here.size() - 1) - SW) * 0.5)
	for i in here.size():
		if i != q.x:
			_card(here[i], roundf(from + i * gap), h - 46, false, SW)
	_card(here[q.x], roundf(from + q.x * gap), h - 47, true, SW)
	_head(w)
	_foot(w, h, "< >: PLANE   UP DOWN: KIND")


# ---------------------------------------------------------------- 3: the line. They fly side by side, and he walks along them

func _fly_beside(dt: float) -> void:
	var g := s.m.game
	slide = lerpf(slide, 0.0, 1.0 - exp(-7.0 * dt))
	var want := []
	for d: int in [-2, -1, 1, 2]:
		want.append(posmod(s.sel + d, s.fleet.size()))
	if s.fleet.size() < 5:
		want = []
	for b: Array in beside.duplicate():
		if not b[1] in want or not is_instance_valid(b[0]):
			if is_instance_valid(b[0]):
				(b[0] as Craft).queue_free()
			beside.erase(b)
	for n: int in want:
		if not beside.any(func(b: Array) -> bool: return b[1] == n):
			var c := Craft.new()
			g.add_child(c)
			c.set_wings(s.fleet[n])
			c.dress_plane(s.fleet[n])
			c.spun = 1.0
			beside.append([c, n])
	var side := g.player.att.x
	for b: Array in beside:
		var d := posmod(int(b[1]) - s.sel + 2, s.fleet.size()) - 2
		var c: Craft = b[0]
		var off := 0.0
		for i in range(0, d, signi(d)):               # wing tip to wing tip, with room between them
			off += (_half(s.sel + i) + _half(s.sel + i + signi(d))) * 1.02 + 3.0
		c.position = g.player.position + side * off * signf(d) + g.player.att.z * 7.0 * absi(d)
		c.att = g.player.att
		c.frame = g.player.frame
		c.vel = g.player.vel
		c.thrust = 0.4
		c.show_body(dt, g.fx.now)


func _half(n: int) -> float:
	var p: Dictionary = s.fleet[posmod(n, s.fleet.size())]
	return (p.tips as Vector3).x * float(p.size)


func leaves() -> void:
	for b: Array in beside:
		if is_instance_valid(b[0]):
			(b[0] as Craft).queue_free()
	beside = []


func _line(w: float, h: float) -> void:
	var q := at()
	var mid := roundf(w * 0.5)
	var g := s.m.game
	for b: Array in beside:                           # their names, under each of them
		if is_instance_valid(b[0]) and not g.cam.is_position_behind((b[0] as Craft).position):
			var on := g.cam.unproject_position((b[0] as Craft).position) / Vector2(g.get_viewport().get_visible_rect().size) * Vector2(w, h)
			if on.x > 30 and on.x < w - 30 and on.y > 30 and on.y < h - 140:
				Pix.text(s, on + Vector2(0, 16), s.fleet[b[1]].name, Color(Pix.PAPER, 0.75), 1, 1)
	s.draw_rect(Rect2(0, 17, w, 15), Color(0.03, 0.04, 0.09, 0.55))
	var all := s.fleet.size()
	var step := floorf((w - 16.0) / all)
	var x := roundf((w - step * all) * 0.5)
	var from := 0.0                                   # the name of his kind; the others only where they don't touch it
	for i in q.y:
		from += (rows[i][1] as Array).size() * step
	var title := Rect2(clampf(x + from + (rows[q.y][1] as Array).size() * step * 0.5, Pix.wide(rows[q.y][0]) * 0.5 + 4.0, w - Pix.wide(rows[q.y][0]) * 0.5 - 4.0) - Pix.wide(rows[q.y][0]) * 0.5 - 6.0, 24, Pix.wide(rows[q.y][0]) + 12.0, 7)
	for i in rows.size():                             # where he is on the whole line
		var n: int = (rows[i][1] as Array).size()
		for k in n:
			s.draw_rect(Rect2(x + k * step + 1, 19, step - 2, 3), Pix.FIRE if rows[i][1][k] == s.sel else (Color(0.75, 0.80, 0.88, 0.65) if i == q.y else Color(0.75, 0.80, 0.88, 0.25)))
		var there := clampf(x + n * step * 0.5, Pix.wide(rows[i][0]) * 0.5 + 4.0, w - Pix.wide(rows[i][0]) * 0.5 - 4.0)
		if i == q.y or n * step > Pix.wide(rows[i][0]) - 14.0 and not title.intersects(Rect2(there - Pix.wide(rows[i][0]) * 0.5, 24, Pix.wide(rows[i][0]), 7)):
			Pix.text(s, Vector2(there, 24), rows[i][0], Pix.FIRE if i == q.y else Pix.DIM, 1, 1)
		x += n * step
	s.draw_rect(Rect2(0, h - 118, w, 104), DARK)
	s.draw_rect(Rect2(0, h - 118, w, 1), Color(Pix.FIRE, 0.9))
	_info(s.fleet[s.sel], maxf(mid - 205.0, 8.0), h - 115, minf(w - 16.0, 410.0))
	_head(w)
	_foot(w, h, "< >: PLANE   UP DOWN: KIND")


# ---------------------------------------------------------------- 4: the list. Names to read, and a comparison with the plane he flies now

func _list(w: float, h: float) -> void:
	s.draw_rect(Rect2(0, 17, 214, h - 31), DARK)
	var x := 6.0
	var y := 21.0
	var order := range(rows.size())                   # (the helicopters stand under the fighters: so all of them fit)
	if rows.size() == 5:
		order = [0, 3, 1, 2, 4]
	for i: int in order:
		var here: Array = rows[i][1]
		if i == 1 and x < 100.0:                      # on in the second column
			x = 112.0
			y = 21.0
		Pix.text(s, Vector2(x, y), rows[i][0], Pix.FIRE)
		y += 11.0
		for n: int in here:
			var p: Dictionary = s.fleet[n]
			var st := _state(p)
			var on := n == s.sel
			if on:
				s.draw_rect(Rect2(x - 3, y - 2, 101, 11), Pix.FIRE)
			var c := Pix.PAPER if on else Color(0.80, 0.84, 0.92)
			if not on and not st.is_empty():
				c = Pix.GREEN if st[0] == "BEST" else Color(0.45, 0.48, 0.56)
			Pix.text(s, Vector2(x + 2, y), p.name, c)
			if p.id == s.m.save.plane:
				s.draw_rect(Rect2(x + 90, y + 1, 5, 5), Pix.BLUE)
			y += 11.0
		y += 3.0
	var px := 222.0
	s.draw_rect(Rect2(214, h - 142, w - 214, 128), DARK)
	var mine := Planes.find(s.m.save.plane)
	var p: Dictionary = s.fleet[s.sel]
	_info(p, px, h - 139, w - px - 4.0, mine if mine.id != p.id else {})
	if mine.id != p.id:
		Pix.text(s, Vector2(w - 8, 22), "BLUE: %s, YOUR LAST PLANE" % mine.name, Pix.BLUE, 1, 2)
	_head(w)
	_foot(w, h, "UP DOWN: PLANE   < >: KIND")
