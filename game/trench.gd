class_name Trench
## THE MARIANA TRENCH: a crack in the sea floor, thirteen kilometres north-east of Haven, five kilometres long and as deep as the real one: 10,935 m. Its walls are not in the map (that knows one height for each place, and here some hang
## over): they are sums, the same ones as in trench.gdshaderinc, which draws them. Whoever changes one changes the other (look_trench.tscn compares them).

const AT := Vector2(21480.0, 31080.0)     # its middle: open sea, nothing but the flat floor at 70 m under it and 200 m to every side (look_trench.tscn makes sure)
const HALF := Vector2(760.0, 2700.0)      # nobody further away than this from it has anything to do with it
const LONG := 2450.0
const FLOOR := 10935.0
const DEEP: Array[float] = [0.0, 70.0, 260.0, 900.0, 1500.0, 2300.0, 3300.0, 4300.0, 5400.0, 6050.0, 6700.0, 8000.0, 10300.0, 10940.0]
const WIDE: Array[float] = [420.0, 370.0, 240.0, 150.0, 175.0, 120.0, 215.0, 150.0, 120.0, 84.0, 98.0, 150.0, 270.0, 300.0]
## What the water is called from so many metres down.
const ZONES: Array = [[0.0, "SUNLIGHT ZONE"], [200.0, "TWILIGHT ZONE"], [1000.0, "MIDNIGHT ZONE"], [4000.0, "THE ABYSS"], [6000.0, "HADAL ZONE"], [10850.0, "CHALLENGER DEEP"]]


## The middle of the nearest one (the world repeats).
static func here(at: Vector3) -> Vector3:
	return World.near(Vector3(AT.x, 0.0, AT.y), at)


## Is this place over it, or in it?
static func over(at: Vector3) -> bool:
	var o := at - here(at)
	return absf(o.x) < HALF.x and absf(o.z) < HALF.y


static func wide(d: float) -> float:
	for i in 13:
		if d < DEEP[i + 1]:
			return lerpf(WIDE[i], WIDE[i + 1], smoothstep(DEEP[i], DEEP[i + 1], d))
	return WIDE[13]


static func _wob(a: float, b: float) -> float:
	return sin(a + 1.7 * sin(b * 0.9)) * cos(b + 1.3 * sin(a * 0.7))


## Its middle line at this place along it, that deep: so far across.
static func mid(z: float, d: float) -> float:
	return 130.0 * sin(z / 610.0 + 0.7) + 60.0 * sin(z / 233.0 + 2.1) + 90.0 * sin(d / 900.0 + 0.5) + 45.0 * sin(d / 370.0 + z / 900.0)


## How much free water there is round this place (o: from the trench's middle), less than nothing inside the rock. Sideways, mostly: the way to the wall is a little shorter.
static func gap(o: Vector3) -> float:
	var d := -o.y
	var side := o.x - mid(o.z, d)
	var q := 1.0 if side > 0.0 else -1.0
	var r := 34.0 * _wob(o.z / 170.0 + q * 2.0, d / 120.0) + 14.0 * _wob(o.z / 61.0 - q, d / 47.0 + q) + 5.0 * _wob(o.z / 23.0 + q * 3.0, d / 19.0)
	var l := fposmod(d / 170.0 + 0.22 * sin(o.z / 300.0 + q), 1.0)
	var ledge := smoothstep(0.0, 0.08, l) * (1.0 - smoothstep(0.08, 1.0, l))
	var g := wide(d) + r - 26.0 * ledge - absf(side)
	g = minf(g, LONG + 0.8 * r - absf(o.z))
	var i := floorf(d / 430.0 + 0.5)
	if i > 0.5 and i < 24.5:
		g = minf(g, Vector2(o.z - 1250.0 * sin(i * 2.4 + 1.0), d - i * 430.0 + 34.0 * sin(o.x / 90.0 + i)).length() - 15.0 - 13.0 * fposmod(i * 0.618, 1.0) - 0.25 * r)
	return minf(g, FLOOR - 13.0 - 9.0 * _wob(o.z / 140.0, o.x / 120.0) - 4.0 * _wob(o.z / 47.0, o.x / 53.0) - d)


## The same for any place in any sea: over a flat floor it is simply how high above it one is.
static func room(at: Vector3) -> float:
	var up := at.y - World.land(at.x, at.z)
	if up > 120.0 or not over(at):
		return up
	return maxf(up, gap(at - here(at)))


## Which way it is away from the nearest wall (or up from the ground).
static func away(at: Vector3) -> Vector3:
	const E := 3.0
	var out := Vector3(room(at + Vector3(E, 0, 0)) - room(at - Vector3(E, 0, 0)), room(at + Vector3(0, E, 0)) - room(at - Vector3(0, E, 0)), room(at + Vector3(0, 0, E)) - room(at - Vector3(0, 0, E)))
	return out.normalized() if out.length_squared() > 0.000001 else Vector3.UP


## This place, or one so many metres away from whatever is solid there: the ground of any sea, or the trench's walls.
static func clear_of(at: Vector3, off: float) -> Vector3:
	if not over(at):
		return Vector3(at.x, maxf(at.y, World.land(at.x, at.z) + off), at.z)
	for i in 5:
		var tight := room(at)
		if tight > off * 0.9:
			break
		at += away(at) * (off - tight)
	return at


## A place on its wall: so far along it (z), so deep, on the west side (-1) or the east (1), and so many metres in front of the rock. In the world, for the copy nearest to `me`.
static func wall(z: float, d: float, side: float, off: float, me: Vector3) -> Vector3:
	var o := Vector3(mid(z, d), -d, z)
	var a := 0.0
	var b := 700.0
	for i in 16:                                      # (between the middle, which is free, and the rock)
		var m := (a + b) * 0.5
		if gap(o + Vector3(m * side, 0, 0)) > off:
			a = m
		else:
			b = m
	return here(me) + o + Vector3(a * side, 0, 0)


## The next ledge below this depth, on that side: where something can lie. The same things as wall(), and it stands on the rock.
static func shelf(z: float, d: float, side: float, me: Vector3) -> Vector3:
	var k := 0.22 * sin(z / 300.0 + side)
	var deep := (ceilf(d / 170.0 + k) + 0.075 - k) * 170.0
	var at := wall(z, deep - 26.0, side, 13.0, me)
	for i in 60:
		if room(at) < 1.0:
			break
		at.y -= 0.8
	return at


## Which way it goes down from here (or up: ahead < 0), round the bridges and off the walls. For whoever steers by himself.
static func way_on(at: Vector3, ahead := 80.0) -> Vector3:
	var o := at - here(at)
	var d := clampf(-o.y + ahead, 5.0, FLOOR - 30.0)
	var best := Vector3(mid(o.z, d), -d, o.z)
	var most := -1e9
	for dz: float in [0.0, 45.0, -45.0, 100.0, -100.0, 170.0, -170.0]:
		var z := clampf(o.z + dz, -LONG + 260.0, LONG - 260.0)
		var to := Vector3(mid(z, d), -d, z)
		var free_here := minf(minf(gap(to), gap((o + to) * 0.5)), 60.0) - absf(dz) * 0.10
		if free_here > most:
			most = free_here
			best = to
	return (best - o).normalized()


static func zone(d: float) -> int:
	var n := 0
	for i in ZONES.size():
		if d >= float(ZONES[i][0]):
			n = i
	return n


## How much one can stand on of everything down there: tons on every square centimetre is what the panel shows as bar.
static func bar(d: float) -> int:
	return roundi(1.0 + d * 0.1013)
