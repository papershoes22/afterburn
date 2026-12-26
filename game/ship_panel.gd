class_name ShipPanel
## What the captain of the battleship reads: the ship from above with everything that turns, burns and leaks, the telegraph, the convoy, the sights of her
## two directors, torpedoes that are coming, and a choice that is open. Drawn by hud.gd. The ship: flagship.gd.

const INK := Color(0.03, 0.04, 0.07, 0.80)
const BACK := Color(0.04, 0.05, 0.10, 0.62)
const EDGE := Color(0.3, 0.33, 0.42, 0.7)


static func draw(h: Hud, c: Control, w: float, tall: float) -> void:
	var s := h.g.ship
	if s.foe == null or s.sinking >= 0.0:
		return
	var o := (Vector2(w, tall) * 0.5).round()
	h._marks(c)
	match s.seat:
		"guns": _battery(h, c, o)
		"flak": _director(h, c, o)
		"bridge":
			if is_instance_valid(s.mark) and s.mark.alive():
				var q := h._see(s.mark.position + Vector3.UP * 14.0)
				if q.z > 0.0:
					h._bracket(c, Vector2(q.x, q.y).round(), 9.0, Pix.GOLD, 3.0)
					Pix.text(c, Vector2(q.x, q.y - 20), "%.1f KM" % (s.mark.position.distance_to(s.foe.position) / 1000.0), Pix.GOLD, 1, 1)
	_hull(h, c, tall)
	_convoy(h, c, w, tall)
	_fish(h, c, w, tall)
	_card(h, c, w, tall)
	var next: String = Flagship.TITLES[Flagship.SEATS[(s.seat_i + 1) % 3]]
	Pix.text(c, Vector2(w * 0.5, tall - 13), "%s   %s: %s" % [Flagship.TITLES[s.seat], Main.key("seat"), next], Color(Pix.DIM, 0.9), 1, 1)


## The director of the big guns: a line with marks for how far to aim ahead, the ring to aim at, the range and how well it is known, and three turrets.
static func _battery(h: Hud, c: Control, o: Vector2) -> void:
	var s := h.g.ship
	var any := [0, 1, 2].any(func(i: int) -> bool: return s.set_up[i] and s.loads[i].any(func(t: float) -> bool: return t <= 0.0))
	var tint := Color(1.0, 0.78, 0.38) if any else Color(1.0, 0.50, 0.34, 0.85)
	for q: Vector2 in [o + Vector2.ONE, o]:
		var col := tint if q == o else INK
		for e: float in [-1.0, 1.0]:
			Pix.line(c, q + Vector2(e * 7, 0), q + Vector2(e * 92, 0), col)
			for i in 6:
				Pix.line(c, q + Vector2(e * (15 + i * 15), -3 if i % 2 else -2), q + Vector2(e * (15 + i * 15), 3 if i % 2 else 2), col)
		Pix.line(c, q + Vector2(0, 7), q + Vector2(0, 30), col)
		c.draw_rect(Rect2(q, Vector2.ONE), col)
	if is_instance_valid(s.mark) and s.mark.alive():
		var f := s.mark
		var q := h._see(s.lead_to(f))
		if q.z > 0.0:
			var r := roundf(lerpf(13.0, 5.0, s.fix))      # it closes as the range gets better
			h._ring(c, Vector2(q.x + 1, q.y + 1).round(), r, INK)
			h._ring(c, Vector2(q.x, q.y).round(), r, Pix.GOLD)
		var dist := f.position.distance_to(s.foe.position)
		var at := o + Vector2(38, 9)
		c.draw_rect(Rect2(at - Vector2(3, 3), Vector2(92, 33)), Color(BACK, 0.5))
		Pix.text(c, at, f.t.title, Pix.PAPER)
		Pix.text(c, at + Vector2(0, 10), "%d M  %.1f S" % [roundi(dist / 10.0) * 10, dist / SeaFight.BIG_FAST], Pix.GOLD)
		Pix.text(c, at + Vector2(0, 20), "RANGE", Pix.DIM)
		Pix.bar(c, at + Vector2(33, 21), 10, s.fix, Pix.GREEN if s.fix > 0.7 else Pix.GOLD)
	for i in 3:                                       # the turrets: who points there, who is loaded
		var x := o.x - 128.0
		var y := o.y + 9.0 + i * 10.0
		c.draw_rect(Rect2(x - 3, y - 2, 92, 11), Color(BACK, 0.5))
		var dead: bool = float(s.out[i]) > 0.0
		Pix.text(c, Vector2(x, y), ["ANTON", "BRUNO", "CAESAR"][i], Pix.RED if dead else (Pix.PAPER if s.set_up[i] else Pix.DIM))
		if dead:
			Pix.text(c, Vector2(x + 86, y), "OUT %d" % int(ceilf(s.out[i])), Pix.RED, 1, 2)
			continue
		for k in 3:
			var full := clampf(1.0 - float(s.loads[i][k]) / Flagship.LOAD_S, 0.0, 1.0)
			var col := (Pix.GREEN if s.set_up[i] else Pix.GOLD) if full >= 1.0 else Color(0.62, 0.36, 0.20)
			c.draw_rect(Rect2(x + 44 + k * 14, y + 1, 12, 5), Color(0.2, 0.22, 0.28, 0.8))
			c.draw_rect(Rect2(x + 44 + k * 14, y + 1, roundf(12.0 * full), 5), col)
	h._spotted(c, s.eye, o, true)
	if h.g.aim.zoom > 0.5:                            # how near, and how much nearer it can go
		var all: Array = Flagship.POWER.guns
		Pix.text(c, o + Vector2(-8, 34), "%dX" % roundi(s.power), tint, 1, 2)
		for i in all.size():
			c.draw_rect(Rect2(o.x - 13 - i * 5, o.y + 45, 3, 3), tint if all.size() - 1 - i <= int(Flagship.steps.guns) else Color(tint, 0.28))


