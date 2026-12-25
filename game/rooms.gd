class_name Rooms
extends RefCounted
## Buildings that break where they are hit. Each is cut into rooms (tools/rooms.py -> data/rooms.json); a building that has been hit keeps
## two numbers for every room: what is left of it, and how black it is. The shader (toon.gdshader, OPEN) reads them from one stack of
## pictures and looks through the holes: floors, walls, the rooms behind.
##
## What is left: 255 whole ... FRONT its front has gone and one sees in ... 2 just holds; 1 never was a room; 0 gone.

const SIDE := 256
const PAGE := SIDE * SIDE
const FRONT := 118                # below this the front is off (the shader has the same number)
const LOOSE := 200
const NEED := 0.42                # a floor that has lost more than this much of its rooms carries nothing any more

static var plans := {}            # building -> Plan, or null: it stands or falls as a whole
static var pages: Array[PackedByteArray] = []
static var used: Array[int] = []  # how much of each page is taken
static var spare := {}            # how many rooms -> places of that size that are free again
static var stale := {}            # pages the graphics chip has not seen yet
static var tex: Texture2DArray


class Plan:
	extends RefCounted
	var lo: Vector3
	var cell: Vector3
	var n: Vector3i
	var count := 0
	var span := 2
	var hall := false
	var start: PackedByteArray    # two bytes a room, as it was built
	var floors: PackedInt32Array  # how many rooms each floor has
	var total := 0


## Once for all buildings.
static func plan(what: String) -> Plan:
	if plans.is_empty():
		var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rooms.json"))
		for k: String in all:
			var d: Dictionary = all[k]
			var p := Plan.new()
			p.lo = Vector3(d.lo[0], d.lo[1], d.lo[2])
			p.cell = Vector3(d.cell[0], d.cell[1], d.cell[2])
			p.n = Vector3i(d.n[0], d.n[1], d.n[2])
			p.count = p.n.x * p.n.y * p.n.z
			p.span = d.span
			p.hall = int(d.hall) == 1
			p.floors.resize(p.n.y)
			p.start.resize(p.count * 2)
			var bits := Marshalls.base64_to_raw(d.full)
			var a := p.n.x * p.n.z
			for i in p.count:
				if bits[i >> 3] >> (i & 7) & 1:
					p.start[i * 2] = 255
					p.floors[i / a] += 1
					p.total += 1
				else:
					p.start[i * 2] = 1
			plans[k] = p
	return plans.get(what)


## Everything as new: at the start of each sortie.
static func reset() -> void:
	pages.clear()
	used.clear()
	spare.clear()
	stale.clear()
	if tex == null:
		tex = Texture2DArray.new()
		var blank: Array[Image] = []
		for i in Havoc.PAGES:
			blank.append(Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RG8))
		tex.create_from_images(blank)
		RenderingServer.global_shader_parameter_set("rooms_map", tex)


## Room for a building that has been hit. Null = there is none left: it will stand or fall as a whole.
static func take(p: Plan) -> Rooms:
	var at := -1
	if spare.has(p.count) and not (spare[p.count] as Array).is_empty():
		at = (spare[p.count] as Array).pop_back()
	else:
		for i in pages.size():
			if used[i] + p.count <= PAGE:
				at = i * PAGE + used[i]
				used[i] += p.count
				break
		if at < 0:
			if pages.size() >= Havoc.PAGES or p.count > PAGE:
				return null
			var b := PackedByteArray()
			b.resize(PAGE * 2)
			at = pages.size() * PAGE
			pages.append(b)
			used.append(p.count)
	var r := Rooms.new()
	r.p = p
	r.at = at
	r.r = p.start.duplicate()
	r.left = p.floors.duplicate()
	r.stands = p.total
	r.fresh = true
	return r


## What has changed goes to the graphics chip.
static func show() -> void:
	for i: int in stale:
		tex.update_layer(Image.create_from_data(SIDE, SIDE, false, Image.FORMAT_RG8, pages[i]), i)
	stale.clear()


