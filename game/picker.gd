class_name Picker
extends RefCounted
## THE BOARD: the page where a plane is picked for a mission (Screens "hangar"). Every plane as a small picture (album.gd), a shelf for each kind (Planes.KINDS), and the one he is looking at in the air
## beside them: right stick, mouse or I J K L turn the camera round it (turntable.gd). X turns its numbers over: how to use it (`how` in planes.gd), if there is something to know, its limits and seats.

const DARK := Color(0.03, 0.04, 0.09, 0.74)
const LEFT := 257.0               # so wide is the board
const SEVEN := 7                  # pictures side by side

var s: Screens
var rows := []                    # the shelves: [title, [numbers in the fleet]], a long one goes on below. Two short ones share a row: [..., the second one's title, where it begins]
var how := false                  # the other side: how to use it, and what it stands
var dry := false                  # only measuring
var low := 0.0                    # so far down its words went (a check asks: nothing may run into the last line)


func _init(screens: Screens) -> void:
	s = screens


## In the order of the shelves.
static func sorted(fleet: Array) -> Array:
	var out := []
	for k: Array in Planes.KINDS:
		for id: String in k[1]:
			out.append_array(fleet.filter(func(p: Dictionary) -> bool: return p.id == id))
	out.append_array(fleet.filter(func(p: Dictionary) -> bool: return not p in out))      # (a mission of its own: the shuttle, the big rocket)
	return out


func opens() -> void:
	how = false
	rows = []
	var here := range(s.fleet.size())
	for k: Array in Planes.KINDS + [["FOR THIS MISSION", []]]:
		var on := here.filter(func(i: int) -> bool: return s.fleet[i].id in k[1] or k[1].is_empty())
		here = here.filter(func(i: int) -> bool: return not i in on)
		if k.size() > 2 and not on.is_empty() and not rows.is_empty() and rows[-1].size() == 2 and rows[-1][1].size() + on.size() <= SEVEN:
			rows[-1] = [rows[-1][0], rows[-1][1] + on, k[0], rows[-1][1].size()]
			continue
		for i in range(0, on.size(), SEVEN):
			rows.append([k[0] if i == 0 else "", on.slice(i, i + SEVEN)])
	_stand()


## The next one: sideways all the way through, up and down from shelf to shelf.
func after(step: Vector2i) -> int:
	if step.x != 0:
		return posmod(s.sel + step.x, s.fleet.size())
	for r in rows.size():
		var c: int = (rows[r][1] as Array).find(s.sel)
		if c >= 0:
			var to: Array = rows[posmod(r + step.y, rows.size())]
			var best := 0
			for i in (to[1] as Array).size():         # whoever stands nearest above or below
				if absi(_column(to, i) - _column(rows[r], c)) < absi(_column(to, best) - _column(rows[r], c)):
					best = i
			return to[1][best]
	return s.sel


## Free fire: another town. (L1 and R1, or Q and E: the stick is for the planes.)
func town() -> int:
	if s.pick != Sorties.FREE:
		return 0
	return int(Press.hit("rocket") if Main.by_pad else Press.hit("rud_right")) - int(Press.hit("left_bumper") if Main.by_pad else Press.hit("rud_left"))


func tick(dt: float) -> void:
	var by := s.m._right()
	if by == Vector2.ZERO:
		by = Vector2(Press.axis("head_left", "head_right"), Press.axis("head_down", "head_up"))
	s.m.game.table_cam.turn(by, s.m.mouse_now, dt)
	s.m.mouse_now = Vector2.ZERO
	if Press.hit("next") and not s._sails():
		how = not how
		Snd.play("move", -8.0, 1.15)
	_stand()


## Where the plane stands in the picture, so that nothing is written over it.
func _stand() -> void:
	var c := s.m.game.table_cam
	var w := maxf(s.size.x, 1.0)
	if s._sails() or s.fleet.size() < 2:
		c.stands = Vector2(0.0, 0.41)
		c.apart = 1.0
	else:
		c.stands = Vector2((LEFT - 4.0 + w) / w - 1.0, 0.44)
		c.apart = 1.30


