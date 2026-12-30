class_name Stage
extends Node3D
## What a sortie is made of: who and what is in the air, how it gets there, and the questions the rest of the game asks about it.
## game.gd is built on this and makes it move.

signal over(result: Dictionary)
signal siege_asks(what: Dictionary)      # a wave is beaten: go on? (siege.gd)

const GUN_FAST := 920.0
const SHEDS := [[134, 90, 26, 28, 20], [134, 20, 26, 28, 20], [134, -50, 26, 28, 20], [128, -150, 13, 20, 12], [128, -186, 7, 7, 39], [136, 170, 8, 28, 15]]      # beside our runway: [east, south, half its size, its height]
const DAYS_ON: Array[String] = ["dawn", "noon", "afternoon", "sunset", "night", "storm"]      # Endless goes through them
const VIEWS: Array[String] = ["chase", "cockpit", "top"]
const BIG_VIEWS: Array[String] = ["chase", "sight", "cockpit", "top"]

var world: World
var fx: Fx
var town: Town                    # the buildings that are many
var ground: Ground                # what is burnt, and what has fallen in the villages
var aim: Aim                      # the circle the player points with
var choice: Choice                # the target he has picked
var spy: Spy                      # his binoculars
var seats: Seats                  # pilot, tail gunner, the gunship's gunner
var veil: Veil                    # how well they see us
var xplane: XPlane                # the rocket plane's own rules
var kit: Kit                      # what only this plane can do (kit.gd)
var wounds: Wounds                # what has been shot off it (wounds.gd)
var ship: Flagship                # the last battleship and the fight round her
var trident: Trident              # the big rocket and its sortie
var sun_cam: SunCam
var war: War
var beasts: Beasts                # what lives under water
var shaded: Array = []            # places whose buildings throw shadows: [middle, half their size]
var razed := 0                    # buildings the player has brought down
var damage := 0.0                 # ... in millions
var broken := 0                   # robots and trucks
var bot_line := []
var guard := false                # the shelter in the city must not fall
var own_t := -9.0
var plenty := false               # bombs without end
var refill_t := 0.0
var goal_share := 0.0             # so much of the city has to come down
var hold_left := -1.0             # seconds to hold out
var hold_word := "TIME LEFT"
var machines: Machines
var siege: Siege                  # the waves of Free Fire
var convoy: Convoy                # supply runs, ours and theirs
var raiders: Raiders              # an air raid on an island of ours
var crew: Crew                    # gunners of ours in a helicopter
var pods: Pods                    # ... and its rockets
var beach: Beach                  # the island war's landings
var strike: Strike
var hands: Hands
var cam: Camera3D
var player: Craft
var shade: MeshInstance3D
var shade_parts: Array = []
var foes: Array[Foe] = []
var falling: Array[Foe] = []
var shots: Array[Shot] = []
var rockets: Array[Missile] = []

# what the player is holding (main.gd or a test fills this in)
var pad := {"steer": Vector2.ZERO, "fire": false, "rocket": false, "brake": false, "roll": false, "head": Vector2.ZERO, "view": false, "next": false, "next_held": false, "look": false, "swap": false, "swap_back": false, "gear": false, "release": false,
	"more": 0.0, "less": 0.0, "left": Vector2.ZERO, "near": 0.0, "rudder": 0.0, "flaps": 0, "aim": Vector2.ZERO, "aim_mouse": Vector2.ZERO, "wheel": 0.0, "zoom": false, "seat": false, "trick": 0, "trick_on": false, "gun_1": false, "gun_2": false, "gun_3": false, "lift": 0.0}

var plane: Dictionary = Planes.LIST[0]
var state := "fly"                # runway fly eject chute pickup crash lost won demo
var state_t := 0.0
var view := "chase"
var view_was := "chase"
var view_t := 1.0
var tall_px := 267.0

var hull := 100.0
var vapor: MeshInstance3D
var trail_c := 0.0
var dim := 0.0                    # the blood leaves the head in long hard turns
var showing := false              # behind the menus: one plane, close up
var shown_id := ""
var jets := 3
var safe := 0.0                   # can't be hurt for this long
var heat := 0.0
var jammed := false
var rack := 4.0
var gun_t := 0.0
var mark: Foe                     # what the sights are on
var lock := 0.0
var fired := 0
var landed := 0
var kills := 0
var score := 0
var chain := 0
var chain_t := 0.0
var lost_jets := 0
var clock := 0.0
var feed: Array = []              # [text, colour, age]
var hurt := 0.0                   # red edge, and where from
var hurt_from := Vector3.ZERO
var shake := 0.0
var mist := 0.0                   # inside a cloud
var pull_up := false
var slowmo := 0.0
var roof := 6500.0                # the others do not follow us any higher
var middle := Vector3.ZERO
var base_hits := 0
var ferry: Foe
var boss: Foe
var wing: Foe