# ---------------------------------------------------------------- one building's

var p: Plan
var at := 0                       # where its rooms start in the stack
var r: PackedByteArray            # two bytes for each: what is left, how black
var left: PackedInt32Array        # rooms that stand on each floor
var stands := 0                   # and in all
var fresh := true                 # not written yet
var low := 0                      # the rooms the last hits touched
var high := -1
var x0 := 0
var x1 := 0
var z0 := 0
var z1 := 0


## The number the shader knows it by.
func slot() -> float:
	return float(at + 1)


func give_back() -> void:
	if not spare.has(p.count):
		spare[p.count] = []
	(spare[p.count] as Array).append(at)
	r = PackedByteArray()


func write() -> void:
	fresh = false
	var i := at / PAGE
	var a := (at % PAGE) * 2
	var b := pages[i]
	pages[i] = b.slice(0, a) + r + b.slice(a + r.size())
	stale[i] = true


## A bite out of it. q: where (the model's metres), reach: how far, hard: what the middle loses (1 = one whole room), keep: nothing goes
## below this, soot: how black it gets. Returns how many rooms have gone.
func bite(q: Vector3, reach: float, hard: float, keep: int, soot: float) -> int:
	var c := p.cell
	var m := (q - p.lo) / c
	var wide := reach * 1.45                          # black further out than broken
	var ax := maxi(int((q.x - wide - p.lo.x) / c.x), 0)
	var bx := mini(int((q.x + wide - p.lo.x) / c.x), p.n.x - 1)
	var ay := maxi(int((q.y - wide - p.lo.y) / c.y), 0)
	var by := mini(int((q.y + wide - p.lo.y) / c.y), p.n.y - 1)
	var az := maxi(int((q.z - wide - p.lo.z) / c.z), 0)
	var bz := mini(int((q.z + wide - p.lo.z) / c.z), p.n.z - 1)
	var gone := 0
	var over := 1.0 / reach
	for y in range(ay, by + 1):
		var dy := (y + 0.5 - m.y) * c.y * over
		for z in range(az, bz + 1):
			var dz := (z + 0.5 - m.z) * c.z * over
			var d2 := dy * dy + dz * dz
			if d2 >= 2.1:
				continue
			var i := (p.n.x * (z + p.n.z * y) + ax) * 2
			for x in range(ax, bx + 1):
				var dx := (x + 0.5 - m.x) * c.x * over
				var d := dx * dx + d2
				if d < 2.1:
					var was := r[i]
					d = sqrt(d) * (0.86 + 0.28 * randf())
					if d < 1.45:
						var black := mini(int(soot * (1.45 - d) * 255.0), 255)
						if black > r[i + 1]:
							r[i + 1] = black
					if d < 1.0 and was > 0:
						var now := was - int(hard * (1.0 - d) * 255.0)
						if was == 1:                  # (nothing was there: no walls in the air when all around it has gone)
							if now < -60 and keep < 2:
								r[i] = 0
						elif now <= 1 and keep < 2:
							r[i] = 0
							left[y] -= 1
							gone += 1
						elif now < keep:
							if was > keep:
								r[i] = keep
						else:
							r[i] = now
				i += 2
	fresh = true
	if gone > 0:
		stands -= gone
		if high < 0:
			low = ay
			high = by
			x0 = ax
			x1 = bx
			z0 = az
			z1 = bz
		else:
			low = mini(low, ay)
			high = maxi(high, by)
			x0 = mini(x0, ax)
			x1 = maxi(x1, bx)
			z0 = mini(z0, az)
			z1 = maxi(z1, bz)
	return gone


## The lowest floor that cannot carry what is above it, or -1.
func cut_at() -> int:
	for y in range(low, mini(high, p.n.y - 1) + 1):
		if p.floors[y] > 3 and left[y] < p.floors[y] * (1.0 - NEED) * (0.62 if p.hall else 1.0) - 0.5:
			return y
	return -1


