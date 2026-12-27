class_name Rehearsal
extends RefCounted
## Their landing, played through on the commander's table: ships come in from one side after the other, and our coast guns and tanks shoot at them as their crews
## would (foe.gd: _ours; post.gd: _lands), with the same loading, the same scatter and the same shells. So whoever placed the guns sees what they are worth
## before anybody comes. No planes, no flak, and nobody who sits down at a gun himself. The ships come as they do when the player is in the air (beach.gd:
## _send_theirs). `look_table.tscn -- --try` and `play.sh --isle ...,beach --watch` say whether the two still agree.

const SHIP_HP := 270.0            # Foe.TYPES.lander_x
const SHIP := Vector2(41.5, 14.5) # half its length, half its width, and the 4 m more a shell may miss it by (`grow` in Foe.TYPES)
const APART := 130.0              # metres between two of them
const ASHORE := 38.0              # so near the beach nobody stops it any more
const LATE := 0.62                # the fourth and those after it are a second wave, so much slower
const RUN_S := 7.0                # so long one landing takes to watch
const TRIES := 60                 # and so often it is played in secret, to know how it mostly ends

var f: FortMap
var guns: Array = []              # [place, seconds to load, scatter, what a shell does, reach, its number among the coast guns (-1: a tank)]
var many := 3
var way := 0
var t := 0.0
var run := {}                     # the one that is shown: {"sunk": [when], "shots": [[when, from, to, 0 water 1 close 2 hit, crossfire, seconds in the air]], "long": seconds, "from": metres}
var ends: Array = []              # for each way: [how many get ashore on average, the best and the worst of nine in ten]
var tried: Array = []             # ... and what they came to one by one
var over := 0.0


func _init(map: FortMap) -> void:
	f = map
	many = int(f.w.d.force) if int(f.w.d.force) > 0 else 3
	var n := 0
	var on := Supply.lit(f.w, f.isle)
	for p: Array in f.posts:
		var level := int(p[2])
		if p[0] == "coast":
			if on:
				guns.append([p[1], Post.CREW_S / Supply.RATE[level], Supply.AIM[level], Post.THEIRS, float(Supply.KINDS.coast.reach), n])
			n += 1
		elif p[0] == "tanks":
			guns.append([p[1], 6.0, 1.0, 30.0, 950.0, -1])
	for i in f.ways.size():
		tried.append([])
		ends.append([0.0, 0, 0])
	for k in f.ways.size() * 3:
		_try_one()
	way = f.taken_way if f.taken_way >= 0 else _worst()
	run = _play(way)


## One more landing in secret, on each side in turn: a few in every picture, so that nothing stands still meanwhile.
func _try_one() -> void:
	var i := 0
	for k in tried.size():
		if tried[k].size() < tried[i].size():
			i = k
	var got: Array = tried[i]
	if got.size() >= TRIES:
		return
	got.append((_play(i).sunk as Array).filter(func(s: float) -> bool: return s < 0.0).size())
	got.sort()
	var sum := 0.0
	for g: int in got:
		sum += g
	ends[i] = [sum / got.size(), got[int(got.size() * 0.05)], got[int(got.size() * 0.95)]]


func _worst() -> int:
	var out := 0
	for i in ends.size():
		if ends[i][0] > ends[out][0]:
			out = i
	return out