## What stands in the way, or for it: "" = nothing to say, else [one word, colour, the whole sentence]
func _state(p: Dictionary) -> Array:
	var about := s._about()
	if Ranks.locked(p, int(s.m.save.pilot)):
		return ["LOCKED", Pix.GOLD, "YOURS AS %s: %d POINTS TO GO" % [Ranks.LIST[int(p.earn)][0], int(Ranks.LIST[int(p.earn)][1]) - int(s.m.save.pilot)]]
	var no := Planes.why_not(p, about)
	if no != "":
		return ["NO", Pix.GOLD, no]
	var best: String = about.get("best", "")
	if best == p.id:
		return ["BEST", Pix.GREEN, "BEST FOR THIS MISSION" if s.pick != Sorties.ISLE else "COMMAND SUGGESTS THIS ONE"]
	if best != "" and Planes.bombs(p) < 6 and not (p.has("gunship") or p.has("rotors") or p.has("commands") or p.has("sea")) and s.pick != Sorties.FREE:
		return ["FEW", Pix.GOLD, "%d BOMBS. LAND AT %s FOR MORE" % [Planes.bombs(p), Sorties.home_name(about.get("home", "field"))] if Planes.bombs(p) > 0 else "NO BOMBS: OTHERS DO THIS BETTER"]
	if best == "" and s.pick >= 0 and s.pick != Sorties.FREE and p.gun.has("none") and not (p.has("crew") or p.has("commands") or p.has("rocket") or p.has("trident") or p.has("shuttle") or p.has("sea") or p.has("laser")):
		return ["FEW", Pix.GOLD, "NO GUN, AND THIS ONE IS A DOGFIGHT"]
	return []


func draw(w: float, h: float) -> void:
	var p: Dictionary = s.fleet[s.sel]
	var one := s.fleet.size() < 2
	var x0 := roundf(maxf(w * 0.5 - 205.0, 8.0)) if one else LEFT + 8.0
	var wide := minf(w - 16.0, 410.0) if one else w - LEFT - 12.0
	dry = true                                        # (first without drawing: the page is as tall as its words need it)
	_info(p, x0, 0.0, wide)
	dry = false
	var top := minf(h - 142.0, h - 14.0 - low - 5.0)
	if one:                                           # nothing to choose: the plane has the picture for itself
		s.draw_rect(Rect2(0, top, w, h - 14.0 - top), DARK)
		_info(p, x0, top + 3.0, wide)
	else:
		s.draw_rect(Rect2(0, 17, LEFT, h - 31), DARK)
		var y := 20.0
		for r: Array in rows:
			if r[0] != "":
				Pix.text(s, Vector2(5, y), r[0], Pix.FIRE if _kind(s.sel) == r[0] else Pix.DIM)
				if r.size() > 2:
					Pix.text(s, Vector2(5.0 + _column(r, int(r[3])) * (Album.W + 1.0), y), r[2], Pix.FIRE if _kind(s.sel) == r[2] else Pix.DIM)
				y += 10.0
			for i in (r[1] as Array).size():
				_card(r[1][i], 4.0 + _column(r, i) * (Album.W + 1.0), y)
			y += Album.H + 1.0
			if rows.find(r) + 1 < rows.size() and rows[rows.find(r) + 1][0] != "":
				y += 1.0
		s.draw_rect(Rect2(LEFT, top, w - LEFT, h - 14.0 - top), DARK)
		_info(p, x0, top + 3.0, wide)
	s.draw_rect(Rect2(0, 0, w, 17), DARK)
	Pix.text(s, Vector2(8, 5), "CHOOSE YOUR PLANE" if not one else "YOUR PLANE FOR THIS ONE", Pix.PAPER)
	var what: String = s._about().get("name", "ENDLESS")
	if s.pick == Sorties.FREE:
		what = "FREE FIRE: < %s >" % Sorties.PLACES[Sorties.place].town_name
	elif s.pick == Sorties.ISLE:
		what += ": " + str(Isles.PLANS[Orders.order.plan].name)
	Pix.text(s, Vector2(w - 8, 5), what, Pix.FIRE, 1, 2)
	s.draw_rect(Rect2(0, h - 14, w, 14), DARK)
	var foot := "%s: TURN   %s: FLY   %s: BACK" % ["R STICK" if Main.by_pad else "MOUSE", Main.key("ok"), Main.key("no")]
	if s.pick == Sorties.FREE:
		foot = "%s: TOWN   " % ("L1 R1" if Main.by_pad else "Q E") + foot
	foot = "%s: %s   " % [Main.key("next"), ("HOW TO" if p.has("how") else "DETAILS") if not how else "NUMBERS"] + foot
	Pix.text(s, Vector2(roundf(w * 0.5), h - 10), foot, Pix.DIM, 1, 1)


## The second shelf on a row ends where the row ends.
static func _column(r: Array, i: int) -> int:
	return i if r.size() < 3 or i < int(r[3]) else SEVEN - (r[1] as Array).size() + i


func _kind(i: int) -> String:
	var title := ""
	for r: Array in rows:
		title = r[0] if r[0] != "" else title
		if i in r[1]:
			return title if r.size() < 3 or (r[1] as Array).find(i) < int(r[3]) else String(r[2])
	return ""