static func _director(h: Hud, c: Control, o: Vector2) -> void:
	var g := h.g
	var s := g.ship
	var col := Color(1.0, 0.78, 0.38) if not s.jammed else Color(1.0, 0.4, 0.3)
	for q: Vector2 in [o + Vector2.ONE, o]:
		var k := col if q == o else INK
		for r: float in [14.0, 38.0]:
			var n := int(r * 2.6)
			for i in n:
				c.draw_rect(Rect2((q + Vector2.from_angle(i * TAU / n) * r).round(), Vector2.ONE), Color(k, k.a * (0.6 if r > 20.0 else 1.0)))
		h._cross(c, q, k)
	for f in g.foes:
		if f.side == 1 and f.alive() and f.kind in ["air", "path", "drone"] and f.position.distance_to(s.foe.position) < 2600.0:
			var q := h._see(g.player.position + g.lead_to(f))
			if q.z > 0.0:
				h._ring(c, Vector2(q.x, q.y).round(), 5.0, Pix.GOLD)
	Pix.text(c, o + Vector2(-60, 46), "HEAT", Pix.DIM)
	Pix.bar(c, o + Vector2(-32, 47), 15, s.heat, Pix.RED if s.jammed else Pix.GOLD)


## The ship from above, bow up: hull, turrets, fires, water, and the wheel under it.
static func _hull(h: Hud, c: Control, tall: float) -> void:
	var s := h.g.ship
	var r := Rect2(4, tall - 116, 70, 62)
	Pix.panel(c, r, BACK, EDGE)
	var m := r.position + Vector2(16, 31)
	var worst := s.hull < 35.0
	for y in range(-25, 26):                          # her outline, a line for each 5.5 m
		var z := y / 25.0
		var half := 6.0 * (1.0 - pow(maxf(-z - 0.1, 0.0) / 0.9, 2.2)) if z < 0.0 else 6.0 - 2.2 * pow(z, 3.0)
		var i := 0 if z < -0.33 else (1 if z < 0.33 else 2)
		var col := Color(0.50, 0.56, 0.64).lerp(Color(0.98, 0.42, 0.12), clampf(float(s.fire[i]), 0.0, 1.0) * (0.75 + 0.25 * sin(h.seen * 9.0 + y)))
		col = col.lerp(Color(0.20, 0.45, 0.95), clampf(float(s.water[i]), 0.0, 1.0) * 0.7)
		if worst and fmod(h.seen, 0.5) < 0.2:
			col = col.lerp(Pix.RED, 0.5)
		c.draw_rect(Rect2(m.x - roundf(half), m.y + y, roundf(half) * 2 + 1, 1), col)
	for i in 3:
		var p := m + Vector2(0, [-14, -10, 14][i])
		var a: float = s.hulk.faces[i]
		var col := Pix.RED if float(s.out[i]) > 0.0 else (Pix.GREEN if s.set_up[i] else Pix.PAPER)
		Pix.line(c, p, p + Vector2(sin(a), -cos(a)) * 6.0, col)
		c.draw_rect(Rect2(p - Vector2(2, 2), Vector2(5, 5)), Color(0.12, 0.14, 0.20))
		c.draw_rect(Rect2(p - Vector2(1, 1), Vector2(3, 3)), col)
	c.draw_rect(Rect2(m - Vector2(1, 4), Vector2(3, 3)), Pix.RED if s.out_radar > 0.0 else Pix.BLUE)
	var x := r.position.x + 30.0
	var y := r.position.y + 5.0
	Pix.text(c, Vector2(x - 1, y), "HP", Pix.DIM)
	Pix.text(c, Vector2(r.end.x - 3, y), "%d" % ceili(s.hull), Pix.RED if worst else Pix.PAPER, 1, 2)
	y += 11.0
	for i in 4:                                       # the telegraph
		var on := i == s.lever and not s.keeps
		var words: String = ["BACK", "STOP", "HALF", "FULL"][3 - i]
		var is_on := (3 - i) == s.lever and not s.keeps
		c.draw_rect(Rect2(x - 1, y + i * 8.0 - 1, 25, 8), Color(Pix.FIRE, 0.9) if is_on else Color(1, 1, 1, 0.05))
		Pix.text(c, Vector2(x, y + i * 8.0 - 1), words, Color.WHITE if is_on else Color(Pix.DIM, 0.7), 1, 0, false)
	Pix.text(c, Vector2(r.end.x - 2, y + 26), "%d" % roundi(s.fast * 1.94), Pix.GOLD, 1, 2)
	y = r.end.y - 5.0
	c.draw_rect(Rect2(x, y, 34, 1), Color(Pix.DIM, 0.6))      # the rudder
	c.draw_rect(Rect2(x + 16 - roundf(s.rudder * 15.0), y - 2, 3, 4), Pix.RED if s.rudder_out > 0.0 else Pix.PAPER)
	var lines := []
	if s.keeps:
		lines.append(["ON STATION", Pix.DIM])
	var burns: float = s.fire[0] + s.fire[1] + s.fire[2]
	var wet: float = s.water[0] + s.water[1] + s.water[2]
	if burns > 0.05:
		lines.append(["FIRE %d%%" % int(burns * 60.0), Pix.FIRE])
	if wet > 0.05:
		lines.append(["WATER %d%%" % int(wet * 34.0), Pix.BLUE])
	if s.party > 0:
		lines.append(["%s FIRST" % Flagship.PARTY[s.party].to_upper(), Pix.GREEN])
	for q: Array in [[s.rudder_out, "RUDDER"], [s.engine_out, "ENGINE"], [s.out_radar, "RADAR"]]:
		if float(q[0]) > 0.0:
			lines.append(["%s OUT %d" % [q[1], int(ceilf(q[0]))], Pix.RED])
	for i in lines.size():
		Pix.text(c, Vector2(r.position.x + 3, r.position.y - 11.0 - i * 10.0), lines[i][0], lines[i][1])