var sortie := -1                  # -1 = endless
var data := {}
var steps: Array = []
var step_i := 0
var step_t := 0.0
var step_dt := 0.0
var goal_text := ""
var goal_of := ""
var goal_spare := 0               # so many of them may stay
var hint := ""
var hint_t := 0.0
var used := {}                    # which hinted things the player has done
var wave := 0
var banner := ""
var banner_t := 0.0
var skill := 0.3

var radio: Array = []
var saying := {}
var said_t := 0.0
var quiet_t := 0.0
var tokens_t := 0.0

var head := Vector2.ZERO          # where the pilot looks: right and up, in radians
var over_k := 0.0
var sun_here := 1.0               # how much sun falls on us
var a_lag := Basis.IDENTITY       # the chase camera's two lags
var b_lag := Basis.IDENTITY
var looks_free := 0.0             # so long he has been looking round himself while he holds the look button
var hop_k := 0.0                  # how far the camera has gone over to that of the hover, and that one
var hop_eye := Basis.IDENTITY
var orbit := 0.0
var seat: Node3D
var chute: Node3D
var seat_vel := Vector3.ZERO
var pick_dir := Vector3.FORWARD
var held_was := {}
var spray_t := 0.0
var smoke_t := 0.0
var field := Vector3.ZERO         # the airfield that is ours in this sortie
var home_at := "field"            # ... and which one that is (Sorties.HOMES)
var way_in := 0.0                 # ... from which side it can be reached: 0 from both, 1 only from the south, -1 only from the north
var strip: MeshInstance3D
var strip_shade := []
var exposed := 0.0                # how long their radar has seen us
var flood: Flood                  # only where a dam breaks
var whoosh_t := 0.0
var hurt_by := {}
var mach_was := 0.0
var mach_t := 0.0
var scrape_t := 0.0
var wreck := Vector3.ZERO          # where the last jet went in
var wreck_way := Vector3.FORWARD
var in_pieces := false
var bits: Array = []              # wreckage in the air: [node, speed, tumble]
var new_seat := false             # he sits in another plane now (change_over): it needs its own cockpit (main.gd)
var cut := 0.0                    # black between a crash and the next jet
var launched := -9.0              # when the last missile left a helicopter
var arm := "missile"              # what the release button lets go: missile or bomb
var kind := "iron"                # which bomb is next
var load_now := {}                # how many of each kind are left
var arm_line := []
var bombs: int:                   # all kinds together
	get:
		var n := 0
		for k: String in load_now:
			n += int(load_now[k])
		return n
var bombs_out := 0
var bombs_in := 0
var drop_at: Array = []           # where a bomb let go now would land: [place, seconds]
var landing := false              # the story wants us on the ground
var landed_ok := false
var skip_t := 0.0
var service := 0.0                # the ground crew at work, 0..1; -1 = done, until we leave
var touch_v := 0.0                # how hard we came down
var tail_t := 0.0
var flare_t := 0.0
var impact := 99.0                # seconds until we hit something, the way we are going


func _ready() -> void:
	world = World.new()
	add_child(world)
	fx = Fx.new()
	add_child(fx)
	cam = Camera3D.new()
	cam.near = 0.4
	cam.far = 24000.0
	var e := Environment.new()                        # light that spills: the sun, flames, tracers, glints
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.glow_enabled = true
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	e.glow_hdr_threshold = 1.0
	e.glow_hdr_scale = 1.6
	e.glow_strength = 1.0
	e.glow_bloom = 0.0
	Look.spill(e, tall_px)
	cam.environment = e
	add_child(cam)
	cam.current = true
	strip = Models.make("airfield", 1.0, 0.0, false)
	add_child(strip)
	strip_shade = [field, 560.0]
	shaded.append(strip_shade)
	settle_home("field")
	aim = Aim.new(self)
	choice = Choice.new(self)
	spy = Spy.new(self)
	seats = Seats.new(self)
	add_child(seats)
	veil = Veil.new(self)
	xplane = XPlane.new(self)
	add_child(xplane)
	trident = Trident.new(self)
	add_child(trident)
	ship = Flagship.new(self)
	add_child(ship)
	player = _new_jet()
	Wounds.warm_up(self as Game)
	aim.reset()
	sun_cam = SunCam.new(self)
	add_child(sun_cam)
	war = War.new(self)
	add_child(war)
	beasts = Beasts.new(self as Game)
	add_child(beasts)
	shade = MeshInstance3D.new()
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shadow.gdshader")
	shade.material_override = sm
	shade.custom_aabb = AABB(Vector3.ONE * -5000, Vector3.ONE * 10000)
	add_child(shade)
	dress_shade()