## One landing on this side, from the first shot to the beach.
func _play(i: int) -> Dictionary:
	var pieces: Array = f.known.lanes[i]
	var from: float = Cover.pace(f.ways[i])[0]
	var long := 0.0
	for s in many:
		long = maxf(long, _out(from, s) / _fast(i, s))
	var hp := []
	var sunk := []
	var struck := []                                  # each ship: from where it was hit, and when
	for s in many:
		hp.append(SHIP_HP)
		sunk.append(-1.0)
		struck.append([])
	var shots := []
	var next := []
	for g: Array in guns:
		next.append(randf() * float(g[1]))
	var now := 0.0
	while now < long:
		now += 0.5
		for k in guns.size():
			if now < next[k]:
				continue
			var g: Array = guns[k]
			var best := -1
			var near: float = g[4]
			for s in many:
				var off := _out(from, s) - _fast(i, s) * now
				if sunk[s] >= 0.0 or off <= ASHORE:
					continue
				var far := place(i, s, off).distance_to(g[0])
				if far < near and (g[5] < 0 or g[5] in pieces[clampi(int(off / Cover.PIECE), 0, pieces.size() - 1)][2]):
					near = far
					best = s
			if best < 0:
				continue
			next[k] = now + float(g[1]) * randf_range(0.85, 1.2)
			var fly := near / Post.FAST
			var at := place(i, best, _out(from, best) - _fast(i, best) * (now + fly))
			var miss := (9.0 + near * 0.013) * float(g[2]) if g[5] >= 0 else 12.0
			var by := Vector2(randfn(0.0, miss), randfn(0.0, miss))
			var along: Vector2 = f.ways[i][0]
			var beside := (at - (g[0] as Vector2)).normalized().orthogonal()      # (a shell comes in flat: what is aimed too far still hits the side, only beside it is a miss)
			var gap := maxf(absf(by.dot(beside)) - absf(along.dot(beside)) * SHIP.x - absf(along.orthogonal().dot(beside)) * SHIP.y, 0.0)
			var how := 2 if gap <= 0.0 else (1 if gap < Post.NEAR_MISS and randf() < 0.2 else 0)
			var cross := false
			if how > 0:
				var side: Vector2 = (g[0] - at).normalized()
				for o: Array in struck[best]:
					cross = cross or now - float(o[1]) < Post.CROSS_S and absf((o[0] as Vector2).angle_to(side)) >= Cover.CROSS
				struck[best].append([side, now])
				hp[best] -= float(g[3]) * (1.0 if how == 2 else 0.35) * (Post.CROSS_MORE if cross else 1.0)
				if hp[best] <= 0.0:
					sunk[best] = now + fly
			shots.append([now, g[0], at + by, how, cross, fly])
	return {"sunk": sunk, "shots": shots, "long": long, "from": from}


## Ship s of this landing, so far off the beach.
func place(i: int, s: int, off: float) -> Vector2:
	return Cover.on_way(f.ways[i], maxf(off, 0.0), Beach.LANES[s % Beach.LANES.size()])


## How far out ship s begins, and how fast it comes (beach.gd: _send_theirs).
func _out(from: float, s: int) -> float:
	return from + APART * (s % 3 - 1)


func _fast(i: int, s: int) -> float:
	return float(Cover.pace(f.ways[i])[1]) * (LATE if s >= 3 else 1.0)


## on: he wants to see the next side. (It goes on to it by itself, too.)
func tick(dt: float, on: bool) -> void:
	_try_one()
	t += dt * float(run.long) / RUN_S
	if t > float(run.long):
		over += dt
	if on or over > 1.6:
		over = 0.0
		t = 0.0
		way = (way + 1) % ends.size()
		run = _play(way)
		Snd.play("move", -12.0)


## How far ship s is off the beach now.
func _off(s: int) -> float:
	return _out(float(run.from), s) - _fast(way, s) * t


func draw() -> void:
	for s: Array in run.shots:
		var age: float = t - s[0]
		if age < 0.0 or age > s[5] + 9.0:
			continue
		var a := f.dot(s[1], 14.0)
		var b := f.dot(s[2])
		if not f._inside(b, 4.0):
			continue
		if age < s[5] + 2.0:                          # the shell, with the arc it flies
			var k := clampf(age / maxf(s[5], 0.1), 0.0, 1.0)
			var p := f.dot((s[1] as Vector2).lerp(s[2], k), 14.0 + 1040.0 * k * (1.0 - k))
			Pix.line(f, a, p, Color(1.0, 0.86, 0.5, 0.30), 1.0)
			f.draw_rect(Rect2(p - Vector2.ONE, Vector2(2, 2)), Color(1.0, 0.95, 0.75))
			continue
		var fade := clampf(1.0 - (age - s[5] - 2.0) / 7.0, 0.0, 1.0)
		var col: Color = Pix.GOLD if s[4] else [Color(0.86, 0.94, 1.0), Color(1.0, 0.86, 0.4), Pix.FIRE][s[3]]
		var big: float = [2.0, 3.0, 5.0][s[3]] + float(s[4]) * 2.0
		f.draw_rect(Rect2(b - Vector2.ONE * floorf(big * 0.5), Vector2.ONE * big), Color(col, fade))
	for s in many:
		_ship(s)