## Whatever has nothing under it any more and hangs too far out: those rooms are taken away and returned.
func loosen() -> PackedInt32Array:
	var out := PackedInt32Array()
	if high < 0:
		return out
	var nx := p.n.x
	var nz := p.n.z
	var a := nx * nz
	var ax := maxi(x0 - p.span - 1, 0)
	var bx := mini(x1 + p.span + 1, nx - 1)
	var az := maxi(z0 - p.span - 1, 0)
	var bz := mini(z1 + p.span + 1, nz - 1)
	var w := bx - ax + 1
	var h := bz - az + 1
	var y := maxi(low, 0)
	var held := PackedByteArray()                     # of the floor below, inside this window: 0 nothing, 1 it stands, 2 .. it hangs out so far
	held.resize(w * h)
	for z in h:
		for x in w:
			held[z * w + x] = 1 if y == 0 or r[((x + ax) + nx * (z + az) + a * (y - 1)) * 2] > 1 else 0
	while y < p.n.y:
		var now := PackedByteArray()                  # the same for this floor; LOOSE = there, and nothing holds it yet
		now.resize(w * h)
		var some := false
		for z in h:
			for x in w:
				var k := z * w + x
				if r[((x + ax) + nx * (z + az) + a * y) * 2] <= 1:
					continue
				var on := held[k]
				if on == 0 and p.hall:                # walls and roofs lean on what is beside and below them
					for v in range(maxi(z - 1, 0), mini(z + 1, h - 1) + 1):
						for u in range(maxi(x - 1, 0), mini(x + 1, w - 1) + 1):
							var o := held[v * w + u]
							if o > 0 and (on == 0 or o < on):
								on = o
				if (x == 0 and ax > 0) or (x == w - 1 and bx < nx - 1) or (z == 0 and az > 0) or (z == h - 1 and bz < nz - 1):
					on = 1                            # (outside the window all is as it was)
				now[k] = on if on > 0 else LOOSE
				some = some or on != 1
		if some:                                      # who hangs out how far: never further than span, all floors together
			for step in range(1, p.span + 1):
				for k in w * h:
					if now[k] != step:
						continue
					var x := k % w
					if x > 0 and now[k - 1] > step + 1:
						now[k - 1] = step + 1
					if x < w - 1 and now[k + 1] > step + 1:
						now[k + 1] = step + 1
					if k >= w and now[k - w] > step + 1:
						now[k - w] = step + 1
					if k + w < w * h and now[k + w] > step + 1:
						now[k + w] = step + 1
		var fell := 0
		for k in (w * h if some else 0):
			if now[k] > p.span + 1:
				var i := (k % w + ax) + nx * (k / w + az) + a * y
				out.append(i)
				r[i * 2] = 0
				left[y] -= 1
				fell += 1
				now[k] = 0
		held = now
		stands -= fell
		if not some and y > high:
			break
		y += 1
	if not out.is_empty():
		fresh = true
	high = -1
	return out