## The jet's shadow is its own model pressed flat. Wings that swing cast theirs apart from the body.
func dress_shade() -> void:
	for c in shade.get_children():
		c.queue_free()
	shade_parts.clear()
	shade.mesh = Models.mesh(str(plane.id) + ("_b" if player.swings else ""))
	if player.swings:
		for m: Dictionary in player.moving:
			var n := MeshInstance3D.new()
			n.mesh = (m.node as MeshInstance3D).mesh
			n.material_override = shade.material_override
			n.custom_aabb = shade.custom_aabb
			shade.add_child(n)
			shade_parts.append([n, m.node])


## Into another plane in the middle of a flight, and out of it again: the kit stays, everything else is that plane's own. old = what this returned when he left it: then it is the same
## one, as he has left it. The one he leaves stays where it is, and whoever called this looks after it, or lets go of it (it is freed when he gets back into an old one).
func change_over(id: String, old := {}) -> Dictionary:
	var was := {"craft": player, "wounds": wounds, "vapor": vapor, "hull": hull, "rack": rack, "load": load_now}
	for a: Array in player.trail_a:
		a.clear()
	plane = Planes.find(id)
	if old.is_empty():
		player = _new_jet(true)
	else:
		player = old.craft
		wounds = old.wounds
		vapor = old.vapor
		hull = old.hull
		rack = old.rack
		load_now = old.load
		seats.reset()
		(was.craft as Craft).queue_free()
	heat = 0.0
	jammed = false
	mark = null
	lock = 0.0
	arm = "bomb" if big_plane() else "missile"
	new_seat = true
	dress_shade()
	return was


## keep: the kit that is there stays.
func _new_jet(keep := false) -> Craft:
	var c := Craft.new()
	add_child(c)
	c.set_wings(plane)
	c.slow = plane.get("slow", 95.0)
	c.dress_plane(plane)
	c.light_up(plane.flames, plane.wide)
	c.leg = float(plane.leg) * float(plane.size)
	hull = plane.hull
	rack = plane.rack
	load_now = (plane.load as Dictionary).duplicate()
	arm = "bomb" if big_plane() else "missile"
	kind = plane.load.keys()[0] if not (plane.load as Dictionary).is_empty() else "iron"
	seats.reset()
	if not keep:
		if kit:
			kit.away()
			kit.queue_free()
		kit = Kit.of(self as Game, plane.id)
		add_child(kit)
	wounds = Wounds.new(self as Game, c)
	_wheels_on(c)
	vapor = MeshInstance3D.new()
	vapor.mesh = Fx.cone_mesh()
	var vm := ShaderMaterial.new()
	vm.shader = preload("res://vapor.gdshader")
	vapor.material_override = vm
	var wide: float = minf((plane.tips as Vector3).x, 7.5)
	vapor.scale = Vector3(wide, wide, wide * 1.05)
	vapor.position = Vector3(0, 0, -wide * 0.42)
	c.body.add_child(vapor)
	return c


func _wheels_on(c: Craft) -> void:
	var list: Array = plane.legs                      # the nose wheel, then the right side's: each has a twin on the left
	var fat := 1.35 if big_plane() else (0.62 if plane.has("rocket") else 1.0)
	for i in list.size() * 2 - 1:
		var at: Vector3 = list[(i + 1) >> 1]
		if i > 0 and i % 2 == 0:
			at.x = -at.x
		var m := c.wear("leg_nose" if i == 0 or i > 2 else "leg_main", at, 1.0, 0.0)
		m.set_meta("tall", float(plane.leg) + at.y)
		m.scale = Vector3.ONE * fat
		m.add_to_group("legs")


func _show_legs() -> void:
	for m in player.body.get_children():
		if m.has_meta("tall"):
			var k := smoothstep(0.0, 1.0, player.gear)
			m.visible = k > 0.02
			m.rotation.x = (1.0 - k) * 1.65
			(m as Node3D).scale.y = float(m.get_meta("tall")) / 2.0 * maxf(k, 0.05)


## Our airfield in this sortie: Haven, or the strip in one of the lands beyond the islands. (In the island war: the copy of it nearest to
## where we fight.)
func settle_home(which: String, near := Vector3.INF) -> void:
	home_at = which
	field = site_at(which)
	if near != Vector3.INF:
		field = World.near(field, near)
	strip.visible = true
	way_in = free_end(field)
	strip.position = field + Vector3(0, 0.3, 0)
	strip_shade[0] = field