## The transports, how far they are, and the smoke that is left.
static func _convoy(h: Hud, c: Control, w: float, tall: float) -> void:
	var s := h.g.ship
	var sea := s.sea
	var r := Rect2(w - 84, tall - 66, 80, 53)
	Pix.panel(c, r, BACK, EDGE)
	var p := r.position + Vector2(4, 4)
	Pix.text(c, p, "CONVOY", Pix.DIM)
	for i in sea.ships.size():
		var state: String = sea.fate[i]
		var col := Pix.GREEN if state == "through" else (Color(0.42, 0.20, 0.20) if state == "lost" else Pix.PAPER)
		if state == "" and is_instance_valid(sea.ships[i]):
			col = Pix.PAPER.lerp(Pix.RED, 1.0 - clampf(sea.ships[i].hp / sea.ships[i].full, 0.0, 1.0))
		var q := p + Vector2(i * 14.0, 12)
		c.draw_rect(Rect2(q + Vector2(1, 3), Vector2(10, 3)), col)
		c.draw_rect(Rect2(q + Vector2(2, 0), Vector2(3, 3)), col)
		c.draw_rect(Rect2(q + Vector2(6, 1), Vector2(4, 2)), col)
	var done := clampf((sea.heart - sea.from).dot(sea.way) / sea.long, 0.0, 1.0)
	c.draw_rect(Rect2(p + Vector2(0, 23), Vector2(72, 3)), Color(0.2, 0.22, 0.28, 0.8))
	c.draw_rect(Rect2(p + Vector2(0, 23), Vector2(roundf(72.0 * done), 3)), Pix.GOLD)
	var jet := s.jet
	Pix.text(c, p + Vector2(0, 38), "JET", Pix.DIM)
	Pix.text(c, p + Vector2(38, 38), "LOST" if not jet.there else ("READY" if jet.wait <= 0.0 else "%d S" % ceili(jet.wait)), Pix.RED if not jet.there else (Pix.GREEN if jet.wait <= 0.0 else Pix.DIM))
	Pix.text(c, p + Vector2(0, 29), "SMOKE", Pix.DIM)
	for i in Flagship.SMOKES:
		c.draw_rect(Rect2(p + Vector2(38 + i * 10, 30), Vector2(7, 5)), Pix.PAPER if i < s.smokes else Color(0.2, 0.22, 0.28, 0.8))