## Everything from this floor up. (They are gone from here: whoever asked makes a piece of them.)
func above(y0: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var a := p.n.x * p.n.z
	for i in range(a * y0, p.count):
		if r[i * 2] > 1:
			out.append(i)
		r[i * 2] = 0
	for y in range(y0, p.n.y):
		stands -= left[y]
		left[y] = 0
	fresh = true
	high = -1
	return out


## A part of its own out of these rooms: it will fall. was: the building's bytes before they went, or empty = whole ones.
func piece(which: PackedInt32Array, was: PackedByteArray) -> Rooms:
	var o := Rooms.take(p)
	if o == null:
		return null
	o.r.fill(0)
	o.left.fill(0)
	var a := p.n.x * p.n.z
	for i in which:
		o.r[i * 2] = was[i * 2] if not was.is_empty() else 200
		o.r[i * 2 + 1] = was[i * 2 + 1] if not was.is_empty() else 90
		o.left[i / a] += 1
	o.stands = which.size()
	return o


## The middle of these rooms and half their size: [Vector3, Vector3], in the model's metres.
func box_of(which: PackedInt32Array) -> Array:
	var lo := Vector3.INF
	var hi := -Vector3.INF
	var a := p.n.x * p.n.z
	for i in which:
		var c := Vector3(i % p.n.x, i / a, (i % a) / p.n.x)
		lo = lo.min(c)
		hi = hi.max(c)
	lo = p.lo + lo * p.cell
	hi = p.lo + (hi + Vector3.ONE) * p.cell
	return [(lo + hi) * 0.5, (hi - lo) * 0.5]


## How high it still stands (the model's metres).
func top() -> float:
	for y in range(p.n.y - 1, -1, -1):
		if left[y] > 0:
			return p.lo.y + (y + 1) * p.cell.y
	return 0.0


## Is there anything at this place? (The model's metres.)
func solid(q: Vector3) -> bool:
	return there(p, r, q)


static func there(pl: Plan, of: PackedByteArray, q: Vector3) -> bool:
	var c := Vector3i(((q - pl.lo) / pl.cell).floor())
	if c.x < 0 or c.y < 0 or c.z < 0 or c.x >= pl.n.x or c.y >= pl.n.y or c.z >= pl.n.z:
		return false
	return of[(c.x + pl.n.x * (c.z + pl.n.z * c.y)) * 2] > 1


## Where a line from a to b first meets something that stands: a number 0 .. 1 along it, or -1. of: these rooms' bytes.
static func meets(pl: Plan, of: PackedByteArray, a: Vector3, b: Vector3) -> float:
	var m := (a - pl.lo) / pl.cell
	var d := (b - a) / pl.cell
	var n := Vector3(pl.n)
	var t := 0.0
	var end := 1.0
	for k in 3:                                       # the stretch that lies inside its box
		if absf(d[k]) < 1e-6:
			if m[k] < 0.0 or m[k] >= n[k]:
				return -1.0
			continue
		var u := -m[k] / d[k]
		var v := (n[k] - m[k]) / d[k]
		t = maxf(t, minf(u, v))
		end = minf(end, maxf(u, v))
	if t >= end:
		return -1.0
	var q := m + d * (t + 1e-4)
	var x := clampi(int(q.x), 0, pl.n.x - 1)
	var y := clampi(int(q.y), 0, pl.n.y - 1)
	var z := clampi(int(q.z), 0, pl.n.z - 1)
	var sx := 1 if d.x > 0.0 else -1
	var sy := 1 if d.y > 0.0 else -1
	var sz := 1 if d.z > 0.0 else -1
	var ex := INF if absf(d.x) < 1e-6 else absf(1.0 / d.x)
	var ey := INF if absf(d.y) < 1e-6 else absf(1.0 / d.y)
	var ez := INF if absf(d.z) < 1e-6 else absf(1.0 / d.z)
	var tx := INF if ex == INF else (float(x + (1 if sx > 0 else 0)) - m.x) / d.x
	var ty := INF if ey == INF else (float(y + (1 if sy > 0 else 0)) - m.y) / d.y
	var tz := INF if ez == INF else (float(z + (1 if sz > 0 else 0)) - m.z) / d.z
	for i in 120:
		if of[(x + pl.n.x * (z + pl.n.z * y)) * 2] > 1:
			return t
		if tx < ty and tx < tz:
			t = tx
			tx += ex
			x += sx
			if x < 0 or x >= pl.n.x:
				return -1.0
		elif ty < tz:
			t = ty
			ty += ey
			y += sy
			if y < 0 or y >= pl.n.y:
				return -1.0
		else:
			t = tz
			tz += ez
			z += sz
			if z < 0 or z >= pl.n.z:
				return -1.0
		if t > end:
			return -1.0
	return -1.0