## Some runways have a mountain at one end. 0: both ends are free, 1: only the southern one, -1: only the northern one.
static func free_end(c: Vector3) -> float:
	var worst := {1.0: 1e9, -1.0: 1e9}
	for s: float in worst:
		for i in 90:
			var d := 60.0 + i * 50.0
			for x: float in [-30.0, 30.0]:
				worst[s] = minf(worst[s], c.y + 4.0 + d * 0.0612 - World.solid_y(c.x + x, c.z + s * (470.0 + d)))
	if worst[1.0] > -8.0 and worst[-1.0] > -8.0 or worst[1.0] <= -8.0 and worst[-1.0] <= -8.0:
		return 0.0
	return 1.0 if worst[1.0] > -8.0 else -1.0


static func site_at(which: String) -> Vector3:
	var b: Array = World.sites[which]
	return Vector3(b[0], b[2], b[1])


## A place by its name in data/sites.json, or by its number in one of the two lists there. (They all lie where the sorties need them: the
## islands' places round Haven, the others together in their own land.)
func place_of(near: Variant) -> Vector3:
	if near is String:
		return site_at(near)
	if near[0] is String and near[0] == "mid":        # halfway between two places
		var from := place_of(near[1])
		return from.lerp(World.near(place_of(near[2]), from), 0.5)
	var p: Array = World.sites[near[0]][int(near[1])]
	return Vector3(p[0], maxf(p[2], 0.0), p[1])


func spawn(type: String, at: Vector3, dir: Vector3) -> Foe:
	var f := Foe.new()
	add_child(f)
	f.set_up(type, skill)
	if f.kind in ["air", "drone", "path"]:
		at.y = maxf(at.y, World.floor_y(at.x, at.z) + 160.0)
	f.position = at
	f.face(dir)
	f.show_body(0.0, fx.now)
	foes.append(f)
	return f


func spawn_group(s: Dictionary) -> void:
	var here := player.position
	var f := Vector3(player.ahead().x, 0, player.ahead().z).normalized()
	var side: String = s.side
	var far: float = s.far
	var from := here
	match side:
		"front": from = here + f.rotated(Vector3.UP, randf_range(-0.35, 0.35)) * far
		"behind": from = here - f.rotated(Vector3.UP, randf_range(-0.4, 0.4)) * far
		"around": from = here + f.rotated(Vector3.UP, randf_range(1.0, 2.6) * [-1, 1].pick_random()) * far
		"north": from = field + Vector3(randf_range(-600, 600), 520, -far)
		"south": from = field + Vector3(randf_range(-600, 600), 520, far)
		"sea": from = middle
	if side in ["front", "behind", "around"]:
		from.y = clampf(here.y + randf_range(-60, 160), 260.0, 900.0)
	var to := field if side in ["north", "south"] else here
	var dir := Vector3(to.x - from.x, 0, to.z - from.z).normalized()
	if side in ["sea", "ground"]:
		dir = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	var across := dir.cross(Vector3.UP)
	var grounds := _ground_spots() if side == "ground" else []
	var i := 0
	for type: String in s.foes:
		for k in int(s.foes[type]):
			var at := from + across * ((i + 1) >> 1) * (75.0 if i % 2 else -75.0) - dir * absf(i - 1) * 40.0
			var kind: String = Foe.TYPES[type].kind
			if kind == "path":
				at = from + across * (k - 1) * 130.0 - dir * (k % 2) * 150.0
			elif kind == "sea":
				at = _sea_spot(from, 170.0 + 210.0 * i, i)
			elif kind == "site":
				at = grounds[i % grounds.size()]
			elif side in ["sea", "north", "south"]:
				at = from + across * (k * 90.0 - 45.0) + Vector3.UP * (randf_range(320, 480) if side == "sea" else 90.0)
			var foe := spawn(type, at, dir)
			foe.lively = s.get("lively", false)
			if s.has("to"):
				foe.goal = field + Vector3(0, 470, 0)
				if s.to == "ferry" and is_instance_valid(ferry):
					foe.prey = ferry
			i += 1
	tokens_t = 0.0


func _sea_spot(from: Vector3, out: float, i: int) -> Vector3:
	for n in 60:
		var a := i * 2.39996 + n * 0.7
		var p := from + Vector3(cos(a), 0, sin(a)) * (out + n * 14.0)
		p.y = 0.0
		var ok := true
		for q in 6:
			var e := p + Vector3(cos(q * TAU / 6), 0, sin(q * TAU / 6)) * 150.0
			if World.land(e.x, e.z) > -14.0:
				ok = false
				break
		for o in foes:
			if o.position.distance_to(p) < 170.0:
				ok = false
		if ok:
			return p
	return Vector3(from.x, 0, from.z)