func _ship(s: int) -> void:
	var off := _off(s)
	var gone: float = run.sunk[s]
	var dead := gone >= 0.0 and t >= gone
	if off > float(run.from) + APART or dead and t > gone + 40.0:
		return
	if dead:
		off = _out(float(run.from), s) - _fast(way, s) * gone
	var p := f.dot(place(way, s, off))
	if not f._inside(p, 7.0):
		return
	var ahead := (f.dot(place(way, s, maxf(off, 90.0) - 90.0)) - f.dot(place(way, s, maxf(off, 90.0) + 90.0))).normalized()
	var col := Color(0.62, 0.20, 0.16) if dead else (Color.WHITE if off <= 0.0 and fmod(f.t, 0.4) < 0.2 else Color(1.0, 0.42, 0.34))
	Pix.line(f, p - ahead * 4.0 + Vector2.ONE, p + ahead * 4.0 + Vector2.ONE, Color(0.03, 0.04, 0.07, 0.85), 3.0)
	Pix.line(f, p - ahead * 4.0, p + ahead * 4.0, col, 3.0)
	for k in 3 if dead else 0:
		f.draw_rect(Rect2(p + Vector2(-2 + k, -5 - k * 3 - fmod(f.t * 9.0, 3.0)), Vector2(3, 3)), Color(0.16, 0.15, 0.17, 0.75 - k * 0.2))


func panel(p: Vector2, wide: float) -> void:
	var y := p.y
	var names := f.ways.map(func(q: Array) -> String: return FortCard.LONG[AirMap.compass(q[0])])
	Pix.text(f, Vector2(p.x, y), "IF THEY COME FROM THE", Pix.DIM)
	Pix.text(f, Vector2(p.x, y + 10.0), names[way], Pix.GOLD)
	y += 25.0
	var ashore := 0
	var down := 0
	for s in many:
		var gone: float = run.sunk[s]
		down += int(gone >= 0.0 and t >= gone)
		ashore += int(gone < 0.0 and _off(s) <= 0.0)
	var hits := 0
	var crossed := 0
	for s: Array in run.shots:
		if t > s[0] + s[5]:
			hits += int(s[3] == 2)
			crossed += int(s[4])
	for q: Array in [["SHIPS", str(many), Pix.PAPER], ["SUNK", str(down), Pix.GREEN if down > 0 else Pix.DIM], ["ASHORE", str(ashore), Pix.RED if ashore > 0 else Pix.DIM],
			["HITS", "%d, %d IN CROSSFIRE" % [hits, crossed] if crossed > 0 else str(hits), Pix.GOLD if crossed > 0 else Pix.PAPER]]:
		Pix.text(f, Vector2(p.x, y), q[0], Pix.DIM)
		Pix.text(f, Vector2(p.x + wide, y), q[1], q[2], 1, 2)
		y += 10.0
	y += 5.0
	f.draw_rect(Rect2(p.x, y, wide, 1), Color(Pix.FIRE, 0.8))
	Pix.text(f, Vector2(p.x, y + 6.0), "OF %d SHIPS GET ASHORE" % many, Pix.DIM)
	y += 18.0
	for i in ends.size():
		var e: Array = ends[i]
		if i == way:
			f.draw_rect(Rect2(p.x - 3, y - 2, wide + 6, 11), Color(Pix.FIRE, 0.30))
		Pix.text(f, Vector2(p.x, y), names[i], Pix.PAPER)
		Pix.text(f, Vector2(p.x + wide, y), str(e[1]) if e[1] == e[2] else "%d TO %d" % [e[1], e[2]], Pix.GREEN if e[0] < 0.7 else (Pix.GOLD if e[0] < many * 0.6 else Pix.RED), 1, 2)
		y += 11.0
	y += 5.0
	var worst := _worst()
	var says := "Your guns hold every side by themselves." if ends[worst][0] < 0.7 else "The %s is where they get through. Another gun there, or take one yourself." % (names[worst] as String).to_lower()
	for l in Pix.wrap(says, 29):
		Pix.text(f, Vector2(p.x, y), l, Pix.PAPER)
		y += 10.0