## One small picture. A green corner: best for this one. Dark: no use there, or not his yet.
func _card(i: int, x: float, y: float) -> void:
	var p: Dictionary = s.fleet[i]
	var on := i == s.sel
	var st := _state(p)
	var word: String = st[0] if not st.is_empty() else ""
	s.draw_rect(Rect2(x, y, Album.W, Album.H), Color(0.10, 0.12, 0.19, 0.85) if not on else Color(0.30, 0.20, 0.13, 0.95))
	if Album.sheet and Album.place.has(p.id):
		s.draw_texture_rect_region(Album.sheet, Rect2(x, y, Album.W, Album.H), Album.place[p.id], Color.WHITE if not word in ["LOCKED", "NO"] else Color(0.34, 0.36, 0.46))
	if word == "BEST":
		for k in 7:
			s.draw_rect(Rect2(x, y + k, 7 - k, 1), Pix.GREEN)
	elif word == "LOCKED":                            # a small lock
		s.draw_rect(Rect2(x + Album.W - 9, y + Album.H - 7, 6, 5), Pix.GOLD)
		s.draw_rect(Rect2(x + Album.W - 8, y + Album.H - 10, 4, 1), Pix.GOLD)
		s.draw_rect(Rect2(x + Album.W - 8, y + Album.H - 9, 1, 2), Pix.GOLD)
		s.draw_rect(Rect2(x + Album.W - 5, y + Album.H - 9, 1, 2), Pix.GOLD)
	if on:
		s.draw_rect(Rect2(x - 1, y - 1, Album.W + 2, Album.H + 2), Pix.FIRE if fmod(s.t, 0.7) < 0.5 else Pix.GOLD, false)


func _text(at: Vector2, words: String, col: Color, big := 1) -> void:
	if not dry:
		Pix.text(s, at, words, col, big)


## Everything there is to know about it, in a column.
func _info(p: Dictionary, x: float, y: float, wide: float) -> void:
	_text(Vector2(x, y), p.name, Pix.PAPER, 2)
	if Pix.wide(p.name, 2) + 8 + Pix.wide(p.role) <= wide:
		_text(Vector2(x + Pix.wide(p.name, 2) + 8, y + 8), p.role, Pix.FIRE)
		y += 20.0
	else:
		_text(Vector2(x, y + 18), p.role, Pix.FIRE)
		y += 30.0
	var chars := int(wide / 6.0)
	if how:
		_how(p, x, y, wide)
		return
	var st := _state(p)
	var lines := Pix.wrap(p.text, chars)
	if not st.is_empty():
		for l in Pix.wrap(st[2], chars):
			_text(Vector2(x, y), l, st[1])
			y += 10.0
	for i in lines.size():
		_text(Vector2(x, y), lines[i], Color(0.82, 0.85, 0.92))
		y += 10.0
	y += 2.0
	if p.has("trident") or p.has("shuttle"):
		var steps := ["1. LAUNCH, KEEP THE NOSE STEADY", "2. DROP THE SIDE BOOSTERS", "3. LAND THE RIGHT ONE"] if p.has("trident") else ["1. UP ON TOP OF TRIDENT", "2. LEAVE A SATELLITE UP THERE", "3. BRAKE AT THE RIGHT MOMENT", "4. LAND WITHOUT AN ENGINE"]
		for i in steps.size():
			_text(Vector2(x, y + i * 11.0), steps[i], Pix.GOLD)
		low = y + steps.size() * 11.0
		return
	var bars := Planes.bars(p)
	var half := floorf(wide * 0.5)
	var cells := mini(int((half - 56.0) / 5.0), 20)
	for i in bars.size():
		var at := Vector2(x + (i % 2) * half, y + (i / 2) * 9.0)
		var full := clampf(bars[i][1], 0.03, 1.0) if bars[i][0] != "GUN" or not p.gun.has("none") or p.has("crew") or p.has("laser") or p.has("gunship") else 0.0
		_text(at, bars[i][0], Pix.DIM)
		if not dry:
			Pix.bar(s, at + Vector2(51, 1), cells, full * clampf(s.t * 3.0, 0.0, 1.0), Pix.GOLD)
	y += ceilf(bars.size() / 2.0) * 9.0 + 2.0
	var under := []                                   # what hangs under it
	for k: String in p.load:
		under.append(["%d %s" % [int(p.load[k]), Bomb.KINDS[k].one], Bomb.KINDS[k].col])
	if p.has("gunship"):
		under = [["25 MM   40 MM   105 MM", Pix.GOLD]]
	elif p.has("rocket"):
		under = [["4 CHAMBERS, %d S OF FUEL" % int(p.burn_s), Pix.GOLD]]
	var lx := x
	for u: Array in under:
		if lx > x and lx + Pix.wide(u[0]) > x + wide:
			lx = x
			y += 9.0
		_text(Vector2(lx, y), u[0], u[1])
		lx += Pix.wide(u[0]) + 12.0
	y += 10.0 if not under.is_empty() else 0.0
	low = y + 8.0
	if p.has("card"):                                 # (what only this one can do, in one line: planes.gd)
		_text(Vector2(x, y), p.card, Pix.GREEN)
	elif p.has("stealth"):
		_text(Vector2(x, y), "THEY SEE %d%% OF IT" % int(roundf(float(p.stealth) * 100.0)), Pix.GREEN)
	elif p.has("rotors"):
		_text(Vector2(x, y), "HOVERS UP TO %d M" % (int(Screens._ceiling(p) / 100.0) * 100), Pix.DIM)
	else:
		_text(Vector2(x, y), "MAX %d MPH   %.0f G" % [Pix.limit(p.vne), p.gmax], Pix.DIM)