func _ground_spots() -> Array:
	var all: Array = []
	for p: Array in World.sites.land:
		all.append(World.near(Vector3(p[0], p[2], p[1]), middle))
	all.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_to(middle) < b.distance_to(middle))
	var out := []
	for p: Vector3 in all.slice(0, 2):
		out.append(Vector3(p.x, World.floor_y(p.x, p.z) + 1.0, p.z))
	for i in 4:                                       # two launchers around each mast
		var c: Vector3 = all[i >> 1]
		var best := c
		for n in 24:
			var a := n * 0.9 + i * 3.0
			var q := c + Vector3(cos(a), 0, sin(a)) * (170.0 + n * 7.0)
			q.y = World.floor_y(q.x, q.z) + 1.0
			if q.y > 7.0 and absf(q.y - World.floor_y(q.x + 16, q.z)) < 9.0:
				best = q
				break
		out.append(best)
	return out


func raise_boss() -> void:
	boss = spawn("leviathan", field + Vector3(500, 640, -3700), Vector3.BACK)
	boss.goal = field
	for p: Array in [["lev_engine", Vector3(-47, -4, -36)], ["lev_engine", Vector3(47, -4, -36)], ["lev_engine", Vector3(-47, -4, 34)], ["lev_engine", Vector3(47, -4, 34)],
			["lev_gun", Vector3(0, 34, 4)], ["lev_gun", Vector3(0, 27, -56)], ["lev_gun", Vector3(0, -36, -30)], ["lev_gun", Vector3(0, -36, 22)],
			["lev_gun", Vector3(-26, 6, -58)], ["lev_gun", Vector3(26, 6, -58)], ["lev_core", Vector3(0, 26.5, 66)]]:
		var f := spawn(p[0], boss.position + p[1], Vector3.BACK)
		f.hull_part = boss
		f.bolt = p[1]
		f.shut = p[0] == "lev_core"


## How steep the way down to the runway is, as the gates show it: metres down for each metre on. A rocket without fuel comes down steeper.
func slope() -> float:
	return 0.0612 if not player.rocket else 0.14


func flying() -> bool:
	return state == "fly" and (not player.wheels or kit.afloat())


## Too low for their radar? (Only in sorties that say how low that is.)
func low_enough() -> bool:
	return data.has("low") and player.position.y - World.floor_y(player.position.x, player.position.z) < float(data.low)


## ... then their launchers can't see us either. When we come up it takes them a moment.
func hidden() -> bool:
	return data.has("low") and exposed < 2.5


func count(type: String) -> int:
	var n := 0
	for f in foes:
		if f.meant(type) and f.alive():
			n += 1
	return n


## The highest solid thing here: ground, trees or a roof.
func solid(x: float, z: float) -> float:
	return maxf(World.solid_y(x, z), town.roof_at(x, z))


func hostiles() -> int:
	var n := 0
	for f in foes:
		if f.side == 1 and f.alive() and not f.kind in ["part", "boss", "beast"]:
			n += 1
	return n


func rockets_at_me() -> int:
	var n := 0
	for m in rockets:
		if not m.mine and not m.lost and m.target == player:
			n += 1
	return n


func gap_to_friend(me: Foe) -> float:
	var best := 9999.0
	for f in foes:
		if f != me and f.kind == "air":
			best = minf(best, f.position.distance_squared_to(me.position))
	return sqrt(best)


func mark_for(friend: Foe) -> Craft:
	if state == "demo" or player.wheels and not kit.afloat():
		return null
	var best: Foe = null
	var far := 2600.0
	for f in foes:
		if f.side == 1 and f.alive() and not f.kind in ["part", "boss", "site"] and f.type != "vulture":
			var d := f.position.distance_to(friend.position) + (900.0 if f.kind != "air" else 0.0) + (700.0 if f == mark else 0.0)
			if d < far:
				far = d
				best = f
	return best


func _corners() -> Array[Vector3]:
	var b := player.pose() * float(plane.size)
	var w: Vector3 = plane.tips
	var r := Vector2(wounds.reach(1), wounds.reach(-1)) if wounds.on else Vector2.ONE      # (a wing that has lost its tip doesn't touch with it any more)
	var out: Array[Vector3] = []
	for c: Vector3 in [Vector3(0, -0.2, -float(plane.nose)), Vector3(0, -0.8, 0), Vector3(0, 0, float(plane.tail)), w * 0.94 * r.x, Vector3(-w.x, w.y, w.z) * 0.94 * r.y]:
		out.append(player.position + b * c)
	return out