## The same in three lines, for the captain in his jump jet. Returns where the next line goes.
static func from_the_air(h: Hud, c: Control, y: float) -> float:
	var s := h.g.ship
	Pix.text(c, Vector2(8, y), "AUK", Pix.BLUE)
	Pix.bar(c, Vector2(48, y + 1), 10, clampf(s.hull / 100.0, 0.0, 1.0), Pix.BLUE if s.hull > 40.0 else Pix.RED)
	var off := s.foe.position.distance_to(h.g.player.position) if is_instance_valid(s.foe) else 0.0
	Pix.text(c, Vector2(104, y), "%.1f KM" % (off / 1000.0), Pix.GREEN if off < DeckJet.NEAR else Pix.DIM)
	Pix.text(c, Vector2(8, y + 10), "CONVOY", Pix.BLUE)
	for i in s.sea.ships.size():
		c.draw_rect(Rect2(48 + i * 9, y + 12, 7, 4), {"": Pix.PAPER, "through": Pix.GREEN, "lost": Color(0.45, 0.20, 0.20)}[s.sea.fate[i]])
	if s.jet.act == "out" and off < DeckJet.NEAR:
		Pix.text(c, Vector2(8, y + 20), "%s: LAND ON HER" % Main.key("seat"), Pix.GREEN)
		return y + 30.0
	return y + 20.0


## Which way a torpedo comes from, as an arrow round the middle, and how long there is to turn.
static func _fish(h: Hud, c: Control, w: float, tall: float) -> void:
	var s := h.g.ship
	var q := s.sea.danger()
	if q.is_empty():
		return
	var off: Vector3 = (q[0] as Vector3) - s.foe.position
	var look := -h.g.cam.global_basis.z
	var a := Vector2(look.x, look.z).angle_to(Vector2(off.x, off.z))
	var o := Vector2(w, tall) * 0.5
	var p := (o + Vector2(sin(a), -cos(a)) * 62.0).round()
	var hot := fmod(h.seen, 0.4) < 0.24
	var col := Pix.RED if hot else Color(1.0, 0.75, 0.6)
	var to := Vector2(sin(a), -cos(a))
	for i in 9:
		var half := (9 - i) * 0.6
		Pix.line(c, p + to * i - to.orthogonal() * half, p + to * i + to.orthogonal() * half, col)
	Pix.text(c, p - to * 12.0 + Vector2(0, -4), "%d" % ceili(q[1]), col, 1, 1)
	Pix.text(c, Vector2(o.x, 90), "TORPEDO. TURN INTO IT, OR AWAY", col, 1, 1)
	var world := h._see(q[0])
	if world.z > 0.0:
		h._bracket(c, Vector2(world.x, world.y).round(), 6.0, col, 2.0)


## Two answers, side by side.
static func _card(h: Hud, c: Control, w: float, tall: float) -> void:
	var q: Dictionary = h.g.ship.sea.card
	if q.is_empty():
		return
	var y := tall - 80.0
	var x := roundf(w * 0.5)
	var wide := 122.0
	Pix.panel(c, Rect2(x - wide - 4, y - 13, wide * 2 + 8, 13), Color(Pix.FIRE, 0.92), Color(0.55, 0.20, 0.05))
	Pix.text(c, Vector2(x, y - 10), q.title, Color.WHITE, 1, 1)
	for i in 2:
		var a: Array = q.a if i == 0 else q.b
		var r := Rect2(x - wide - 4 if i == 0 else x + 2, y, wide + 2, 44)
		Pix.panel(c, r, Color(0.04, 0.05, 0.10, 0.88), EDGE)
		Pix.text(c, r.position + Vector2(5, 5), a[0], Pix.GOLD)
		var l := Pix.wrap(a[1], 20)
		for k in mini(l.size(), 3):
			Pix.text(c, r.position + Vector2(5, 16 + k * 9), l[k], Pix.PAPER)
		Pix.text(c, Vector2(r.position.x + r.size.x * 0.5, y - 25), ("< %s" % Main.key("swap_back")) if i == 0 else ("%s >" % Main.key("swap")), Pix.PAPER, 1, 1)
	c.draw_rect(Rect2(x - wide - 4, y + 45, roundf((wide * 2 + 8) * clampf(float(q.left) / float(q.of), 0.0, 1.0)), 2), Pix.FIRE)