## What it stands: how fast is too fast for what, who sits in it.
func _limits(p: Dictionary) -> Array:
	var out := []
	var steps := (p.flaps as Array).filter(func(v: int) -> bool: return v > 0).map(func(v: int) -> String: return str(Pix.limit(v)))
	if p.has("trident"):
		return [["", "76 M TALL, 27 ENGINES"]]
	if p.has("shuttle"):
		out.append(["", "WHEELS UNDER %d MPH" % Pix.limit(p.wheels)])
	elif p.has("sea"):
		out.append(["", "IT LIVES ON THE WATER"])
	elif p.has("pods"):
		out.append(["ROTORS:", "0, 30, 60 or 90 degrees"])
		out.append(["WHEELS:", "not over %d mph" % Pix.limit(p.wheels)])
	elif p.has("rotors"):
		out.append(["", "HOVERS UP TO %d M" % (int(Screens._ceiling(p) / 100.0) * 100)])
	else:
		var flaps := "/".join(steps) if not p.get("jump", false) else "HOVER"
		var wheels := str(Pix.limit(p.wheels)) if not p.has("fixed") else "OUT"
		if p.has("how"):                              # (little room left)
			return [["", "FLAPS %s, %.0fG" % [flaps, p.gmax]], ["", "WHEELS %s, MAX %d MPH" % [wheels, Pix.limit(p.vne)]]]
		var words := ["combat", "take-off", "landing"].slice(3 - steps.size())
		if flaps == "HOVER":
			out.append(["HOVER:", "%s. %s: off again" % [Main.key("flap_down"), Main.key("flap_up")]])
		elif not steps.is_empty():
			out.append(["FLAPS:", "not over %s mph (%s)" % [", ".join(steps), ", ".join(words)]])
		out.append(["WHEELS:", "not over %s mph" % wheels if wheels != "OUT" else "they stay out"])
	out.append(["SPEED:", "not over %d mph, and %.0fG at most" % [Pix.limit(p.vne), p.gmax]])
	if p.has("crew") and not p.has("sea") and {"cobra": 1, "heron": 1, "hornbill": 1, "osprey": 1}.has(p.id):
		out.append(["SEATS:", {"cobra": "pilot, gunner", "heron": "pilot, both doors", "hornbill": "pilot, load master", "osprey": "pilot, belly, tail"}[p.id]])
	elif p.has("seats"):
		out.append(["SEATS:", ", ".join(["pilot"] + (p.seats as Array).map(func(q: String) -> String: return {"rear": "gunner behind you", "guns": "the big guns"}.get(q, q)))])
	return out


## {seat}, {fire} ... = what that button is called on what he has in his hands.
func _with_keys(s: String, p := {}) -> String:
	if "{" in s:
		if p.has("rotors") and Main.by_pad and int(Snd.opt.heli) < 2:      # (with both sticks the left one is never let go of: main.gd, _buttons)
			s = s.replace("{seat}", "DPAD UP")
		for a: String in Main.KEYS:
			s = s.replace("{%s}" % a, Main.key(a))
		s = s.replace("{tail}", Main.key("tail"))
	return s


## How to use it, line by line: [the button or "", the words]. The button is written as {seat} or {next} (Main.KEYS), the words go on right behind it.
func _how(p: Dictionary, x: float, y: float, wide: float) -> void:
	for l: Array in p.get("how", []) + _limits(p):
		var b := _with_keys(str(l[0]), p)
		_text(Vector2(x, y), b, Pix.GOLD)
		var tx := x + (Pix.wide(b) + 6.0 if b != "" else 0.0)
		for q in _with_keys(str(l[1]), p).split(" "):
			if tx > x and tx + Pix.wide(q) > x + wide:
				tx = x
				y += 9.0
			_text(Vector2(tx, y), q, Color(0.82, 0.85, 0.92))
			tx += Pix.wide(q) + 6.0
		y += 11.0 if b != "" or l[1].length() > 40 else 10.0
	low = y - 2.0