func _in_a_building(q: Vector3) -> bool:
	var d := q - field
	if absf(d.x) > 200.0 or absf(d.z) > 260.0 or d.y > 40.0 or d.y < 0.0 or not strip.visible:
		return false
	for b: Array in SHEDS:
		if absf(d.x - b[0]) < b[2] and absf(d.z - b[1]) < b[3] and d.y < b[4]:
			return true
	return false


func on_strip(p: Vector3) -> bool:
	return absf(p.x - field.x) < 25.0 and absf(p.z - field.z) < 472.0


func _scatter(at: Vector3, v: Vector3, n: int) -> void:
	for i in n:
		var m := Models.make("chunk" if i > 2 else ["bit_wing", "bit_tail", "bit_nose"][i], randf_range(0.9, 2.2) if i > 2 else float(plane.size), 0.0)
		add_child(m)
		m.position = at + Vector3.UP * 3.0
		(m.material_override as ShaderMaterial).set_shader_parameter("burn", 0.8)
		var out := Fx.anywhere()
		out.y = absf(out.y) * 1.1 + 0.35
		bits.append([m, v * Vector3(0.45, 0.0, 0.45) * randf_range(0.3, 1.0) + out * randf_range(14.0, 52.0), Fx.anywhere() * randf_range(3.0, 11.0), 0.0])


func _pieces(dt: float) -> void:
	for b: Array in bits.duplicate():
		var m: Node3D = b[0]
		var v: Vector3 = b[1]
		b[3] += dt
		v.y -= 20.0 * dt
		m.position += v * dt
		var low := World.floor_y(m.position.x, m.position.z)
		if m.position.y < low + 0.6:
			if low <= 0.05:
				fx.splash(Vector3(m.position.x, 0.5, m.position.z), 3.5)
				bits.erase(b)
				m.queue_free()
				continue
			m.position.y = low + 0.6
			v = Vector3(v.x * 0.55, absf(v.y) * 0.32, v.z * 0.55)
			b[2] = (b[2] as Vector3) * 0.6
		b[1] = v
		var turn: Vector3 = b[2]
		if turn.length() > 0.2:
			m.rotate(turn.normalized(), turn.length() * dt)
		if b[3] < 5.0 and randf() < dt * 22.0:
			fx.puff(m.position, Vector3.UP * 3.0, 1.0, 4.0, 1.5, Color(0.17, 0.16, 0.19), 0, 4.0, 1.0)
			if b[3] < 1.6:
				fx.puff(m.position, v * 0.3, 1.2, 2.2, 0.4, Color.WHITE, 1, 2.0, 1.0)
		if b[3] > 14.0:
			bits.erase(b)
			m.queue_free()


func _like_new() -> void:
	hull = plane.hull
	player.soot(0.0)
	heat = 0.0
	jammed = false
	rack = plane.rack
	load_now = (plane.load as Dictionary).duplicate()
	kit.fresh()
	wounds.heal()


## Whoever is not the pilot shoots along his own line of sight.
func sight_dir() -> Vector3:
	if seats.dome():
		return seats.tail_dir()
	if seats.at == "guns":
		return -seats.look.z
	if seats.at == "post":
		return beach.post.dir()
	if player.rotor and aim.on() and (-player.att.z).angle_to(aim.dir()) < 0.75:      # (it stands level in the air, and looks down at them)
		return aim.dir()
	if seats.at == "ship":
		return ship.dir()
	return kit.nose()


## The camera that follows a big shell: that of our island's guns, or the battleship's.
func shell_eye() -> ShellCam:
	return ship.eye if ship.on else beach.post.eye


## What the two sticks do right now (main.gd): "stick" = fly by hand, "point" = move the circle (AIM), "gun" = both hands on a gun or a camera,
## "both" = a helicopter with both sticks (rotor.gd), "hover" = the same for something that stands on its engine (Hands._hop).
func grip() -> String:
	if state != "fly" or by_itself():
		return "stick"
	if strike.watching or seats.gunning():
		return "gun"
	if Snd.both() and not from_above():
		return "both"
	if hovers():
		return "hover"
	return "point" if Snd.aims() and view in ["chase", "cockpit"] else "stick"


## The big rocket, or the shuttle out in space: the left stick moves it, up is up, and the four ways of steering don't count.
func by_itself() -> bool:
	return trident.has() or kit.holds()


## Standing on its engine, and both sticks are a helicopter's.
func hovers() -> bool:
	return stands_by_pad() and not from_above()


## The same, whatever the view: from above the left stick points where to go, but the buttons stay where they are. (FLY ends it at once: from then on the
## sticks are a plane's.)
func stands_by_pad() -> bool:
	return player.hop_in and player.hop == 1 and Main.by_pad and int(Snd.opt.heli) < 2 and not Snd.easy() and seats.at == "pilot" and not strike.watching and state == "fly"


## A helicopter's pilot with both sticks: these are his buttons (Main._buttons), also in the overhead view.
func has_both() -> bool:
	return state == "fly" and Snd.both() and not by_itself() and not strike.watching and not seats.gunning()


## Is it flown from above now? On its wheels that view is the one from behind (Game._camera), so the sticks are, too.
func from_above() -> bool:
	return view == "top" and not player.wheels


## The two that are made for bombing.
func big_plane() -> bool:
	return Planes.bombs(plane) > 6 and not plane.has("rotors") and not plane.has("boat") and not plane.has("drops")


## The views this plane has: those that carry many bombs, or very good ones, also have a bomb sight.
func views() -> Array[String]:
	return BIG_VIEWS if big_plane() or plane.has("sight") else VIEWS


## On to the next weapon: missiles, then each kind of bomb that is left.
func next_arm(way: int) -> void:
	var all := ["missile"] if (view != "sight" and (int(plane.rack) > 0 or kit.first_arm() == "GUNS")) or bombs == 0 else []       # (through the bomb sight there are only bombs)
	for k: String in load_now:
		if int(load_now[k]) > 0:
			all.append(k)
	var at := all.find(kind if arm == "bomb" else "missile")
	if at < 0:                                        # the kind in hand has just run out: on to the first (or last) that is left
		at = 0
	var to: String = all[posmod(at + way, all.size())]
	arm = "missile" if to == "missile" else "bomb"
	if arm == "bomb":
		kind = to
	Snd.play("tick", -6.0)
	feed.erase(arm_line)                              # one line for this, however often it is pressed
	say_feed(kit.first_arm() if arm == "missile" else "%s  %d" % [Bomb.KINDS[kind].name, load_now[kind]], Pix.PAPER if arm == "missile" else Bomb.KINDS[kind].col)
	arm_line = feed.back()


func drop(f: Foe) -> void:
	foes.erase(f)
	falling.erase(f)
	f.gone = true
	if mark == f:
		mark = null
	f.queue_free()


## Something heavy comes down here: whoever stands under it.
func crush(at: Vector3, wide: float) -> void:
	for f in foes.duplicate():
		if f.kind == "bot" and f.alive() and Vector2(f.position.x - at.x, f.position.z - at.z).length() < wide + 2.0:
			call("harm", f, 500.0, at)


func bang(at: Vector3, big: float) -> void:
	Snd.at("boom%d" % randi_range(1, 3), at, cam, linear_to_db(big))
	var d := at.distance_to(cam.position)
	if big >= 1.25:
		war.ring(at, minf(big, 3.0) / 1.5)
	shake = maxf(shake, clampf(1.0 - d / 420.0, 0.0, 1.0) * 0.8 * big)


func heal(n: float) -> void:
	if state == "fly" and hull < plane.hull:
		hull = minf(hull + n * float(plane.hull) / 100.0, plane.hull)
		player.soot(clampf(1.0 - hull / float(plane.hull), 0.0, 1.0) * 0.8)
		wounds.patch(n / 100.0)
		say_feed("HULL +%d" % int(n), Pix.GREEN)


func say(id: String) -> void:
	if radio.size() < 4:
		radio.append(id)


func say_feed(t: String, c: Color) -> void:
	feed.append([t, c, 0.0])
	if feed.size() > 5:
		feed.pop_front()


func _talk(dt: float) -> void:
	quiet_t -= dt
	if not saying.is_empty():
		said_t += dt
		if said_t > saying.long + 0.45:
			saying = {}
			Snd.play("click", -12.0, 0.8)
	elif not radio.is_empty():
		var id: String = radio.pop_front()
		var l: Array = Sorties.LINES[id]
		Snd.play("click", -10.0)
		saying = {"who": l[0], "text": l[1], "long": Snd.voice(id, l[1])}
		said_t = 0.0
		quiet_t = 16.0


## High enough to clear whatever lies on the first stretch of the way from here to there.
func _clear_of(from: Vector3, to: Vector3, room: float) -> float:
	var on := ((to - from) * Vector3(1, 0, 1)).normalized()
	var top := World.solid_y(from.x, from.z)
	for i in 14:
		var q := from + on * i * 60.0
		top = maxf(top, maxf(World.solid_y(q.x, q.z), town.roof_at(q.x, q.z, 12.0) if town else 0.0))
	return maxf(top, 0.0) + room


## One of our missiles leaves, for whatever is locked.
func missile_away() -> void:
	if kit.release():
		return
	if rack < 1.0:
		Snd.play("empty", -8.0)
		return
	if player.rotor:                                  # (its gunner guides one after the other)
		if clock >= launched and clock < launched + 0.9:
			return
		launched = clock
	used["missile"] = true
	rack -= 1.0
	var m := Missile.new()
	m.position = player.position + player.body.global_basis.orthonormalized() * Vector3(4.0 * (1 if int(rack) % 2 else -1), -1.4, 0)
	m.vel = player.ahead() * player.speed
	m.speed = player.speed + 40.0
	m.top = maxf(430.0, player.speed + 170.0)
	m.turn = 2.7
	m.punch = plane.get("punch", 0.0)
	if player.rotor:                                  # from a standing start: it leaves the way he looks, and has to get up to speed
		m.vel = player.vel + sight_dir() * 60.0
		m.speed = 70.0
		m.life = 9.0
	if lock >= 1.0 and is_instance_valid(mark):
		m.target = mark
		if m.punch > 0.0 and mark.kind in ["air", "path", "drone"]:      # (made for tanks: a jet that turns gets away from it)
			m.turn = 1.35
	add_child(m)
	rockets.append(m)
	strike.sent(m, m.target as Foe, Vector3.INF)
	player.doors_t = 1.3                              # (if it has a bay, they come out of it)
	veil.noise(1.6)
	Snd.play("missile", -3.0)


# ---------------------------------------------------------------- what he sees of his own plane

## From the seat we see our own wings and tail, but not the part of the jet we are sitting in.
func _see_from_inside(on: bool) -> void:
	player.body.visible = not (view == "sight" and view_t > 0.6 and state == "fly" and not player.wheels and not strike.watching) and not seats.hides_plane() and not spy.on
	var e: Vector3 = plane.eye if not seats.at in ["rear", "back"] else plane[seats.at + "_seat"]
	var room: Vector3 = plane.get("cut", Vector3(0.62, 1.25, 0.95)) if seats.at != "back" else Vector3(0.75, 0.75, 0.75)      # (his glass dome, not the wing it stands on)
	for m in player.mats:
		m.set_shader_parameter("cut", Vector4(e.x, e.y, e.z, 1.0 if on else 0.0))
		m.set_shader_parameter("cut_size", room)
		m.set_shader_parameter("shade", sun_here)
		if m.next_pass:
			(m.next_pass as ShaderMaterial).set_shader_parameter("cut", Vector4(0, 0, 0, 1.0 if on else 0.0))


## How far the bomb sight's eyepiece is open: 0 = we are not looking through it.
func scoped() -> float:
	if state != "fly" or view != "sight" or player.wheels or strike.watching or seats.gunning():
		return 0.0
	return smoothstep(0.55, 1.0, view_t)


## How far the cockpit has come up around us: 0 outside, 1 seated.
func seated() -> float:
	if state != "fly" or strike.watching or seats.gunning() or spy.on:
		return 0.0
	var k := smoothstep(0.55, 1.0, view_t)
	if view == "cockpit":
		return k
	return 1.0 - smoothstep(0.0, 0.35, view_t) if view_was == "cockpit" else 0.0


## (Counted from the seat: in a long plane that is far from its middle.)
func inside() -> bool:
	return state == "fly" and (cam.position.distance_to(player.position + player.pose() * (plane.eye as Vector3) * float(plane.size)) < 7.0 or seats.at == "back" and seats.since > 0.2)


func _shadow() -> void:
	shade.visible = player.visible and not kit.deep() and player.position.y - World.floor_y(player.position.x, player.position.z) < 260.0 and not sun_cam.covers(player.position)
	if not shade.visible:
		return
	var s := world.sun()
	var p := player.position
	var y := World.floor_y(p.x, p.z)
	for i in 3:
		var at := p - s * (p.y - y) / maxf(s.y, 0.55)
		y = World.floor_y(at.x, at.z)
	shade.global_transform = player.body.global_transform
	for q: Array in shade_parts:
		(q[0] as Node3D).transform = (q[1] as Node3D).transform
	var wet := y <= 0.05
	(shade.material_override as ShaderMaterial).set_shader_parameter("ground", y + (0.8 if wet else 3.0))
	var dark := Vector3(0.04, 0.16, 0.42) if wet else Vector3(0.10, 0.24, 0.10)
	(shade.material_override as ShaderMaterial).set_shader_parameter("ink", dark * (0.45 if world.day == "night" else 1.0))
