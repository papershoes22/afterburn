class_name Flagship
extends Node3D
## GREAT AUK, the last battleship: three turrets with three barrels each, ten smaller guns, light flak, and whoever is told to run her. The left stick steers her
## from every seat. The seats (seats.at = "ship"; the same button goes round): "guns" = the director high up on the tower, "flak" = the flak director,
## "bridge" = outside, the whole ship before one's eyes. What nobody sits at, its own crews work, less well. Where she is hit decides what breaks. The
## battle round her: sea_fight.gd. What she looks like: hulk.gd. Everything on the panel: ship_panel.gd. The jump jet on her stern: deck_jet.gd.

const SEATS: Array[String] = ["guns", "flak", "bridge"]
const TITLES := {"guns": "MAIN BATTERY", "flak": "FLAK DIRECTOR", "bridge": "THE BRIDGE"}
const EYE := Vector3(0, 49.5, -38.5)      # the director's, on top of the tower
const TOP := 18.5                 # m/s
const TURN := 0.066               # rad/s at full speed with the rudder hard over
const LOAD_S := 11.0              # seconds until a barrel is ready again
const TRAIN := 0.30               # rad/s a turret turns
const HIT := 165.0                # what one of her big shells does
const CREW := 1.90                # how much longer her crews take without him, and how much wider they shoot
const FIVE_REACH := 2100.0
const QUAD_REACH := 1150.0
const SMOKES := 3
const PARTY: Array[String] = ["auto", "fires", "pumps", "guns"]
const PLACES: Array[String] = ["BOW", "MIDSHIPS", "STERN"]

var g: Game
var sea: SeaFight
var jet: DeckJet
var on := false                   # is she part of this mission?
var away := false                 # he has taken the jump jet, and she looks after herself
var foe: Foe                      # her hull, for whoever shoots at her
var hulk: Hulk
var seat := "bridge"
var seat_i := 2
# ---- the helm
var head := 0.0                   # her course (radians, like a rotation about up)
var fast := 0.0
var lever := 2                    # the telegraph: 0 astern, 1 stop, 2 half, 3 full
var rudder := 0.0
var idle := 0.0                   # how long nobody has touched the wheel
var keeps := true                 # ... then the helmsman brings her back to the convoy
var heel := 0.0
var kicked := 0.0
var shoal := 0.0                  # she touches the ground
# ---- the director
var yaw := 0.0
var pitch := 0.0
var orbit := Vector2(0.5, 0.22)
var far := 285.0
var mark: Foe                     # the ship he aims at, or that he has picked for the crews
var picked := false
var fix := 0.0                    # how well the range is known, and what the sums are off by until then
var bias := 0.06
var was := Vector3.ZERO
var loads := [[0.0, 0.0, 0.0], [0.0, 0.0, 0.0], [0.0, 0.0, 0.0]]      # seconds until each barrel is loaded
var set_up := [false, false, false]       # turret i points where it should
var queue: Array = []             # barrels about to fire: [seconds, turret, barrel]
var eye: ShellCam                 # the camera that goes with a shell, and the man who calls out where it fell (shell_cam.gd)
var power := 5.0                  # what the glass does now, on its way to the step he has chosen
var hold_fire := false            # the trigger has moved that camera: it has to be let go first
var saw_t := 0.0
static var steps := {"guns": 1, "flak": 0}
var volley := 0                   # so many barrels in this salvo
# ---- the small guns
var heat := 0.0
var jammed := false
var gap_t := 0.0
var five_t := [0.0, 0.0]
var quad_t := [0.0, 0.0]
var next_five := 0
var puffs: Array = []             # flak shells: [place, speed, seconds left]
var stars: Array = []             # star shells: [place, seconds until it bursts, seconds it burns]
var star_t := 6.0
# ---- what is broken
var hull := 100.0
var fire := [0.0, 0.0, 0.0]       # bow, midships, stern: how much burns ...
var water := [0.0, 0.0, 0.0]      # ... and how much sea is inside
var lean := 0.0                   # the side it came in on
var out := [0.0, 0.0, 0.0]        # turrets that can't fire, seconds
var rudder_out := 0.0
var engine_out := 0.0
var party := 0                    # what the men with the hoses do first
var smokes := SMOKES
var smoke_left := 0.0
var smoke_t := 0.0
var foam := 0.0
var sinking := -1.0
var alarm_t := 0.0
var hits := 0
var salvos := 0
var shells := 0                   # so many of the big ones he has fired himself


func _init(game: Game) -> void:
	g = game
	sea = SeaFight.new(game)
	add_child(sea)
	eye = ShellCam.new(game, self)
	jet = DeckJet.new(game)


func has() -> bool:
	return on or g.plane.has("ship")


## He is aboard, at one of her posts (and not in the air).
func aboard() -> bool:
	return on and not away


func afloat() -> bool:
	return on and is_instance_valid(foe) and sinking < 0.0


# ---- what the shell camera asks

func sits() -> bool:
	return aboard()


## How hard its shells are pulled down.
func falls() -> float:
	return SeaFight.FALL


func nothing_flies() -> bool:
	return seat == "flak"


## How far the big guns are loaded, the slowest of those that could fire.
func loaded_share() -> float:
	var most := 0.0
	for i in 3:
		if float(out[i]) <= 0.0:
			for t: float in loads[i]:
				most = maxf(most, t)
	return clampf(1.0 - most / LOAD_S, 0.0, 1.0)


## Its glass: while he zooms, up and down (or the wheel) change how near it brings everything. (As at the guns of an island: post.gd.)
const POWER := {"guns": [5.0, 10.0, 16.0], "flak": [2.15, 4.0]}


func _glass(dt: float) -> void:
	if not POWER.has(seat):
		return
	var all: Array = POWER[seat]
	var way := int(signf(float(g.pad.wheel)))
	if g.pad.zoom:
		way -= int(g.pad.flaps)
		g.pad.flaps = 0
	g.pad.wheel = 0.0
	if way != 0 and g.pad.zoom:
		var to := clampi(int(steps[seat]) + way, 0, all.size() - 1)
		Snd.play("tick" if to != int(steps[seat]) else "empty", -8.0, 1.2)
		steps[seat] = to
	var want: float = all[int(steps[seat])]
	power = lerpf(power, want, 1.0 - exp(-10.0 * dt)) if g.aim.zoom > 0.0 else want


func steady() -> float:
	return minf(float(POWER[seat][0]) / power, 1.0) if POWER.has(seat) else 1.0


func jolt() -> float:
	return 1.0 if not aboard() or eye.on else lerpf(1.0, steady() * 0.6, g.aim.zoom)


func clear() -> float:
	if not aboard() or eye.on or not POWER.has(seat):
		return 1.0
	return 1.0 + g.aim.zoom * 0.30 * (int(steps[seat]) + 1) * (1.0 if not g.veil.dim() else 0.4 * g.veil.murk)


# ---------------------------------------------------------------- the steps of a mission

func step(s: Dictionary) -> bool:
	match s.s:
		"begin": _begin(s)
		"help": sea.offer_help()
		"chosen": return sea.card.is_empty()
		"through":
			g.goal_of = ""
			if not sea.over() or g.state != "fly":
				return false
			if not sea.won():
				g.lose("a51")
				return false
			return true
		"last":                                       # what is said at the end
			g.say("a34" if sea.last_word == "sunk" else ("a33" if sea.big else "i53"))
			if aboard():                              # outside, with the transports behind her
				sit(2)
				orbit = Vector2(0.75, 0.10)
			_salute()
	return true


func _begin(s: Dictionary) -> void:
	on = true
	var isle: bool = g.data.has("isle")
	var way := Vector3.RIGHT.rotated(Vector3.UP, -deg_to_rad(float(SeaFight.LANES[g.data.sea].dir)))
	# whoever flew here has become the captain: his plane is the jump jet on the stern
	var old := g.player
	g.plane = Planes.find("kingfisher")
	g.player = g._new_jet()
	old.queue_free()
	g.dress_shade()
	g.shade.visible = false
	g._like_new()
	g.player.visible = false
	foe = g.spawn("auk", Vector3.ZERO, way)
	foe.side = 0
	foe.mode = "led"
	hulk = Hulk.new("auk", false)
	foe.body.add_child(hulk)
	foe.mats.append_array(hulk.mats)
	away = false
	jet.reset()
	jet.park(hulk)
	sea.begin(g.data.sea, int(s.get("ships", 5)), s.get("deck", SeaFight.plan.get("deck", ["skimmers", "boats", "destroyers", "divers", "cruiser"])), g.data.skill)
	hull = 100.0 * float(g.data.isle.run.get("auk", 1.0)) if isle else 100.0
	head = atan2(-way.x, -way.z)
	fast = SeaFight.PACE
	foe.position = sea.from + _station()
	yaw = head
	g.seats.at = "ship"
	g.seats.since = 0.0
	sit(2)
	_put()
	g.ferry = null


## Where she belongs when nobody says otherwise: beside the transports, so that he has them before his eyes.
func _station() -> Vector3:
	return sea.course * -260.0 + sea.course.cross(Vector3.UP) * 380.0


func sit(i: int) -> void:
	seat_i = posmod(i, SEATS.size())
	seat = SEATS[seat_i]
	g.seats.since = 0.0
	g.cut = 0.6
	if seat == "guns" and is_instance_valid(mark) and mark.alive():
		var to := mark.position - eye_at()
		yaw = atan2(-to.x, -to.z)
		pitch = clampf(to.normalized().y, -0.3, 0.1)
	elif seat == "guns":
		pitch = -0.02
	elif seat == "flak":
		pitch = 0.16
	g.say_feed(TITLES[seat], Pix.PAPER)
	Snd.play("whoosh", -12.0, 1.2)


## In the hangar: she lies in the waters he is looking at, in the weather of today.
func pose() -> void:
	var l: Dictionary = SeaFight.LANES[SeaFight.plan.lane]
	var p := g.player
	p.body.add_child(Hulk.new("auk", false))
	p.speed = 0.0
	p.vel = Vector3.ZERO
	p.position = Vector3((l.mid as Vector2).x, 0, (l.mid as Vector2).y)
	p.face(Vector3.RIGHT.rotated(Vector3.UP, -deg_to_rad(float(l.dir))))
	p.show_body(0.0, g.fx.now)
	g.world.set_day(SeaFight.plan.sky[0])
	g.vapor.visible = false


# ---------------------------------------------------------------- what game.gd asks

## Is it her he moves right now, or the crane that has his jet? Then nobody flies.
func flies(dt: float) -> bool:
	if aboard():
		work(dt)
		return true
	if away and jet.moves(dt):
		g.veil.tick(dt)
		return true
	return false


## Won or lost while he is aboard: everybody watches for a while (she goes down slowly), then come the results.
func ended(dt: float) -> bool:
	if not aboard():
		return false
	var secs := 11.0 if sinking >= 0.0 else (9.0 if g.state == "won" else 6.0)
	if g.state in ["won", "lost"] and g.state_t > secs and g.state_t - dt <= secs:
		g.over.emit(g.result(g.state == "won" or g.data.has("isle") and g.beach.reached()))
	return true


## Somebody shoots at him: that is, at her.
func struck(dmg: float) -> bool:
	if aboard():
		hit(dmg * 0.02, g.player.position, "bullet")
	return aboard()


# ---------------------------------------------------------------- every frame

func basis_of() -> Basis:
	return Basis(Vector3.UP, head)


func ahead() -> Vector3:
	return -basis_of().z


func eye_at() -> Vector3:
	return foe.position + foe.att * EYE


func dir() -> Vector3:
	return -(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)).z


## He is at one of her posts: his hands. (Game._fly calls this instead of flying.)
func work(dt: float) -> void:
	g.veil.tick(dt)
	if g.pad.seat:
		g.pad.seat = false
		g.used["shipseat"] = true
		sit(seat_i + 1)
	var s: Vector2 = g.pad.steer
	var up := s.y * (-1.0 if Snd.opt.invert else 1.0)
	g.aim.zoom = move_toward(g.aim.zoom, 1.0 if g.pad.zoom else 0.0, dt * 5.0)
	var looks := eye.hold(dt)                         # his hands are on the shell's camera now: nobody fires, and the wheel stays as it is
	if looks:
		g.pad.fire = false
		g.pad.rocket = false
	else:
		hold_fire = hold_fire and g.pad.fire
		if hold_fire:
			g.pad.fire = false
		_glass(dt)
	_helm(dt, s.x if not looks else 0.0, up if not looks else 0.0)
	var d: Vector2 = g.seats._turn(dt, Vector2(1.25, 0.85), lerpf(1.0, 0.30 * steady(), g.aim.zoom)) if not looks else Vector2.ZERO
	if seat == "bridge":
		orbit.x = wrapf(orbit.x - d.x * 1.4, -PI, PI)
		orbit.y = clampf(orbit.y - d.y * 1.2, 0.04, 1.25)
	else:
		yaw = wrapf(yaw - d.x, -PI, PI)
		pitch = clampf(pitch + d.y, -0.38 if seat == "guns" else -0.30, 0.30 if seat == "guns" else 1.35)
	_orders()
	if away:                                          # (he has just walked over to the jet)
		return
	match seat:
		"guns":
			_find_mark()
			_lay_guns(dt, true)
			if g.pad.fire:
				salvo(true)
			elif g.pad.rocket:
				one()
		"flak": _flak(dt)
		"bridge":
			if g.pad.fire and is_instance_valid(mark):
				salvo(false)
	g.player.position = foe.position + Vector3.UP * 34.0
	g.player.vel = foe.vel
	g.player.frame = basis_of()
	g.player.att = g.player.frame


## What the d-pad says, at every post: a choice that is open, or one of four orders.
func _orders() -> void:
	var left: bool = g.pad.swap_back
	var right: bool = g.pad.swap
	var way := int(g.pad.flaps)
	g.pad.swap = false
	g.pad.swap_back = false
	g.pad.flaps = 0
	if g.pad.next:
		g.pad.next = false
		_pick_next()
	if not sea.card.is_empty() and (left or right):
		sea.choose(left)
		g.used["shipcard"] = true
		return
	if left:
		sea.turn_away()
		g.used["shipturn"] = true
	elif right:
		jet.launch()
	if way < 0:
		_smoke()
	elif way > 0:
		party = (party + 1) % PARTY.size()
		g.say_feed("DAMAGE PARTY: %s" % {"auto": "WHERE IT IS WORST", "fires": "FIRES FIRST", "pumps": "PUMPS FIRST", "guns": "GUNS FIRST"}[PARTY[party]], Pix.BLUE)
		Snd.play("tick", -6.0)
		g.used["shipparty"] = true


func _smoke() -> void:
	if smokes <= 0:
		g.say_feed("NO SMOKE LEFT", Pix.DIM)
		Snd.play("empty", -8.0)
		return
	if smoke_left > 0.0:
		return
	smokes -= 1
	smoke_left = 15.0
	g.used["shipsmoke"] = true
	g.say_feed("MAKING SMOKE", Pix.BLUE)
	Snd.play("whoosh", -4.0, 0.6)


func _helm(dt: float, turn: float, up: float) -> void:
	if absf(turn) > 0.12 or absf(up) > 0.5:
		idle = 0.0
		if absf(turn) > 0.12:
			keeps = false
		g.used["shiphelm"] = true
	idle += dt
	if idle > 22.0 and not keeps and sea.danger().is_empty():
		keeps = true
		lever = maxi(lever, 2)
		g.say_feed("THE HELMSMAN KEEPS STATION", Pix.DIM)
	if absf(up) > 0.55 and shoal_t <= 0.0:
		shoal_t = 0.42
		var to := clampi(lever + int(signf(up)), 0, 3)
		if to != lever:
			lever = to
			keeps = false
			Snd.play("bell", -8.0)
			g.say_feed(["ASTERN", "STOP", "HALF AHEAD", "FULL AHEAD"][lever], Pix.PAPER)
	elif absf(up) < 0.3:
		shoal_t = 0.0
	shoal_t -= dt
	rudder = move_toward(rudder, clampf(-turn, -1.0, 1.0) if not keeps else rudder, dt * 1.1)


var shoal_t := 0.0


## The helmsman, when nobody else steers.
func _keep_station(dt: float) -> void:
	var at := sea.heart + _station()
	var off := at - foe.position
	off.y = 0.0
	var to := (sea.course * 420.0 + off).normalized()
	var a := ahead().signed_angle_to(to, Vector3.UP)
	rudder = move_toward(rudder, clampf(a * 2.6, -1.0, 1.0), dt * 1.1)
	lever = 3 if off.dot(sea.course) > 60.0 else 2


func tick(dt: float) -> void:
	if not on:
		return
	sea.tick(dt)
	if not is_instance_valid(foe):
		return
	jet.tick(dt)
	if sinking >= 0.0:
		_go_under(dt)
		return
	if keeps or not aboard():
		_keep_station(dt)
	_move(dt)
	_crews(dt)
	_repairs(dt)
	_puffs(dt)
	_stars(dt)
	_put()
	hulk.tick(dt, g.fx.now)
	if g.state == "won":
		orbit.x = wrapf(orbit.x + dt * 0.09, -PI, PI)
	hulk.dish.visible = not (aboard() and seat == "guns")      # (it would turn right before his eyes)
	eye.tick(dt)
	alarm_t -= dt
	if alarm_t <= 0.0 and aboard():
		var d := sea.danger()
		alarm_t = 0.5
		if not d.is_empty() and d[1] < 26.0:          # a torpedo is coming for her
			alarm_t = 14.0
			Snd.play("klaxon", -9.0)
	_teach()


func _move(dt: float) -> void:
	var flooded: float = water[0] + water[1] + water[2]
	var most := TOP * clampf(1.0 - flooded * 0.28, 0.35, 1.0) * (0.45 if engine_out > 0.0 else 1.0)
	var want: float = [-0.28, 0.0, 0.80, 1.0][lever] * most
	if keeps or not aboard():
		want = clampf(sea.pace + clampf((sea.heart + _station() - foe.position).dot(sea.course) * 0.02, -4.0, 4.0), 5.0, most)
	fast = move_toward(fast, want, dt * (0.75 if want > fast else 0.95))
	var stuck := false
	for d: float in [150.0, 250.0]:
		var q := foe.position + ahead() * d
		stuck = stuck or World.land(q.x, q.z) > -7.0
	if stuck:
		fast = move_toward(fast, -2.5, dt * 7.0)
		if shoal <= 0.0:
			g.say_feed("SHALLOW WATER AHEAD", Pix.RED)
		shoal = 3.0
	shoal -= dt
	var r := rudder if rudder_out <= 0.0 else 0.55 * signf(sin(g.clock * 0.05) + 0.2)
	head = wrapf(head + r * TURN * clampf(fast / 13.0, -0.4, 1.12) * dt, -PI, PI)
	foe.vel = ahead() * fast
	foe.position += foe.vel * dt
	kicked = move_toward(kicked, 0.0, dt * 0.035)
	heel = lerpf(heel, r * fast * 0.0034 + kicked + lean * minf(flooded, 2.4) * 0.085, 1.0 - exp(-0.8 * dt))
	foam -= dt
	if foam <= 0.0:
		foam = 0.11
		var b := basis_of()
		g.fx.puff(foe.position + b.z * 138.0 + Vector3.UP * 0.8, b.x * randf_range(-6, 6), 8.0, 24.0, 4.2, Color(0.92, 0.97, 1.0), 4, 0.0, 0.7)
		if fast > 5.0:
			for e: float in [-1.0, 1.0]:
				g.fx.puff(foe.position - b.z * 122.0 + b.x * e * 4.0 + Vector3.UP * 1.2, b.x * e * fast * 0.8 + Vector3.UP * fast * 0.42, 2.6, 9.5, 1.7, Color(0.95, 0.99, 1.0), 4, -6.0, 0.9)
				g.fx.puff(foe.position - b.z * randf_range(-90, 90) + b.x * e * 18.0 + Vector3.UP * 0.6, b.x * e * 3.0, 3.0, 8.0, 1.8, Color(0.92, 0.97, 1.0), 4, 0.0, 0.8)
		if randf() < 0.5:
			for q: Vector3 in [Vector3(0, 33, -11), Vector3(0, 32, 17)]:
				g.fx.puff(foe.position + foe.att * q, Vector3(1.6, 5.0, 1.0) - foe.vel * 0.2, 3.0, 11.0, 3.6, Color(0.34, 0.33, 0.35, 0.8), 0, 3.0, 0.4)
	if smoke_left > 0.0:
		smoke_left -= dt
		smoke_t -= dt
		if smoke_t <= 0.0:
			smoke_t = 2.2
			sea.lay(foe.position + basis_of().z * 90.0 + basis_of().x * randf_range(-20, 20))
		if fmod(smoke_left, 0.14) < dt:
			for q: Vector3 in [Vector3(0, 33, -11), Vector3(0, 32, 17), Vector3(0, 10, 134)]:
				g.fx.puff(foe.position + foe.att * q, Vector3(1.6, 4.0, 1.0) + Fx.anywhere() * 3.0, 6.0, 30.0, 6.0, Color(0.88, 0.89, 0.92), 0, 2.0, 0.4)


func _put() -> void:
	foe.frame = basis_of()
	var trim: float = (water[0] - water[2]) * -0.012
	foe.att = foe.frame * Basis(Vector3.BACK, heel + sin(g.fx.now * 0.42) * 0.007) * Basis(Vector3.RIGHT, trim + sin(g.fx.now * 0.31) * 0.003)
	foe.position.y = sin(g.fx.now * 0.31) * 0.35 - (water[0] + water[1] + water[2]) * 0.55
	foe.speed = fast


# ---------------------------------------------------------------- the big guns

## The ship under his sight; or none, then he shoots at a place.
func _find_mark() -> void:
	var from := eye_at()
	var close := deg_to_rad(lerpf(5.0, 2.2 * steady(), g.aim.zoom))
	var best: Foe = null
	for f in g.foes:
		if f.side == 1 and f.alive() and f.kind == "sea" and not f.shut:
			var to := lead_to(f) - from
			var a := minf(dir().angle_to(to), dir().angle_to(f.position - from))
			if a < close and to.length() < 5500.0:
				close = a
				best = f
	if best and best != mark:
		_new_mark(best)
	elif best == null and not picked:
		mark = null


func _new_mark(f: Foe) -> void:
	mark = f
	fix = 0.0 if not f.has_meta("fix") else float(f.get_meta("fix")) * 0.7
	bias = randf_range(0.05, 0.10) * [-1.0, 1.0].pick_random()
	was = f.ahead()


func _pick_next() -> void:
	var all: Array = g.foes.filter(func(f: Foe) -> bool: return f.side == 1 and f.alive() and f.kind == "sea" and not f.shut)
	if all.is_empty():
		Snd.play("empty", -8.0)
		return
	all.sort_custom(func(a: Foe, b: Foe) -> bool: return a.position.distance_squared_to(foe.position) < b.position.distance_squared_to(foe.position))
	var i := all.find(mark)
	_new_mark(all[(i + 1) % all.size()])
	picked = true
	if seat == "guns":
		var to := mark.position - eye_at()
		yaw = atan2(-to.x, -to.z)
		pitch = clampf(to.normalized().y, -0.3, 0.1)
	g.used["shippick"] = true
	star_t = minf(star_t, 0.5)
	g.say_feed("TARGET: %s" % mark.t.title, Pix.GOLD)
	Snd.play("locked", -8.0)


## Where a ship will be when a big shell gets there.
func lead_to(f: Foe) -> Vector3:
	return f.position + f.vel * SeaFight.secs_to(foe.position.distance_to(f.position)) + Vector3.UP * 7.0


## Does anything hide it from us? (Radar sees through smoke and night. If it is gone, nothing does.)
func blind_to(f: Foe) -> bool:
	return sea.hidden(foe.position, f.position) and out_radar > 0.0


var out_radar := 0.0


## Turns the turrets to where the director looks, and works on the range. mine: he does it himself.
func _lay_guns(dt: float, mine: bool) -> void:
	var at := _aim_place(mine)
	if is_instance_valid(mark) and mark.alive():
		var quick := (0.045 if mine else 0.026) * (2.0 if sea.help == "spotter" else 1.0) * (0.45 if blind_to(mark) else 1.0) * (1.35 if not stars.is_empty() else 1.0) * (0.55 if absf(rudder) > 0.5 else 1.0)
		fix = minf(fix + quick * dt, 1.0)
		mark.set_meta("fix", fix)
		if absf(mark.ahead().signed_angle_to(was, Vector3.UP)) > 0.30:
			was = mark.ahead()
			fix *= 0.6
	var b := foe.att.inverse()
	for i in 3:
		out[i] = maxf(float(out[i]) - dt * (2.4 if PARTY[party] == "guns" else 1.0) * (2.0 if sea.help == "divers" else 1.0), 0.0)
		var from := hulk.turrets[i].global_position + foe.att.y * 2.5
		var way := b * SeaFight.shot_at(from, at)
		var face := atan2(way.x, -way.z)
		var lift := clampf(asin(clampf(way.y, -1.0, 1.0)), -0.03, 0.7)
		var can := hulk.bears(i, face) and float(out[i]) <= 0.0
		var rest: float = hulk.k.big[i][1]
		var goes := face if can else rest
		if i < 2:                                     # (they go round over the bow, never through their own tower)
			hulk.train(i, move_toward(hulk.faces[i], goes, TRAIN * dt), move_toward(hulk.lifts[i], lift if can else 0.02, 0.22 * dt))
		else:
			hulk.train(i, PI + move_toward(angle_difference(PI, hulk.faces[i]), angle_difference(PI, goes), TRAIN * dt), move_toward(hulk.lifts[i], lift if can else 0.02, 0.22 * dt))
		set_up[i] = can and absf(angle_difference(hulk.faces[i], face)) < 0.02 and absf(hulk.lifts[i] - lift) < 0.02
		for k in 3:
			if float(loads[i][k]) > 0.0:
				loads[i][k] = float(loads[i][k]) - dt * (1.0 if mine or not aboard() else 1.0) / (1.0 if mine else CREW) * (1.25 if sea.help == "powder" else 1.0)
				if float(loads[i][k]) <= 0.0 and mine and k == 2:
					Snd.play("loaded", -8.0)
	for i in range(queue.size() - 1, -1, -1):
		queue[i][0] -= dt
		if float(queue[i][0]) <= 0.0:
			_shoot(queue[i][1], queue[i][2], at, mine)
			queue.remove_at(i)


## Where the shells should come down. He aims ahead of a ship himself; the distance comes from below, from men with sliding rules, and is wrong at first.
func _aim_place(mine: bool) -> Vector3:
	var from := eye_at()
	if is_instance_valid(mark) and mark.alive():
		var to := lead_to(mark)
		if not mine:
			return to
		var dist := Vector2(to.x - from.x, to.z - from.z).length()
		var d := dir()
		var flat := Vector3(d.x, 0, d.z).normalized()
		if d.angle_to(to - from) < 0.16 or d.angle_to(mark.position - from) < 0.16:
			return Vector3(from.x + flat.x * dist, 6.0, from.z + flat.z * dist)
	var d := dir()
	var far_off := clampf(from.y / maxf(-d.y, 0.008), 500.0, 6200.0)
	var flat := Vector3(d.x, 0, d.z).normalized()
	far_off = minf(far_off, 5300.0)                   # (further they don't reach)
	return Vector3(from.x + flat.x * far_off, 0.0, from.z + flat.z * far_off)


## Everything that points there and is loaded. Returns how many barrels.
func salvo(mine: bool) -> int:
	var n := 0
	for i in 3:
		if not set_up[i]:
			continue
		for k in 3:
			if float(loads[i][k]) <= 0.0 and not queue.any(func(q: Array) -> bool: return q[1] == i and q[2] == k):
				queue.append([0.02 + n * randf_range(0.03, 0.055), i, k])
				loads[i][k] = LOAD_S * randf_range(0.97, 1.06)
				n += 1
	if n > 0:
		salvos += 1
		g.used["shipfire"] = true
		volley = n
		_thunder(n, mine)
	return n


## One barrel, to see where it falls.
func one() -> bool:
	for i in 3:
		if set_up[i]:
			for k in 3:
				if float(loads[i][k]) <= 0.0:
					queue.append([0.0, i, k])
					loads[i][k] = LOAD_S
					volley = 1
					g.used["shipone"] = true
					_thunder(1, true)
					return true
	Snd.play("empty", -10.0)
	return false


## What nine sixteen-inch guns do to everybody who stands near them.
func _thunder(n: int, mine: bool) -> void:
	var big := clampf(n / 9.0, 0.15, 1.0)
	var b := basis_of()
	var to := dir() if mine else ((mark.position - foe.position).normalized() if is_instance_valid(mark) else b.x)
	var side := signf(to.dot(b.x))
	kicked += side * -0.035 * big
	g.shake = maxf(g.shake, 0.35 + 0.65 * big)
	Snd.play("gun16", 0.0 + 4.0 * big, lerpf(1.06, 0.92, big))
	Snd.rumble(1.0, 1.0, 0.25 + 0.4 * big)
	if n >= 5:                                        # a broadside: the sea beside her goes flat and white
		g.war.ring(foe.position + to * 60.0 + Vector3.UP * 10.0, 1.6)
		g.world.flash = maxf(g.world.flash, 0.22 if not g.veil.dark else 0.7)
		for i in 26:
			var p := foe.position + b.z * randf_range(-105.0, 105.0) + b.x * side * randf_range(20.0, 70.0)
			g.fx.puff(Vector3(p.x, 0.8, p.z), to * randf_range(20, 60) + Vector3.UP * randf_range(1, 7), 6.0, randf_range(16, 30), randf_range(0.8, 1.9), Color(0.95, 0.99, 1.0), 4, -3.0, 1.5)


func _shoot(i: int, k: int, at: Vector3, mine: bool) -> void:
	var from := hulk.mouth(i, k)
	var off := at - from
	off.y = 0.0
	var dist := off.length()
	var along := off.normalized()
	var loose := lerpf(1.6, 0.85, fix) * (1.0 if mine else CREW)
	var wrong := dist * bias * (1.0 - fix) if is_instance_valid(mark) else 0.0
	at += along * (wrong + randfn(0.0, dist * 0.0150 * loose)) + along.cross(Vector3.UP) * randfn(0.0, dist * 0.0055 * loose)
	var way := SeaFight.shot_at(from, at)
	var s := sea.fire(from, way * SeaFight.BIG_FAST, HIT, 0, SeaFight.DYES.auk)
	if mine and (k == 1 or volley == 1):              # (the camera goes with the middle barrel's)
		eye.sent(s)
	g.fired += 1
	shells += 1
	hulk.fired(i, k)
	var out_there := (hulk.turrets[i].global_basis * Vector3(0, 0, -1)).normalized().lerp(way, 0.6).normalized()
	g.fx.puff(from + out_there * 5.0, out_there * 40.0, 16.0, 34.0, 0.14, Color(1.0, 0.84, 0.56), 5)
	g.fx.puff(from + out_there * 14.0, out_there * 60.0, 11.0, 22.0, 0.30, Color.WHITE, 1)
	g.fx.light(from + out_there * 8.0, 260.0, 0.28)
	for n in 6:
		g.fx.puff(from + out_there * (6.0 + n * 5.0), out_there * randf_range(16, 58) + Fx.anywhere() * 8.0 + Vector3(1.6, 0, 1.0), 5.0 + n * 0.6, 24.0, randf_range(1.6, 4.2), Color(0.58, 0.50, 0.42).lerp(Color(0.40, 0.38, 0.38), randf()), 0, 1.5, 1.3)


## One of ours has hit her.
func saw_hit(s: Array, f: Foe, at: Vector3) -> void:
	hits += 1
	fix = minf(fix + 0.05, 1.0)
	bias *= 0.8
	eye.landed(s, at, f, true)
	saw_t = g.clock + 0.9                             # (nobody talks about the others of this salvo for a moment)


## One of ours has come down in the water: the spotter calls it, and the men with the sliding rules know more than before.
func saw_splash(s: Array, at: Vector3, near: bool) -> void:
	var was_said := [eye.call, eye.call_col, eye.call_t]
	eye.landed(s, at, null, near)
	if volley > 1 and g.clock < saw_t:
		eye.call = was_said[0]
		eye.call_col = was_said[1]
		eye.call_t = was_said[2]
	else:
		saw_t = g.clock + 0.35
	if is_instance_valid(mark) and mark.alive() and Vector2(at.x - mark.position.x, at.z - mark.position.z).length() < 900.0:
		fix = minf(fix + (0.16 if volley == 1 else 0.045), 1.0)      # (a single splash is easy to read)
		bias *= 0.55 if volley == 1 else 0.84


# ---------------------------------------------------------------- the small guns

## The flak director: all guns of the side he looks at do what he does.
func _flak(dt: float) -> void:
	heat = maxf(heat - dt * (0.34 if not g.pad.fire or jammed else 0.0), 0.0)
	if jammed and heat < 0.35:
		jammed = false
	if not g.pad.fire or jammed:
		return
	gap_t -= dt
	if gap_t > 0.0:
		return
	gap_t = 0.05
	g.used["shipflak"] = true
	heat += 0.0072
	if heat >= 1.0:
		heat = 1.0
		jammed = true
		Snd.play("jam", -4.0)
	var side := 0 if dir().dot(foe.att.x) > 0.0 else 1
	var at := g.cam.position + dir() * 1500.0         # (every gun stands somewhere else: they all point at the same place)
	var close := deg_to_rad(3.6)
	var it: Foe = null
	for f in g.foes:                                  # a little help, as for every other gunner
		if f.side == 1 and f.alive() and not f.shut and f.kind in ["air", "path", "drone", "sea"]:
			var to := g.lead_to(f)
			if to.length() < 2300.0 and dir().angle_to(to) < close:
				close = dir().angle_to(to)
				at = g.player.position + to
				it = f
	next_five += 1
	for k in 2:                                       # two of the four stands fire at a time, from both ends of the ship
		var q: Node3D = hulk.quads[((next_five + k * 2) % 4) * 2 + side]
		var from := q.global_position + Vector3.UP * 2.0
		var way := (at - from).normalized()
		q.global_basis = Basis.looking_at(way, foe.att.y)
		_tracer(from, way, 3.4, true)
		g.fx.puff(from + way * 5.0, foe.vel + way * 14.0, 1.6, 3.2, 0.06, Color(1.0, 0.86, 0.55), 5)
	if next_five % 5 == 0:                            # and in between the heavy ones, which burst by themselves near a plane
		var n: Node3D = hulk.fives[(next_five / 6 % 5) * 2 + side]
		var far_off := (it.position - foe.position).length() if it else 1500.0
		_heavy(n, (at - n.global_position - Vector3.UP * 2.2).normalized(), far_off)
	Snd.play("gun", -10.0, randf_range(0.60, 0.70))
	g.shake = maxf(g.shake, 0.10)


func _tracer(from: Vector3, way: Vector3, dmg: float, his: bool) -> void:
	var s := Shot.new()
	s.pos = from + way * 4.0
	s.vel = (way + Fx.anywhere() * (0.005 if his else 0.020)).normalized() * Stage.GUN_FAST
	s.life = 2.3 if his else 1.3
	s.dmg = dmg
	s.by = "flak"
	s.fat = 0.7
	s.tall = 12.0
	s.col = Color(1.0, 0.80, 0.42)
	s.counts = false                                  # (the accuracy is about the big guns)
	g.shots.append(s)


func _heavy(from: Node3D, way: Vector3, far_off: float) -> void:
	var at := from.global_position + Vector3.UP * 2.2
	from.global_basis = Basis.looking_at(way, foe.att.y)
	puffs.append([at + way * 7.0, way * 720.0, far_off / 720.0 * randf_range(0.96, 1.03)])
	g.fx.puff(at + way * 8.0, way * 20.0, 3.0, 6.0, 0.10, Color(1.0, 0.86, 0.6), 5)
	g.fx.puff(at + way * 9.0, way * 12.0, 2.0, 8.0, 0.9, Color(0.66, 0.63, 0.60), 0, 1.0, 1.4)
	Snd.at("flak", at, g.cam, 0.0)


func _puffs(dt: float) -> void:
	for i in range(puffs.size() - 1, -1, -1):
		var q: Array = puffs[i]
		var a: Vector3 = q[0]
		q[0] = a + (q[1] as Vector3) * dt
		q[2] -= dt
		var at: Vector3 = q[0]
		var near := false
		for f in g.foes:
			if f.side == 1 and f.alive() and f.kind in ["air", "path", "drone"] and f.position.distance_squared_to(at) < 700.0:
				near = true
		if q[2] > 0.0 and not near and at.y > 0.0:
			if fmod(float(q[2]), 0.05) < dt:
				g.fx.puff(at, Vector3.ZERO, 0.7, 0.8, 0.10, Color(1.0, 0.80, 0.50), 1)
			continue
		puffs.remove_at(i)
		if at.y <= 0.0:
			sea.column(at, 9.0, Color.WHITE)
			for f in g.foes.duplicate():
				if f.side == 1 and f.alive() and f.kind == "sea" and not f.shut and f.gap_to(Vector3(at.x, 0, at.z)) < 12.0:
					g.harm(f, 26.0, at, true)
			continue
		g.fx.puff(at, Vector3(1.6, 0.0, 1.0), 5.0, 17.0, 3.4, Color(0.13, 0.12, 0.14), 0, 1.0, 0.8)
		g.fx.puff(at + Fx.anywhere() * 5.0, Vector3(1.6, 0.0, 1.0), 4.0, 12.0, 2.6, Color(0.20, 0.18, 0.20), 0, 1.0, 0.8)
		g.fx.puff(at, Vector3.ZERO, 5.0, 10.0, 0.12, Color(1.0, 0.8, 0.5), 1)
		for f in g.foes.duplicate():
			if f.side == 1 and f.alive() and f.kind in ["air", "path", "drone"]:
				var d: float = f.position.distance_to(at)
				if d < 40.0:
					g.harm(f, 30.0 * (1.0 - d / 60.0), at, true)


## At night one of the smaller guns keeps a star shell burning over the ship they are after: a light on a parachute, and suddenly she is there.
func _stars(dt: float) -> void:
	star_t -= dt
	if star_t <= 0.0 and g.veil.dark and is_instance_valid(mark) and mark.alive() and mark.position.distance_to(foe.position) < 5600.0:
		star_t = 21.0
		var off := mark.position - foe.position
		var n: Node3D = hulk.fives[(randi() % 5) * 2 + (0 if off.dot(foe.att.x) > 0.0 else 1)]
		var at := n.global_position + Vector3.UP * 3.0
		var way := (off.normalized() + Vector3.UP * 0.5).normalized()
		n.global_basis = Basis.looking_at(way, foe.att.y)
		g.fx.puff(at + way * 7.0, way * 20.0, 4.0, 9.0, 0.12, Color(1.0, 0.86, 0.6), 5)
		Snd.at("flak", at, g.cam, 2.0)
		stars.append([mark.position + mark.vel * 9.0 + off.normalized() * 120.0 + Vector3.UP * 330.0, 2.4, 24.0])
	for i in range(stars.size() - 1, -1, -1):
		var q: Array = stars[i]
		q[1] -= dt
		if q[1] > 0.0:
			continue
		var at: Vector3 = q[0]
		if q[1] + dt > 0.0:
			g.fx.puff(at, Vector3.ZERO, 10.0, 26.0, 0.25, Color.WHITE, 5)
		q[0] = at + Vector3(1.6, -8.0, 1.0) * dt
		q[2] -= dt
		if fmod(float(q[2]), 0.1) < dt:
			g.fx.light(at, 1500.0, 0.35, true)
			g.fx.puff(at, Vector3.ZERO, 7.0, 4.0, 0.16, Color(1.0, 0.97, 0.88), 5)
			g.fx.puff(at + Vector3.UP * 6.0, Vector3(1.6, 5.0, 1.0), 2.0, 9.0, 2.6, Color(0.75, 0.76, 0.80, 0.6), 0, 1.0, 0.4)
		if q[2] <= 0.0 or at.y < 6.0:
			stars.remove_at(i)


## The men at the guns he doesn't sit at. They see less far, aim worse, and shoot at what comes closest.
func _crews(dt: float) -> void:
	if not (aboard() and seat == "guns"):
		if not picked or not is_instance_valid(mark) or not mark.alive():
			picked = false
			var near := 5300.0
			var best: Foe = null
			for f in g.foes:
				if f.side == 1 and f.alive() and f.kind == "sea" and not f.shut and f.type != "stinger":
					var d: float = f.position.distance_to(foe.position)
					if d < near:
						near = d
						best = f
			if best != mark:
				if best:
					_new_mark(best)
				else:
					mark = null
		_lay_guns(dt, false)
		if is_instance_valid(mark) and mark.alive() and fix > 0.30 and [0, 1, 2].any(func(i: int) -> bool: return set_up[i] and float(loads[i][2]) <= 0.0) and queue.is_empty():
			salvo(false)
	elif is_instance_valid(mark) and not mark.alive():
		mark = null
		picked = false
	var see := g.veil.murk if g.veil.dim() and out_radar > 0.0 else 1.0
	for s in 2:
		var side: Vector3 = foe.att.x * (1.0 if s == 0 else -1.0)
		five_t[s] -= dt
		quad_t[s] -= dt
		if aboard() and seat == "flak" and g.pad.fire and (dir().dot(foe.att.x) > 0.0) == (s == 0):
			continue                                  # (his side)
		if five_t[s] > 0.0 and quad_t[s] > 0.0:
			continue
		var best: Foe = null
		var near := FIVE_REACH * see
		for f in g.foes:
			if f.side != 1 or not f.alive() or f.shut or f.fled or not f.kind in ["air", "path", "drone", "sea"] or f.type == "behemoth":
				continue
			var d: Vector3 = f.position - foe.position
			var l := d.length() * (0.6 if f.type in ["skimmer", "diver"] else (0.7 if f.type == "stinger" else 1.0))
			if l < near and d.normalized().dot(side) > -0.1 and not sea.hidden(foe.position, f.position):
				near = l
				best = f
		if best == null:
			five_t[s] = 0.3
			quad_t[s] = 0.3
			continue
		var from := foe.position + side * 12.0 + Vector3.UP * 12.0
		var off := best.position - from
		var dist := off.length()
		if five_t[s] <= 0.0 and dist < FIVE_REACH * see:
			five_t[s] = randf_range(0.42, 0.62)
			next_five += 1
			var n: Node3D = hulk.fives[(next_five % 5) * 2 + s]
			var lead := best.position - n.global_position + best.vel * (dist / 720.0) + Fx.anywhere() * dist * 0.030
			_heavy(n, lead.normalized(), dist)
		if quad_t[s] <= 0.0 and dist < QUAD_REACH * see:
			quad_t[s] = 0.11
			var n: Node3D = hulk.quads[(randi() % 4) * 2 + s]
			var lead := best.position - n.global_position + best.vel * (dist / Stage.GUN_FAST)
			n.global_basis = Basis.looking_at(lead.normalized(), foe.att.y)
			_tracer(n.global_position + Vector3.UP * 1.5, lead.normalized(), 3.4, false)
			if randf() < 0.3:
				Snd.at("gun2", n.global_position, g.cam, -6.0)


# ---------------------------------------------------------------- hits, fires, water

## what: "shell", "bomb", "fish" or "bullet". from: the way a shell flew.
func hit(dmg: float, at: Vector3, what: String, from := Vector3.ZERO) -> void:
	if not afloat() or g.state in ["won", "lost"]:
		return
	var l := foe.att.inverse() * (at - foe.position)
	var place := 0 if l.z < -48.0 else (1 if l.z < 46.0 else 2)
	if what == "bullet":
		hull -= dmg
		return
	if what == "shell" and from != Vector3.ZERO:      # a belt of armour a foot thick: struck at a slant it throws them off
		var slant := absf(Vector3(from.x, 0, from.z).normalized().dot(ahead()))
		if slant > 0.70 and randf() < 0.62:
			g.say_feed("IT BOUNCED OFF", Pix.BLUE)
			Snd.play("tink", 0.0, 0.5)
			dmg *= 0.25
			g.shake = maxf(g.shake, 0.3)
			hull -= dmg
			return
	hull -= dmg
	g.hurt_by[what] = float(g.hurt_by.get(what, 0.0)) + dmg
	g.shake = maxf(g.shake, 0.55 + dmg * 0.04)
	g.hurt = minf(g.hurt + 0.15 + dmg * 0.02, 0.8)
	Snd.rumble(1.0, 1.0, 0.35)
	Snd.play("crash", -3.0, 0.7)
	match what:
		"fish":
			water[place] = minf(float(water[place]) + 0.62, 1.4)
			lean = clampf(lean + signf(l.x) * -0.5, -1.0, 1.0)
			g.say_feed("TORPEDO HIT: %s" % PLACES[place], Pix.RED)
			sea._once("a41")
			if place == 2 and randf() < 0.5:
				rudder_out = 16.0
				g.say_feed("THE RUDDER IS JAMMED", Pix.RED)
		_:
			fire[place] = minf(float(fire[place]) + randf_range(0.5, 1.2) * minf(dmg * 0.075, 0.7), 1.6)
			g.say_feed("%s HIT: %s" % ["BOMB" if what == "bomb" else "SHELL", PLACES[place]], Pix.RED)
			var luck := randf()
			luck *= clampf(6.0 / maxf(dmg, 1.0), 0.8, 3.0)      # (what a destroyer throws breaks less)
			if luck < 0.30:
				var i := 2 if place == 2 else (randi() % 2 if place == 0 else -1)
				if i >= 0:
					out[i] = 24.0
					g.say_feed("TURRET %s IS OUT" % ["ANTON", "BRUNO", "CAESAR"][i], Pix.RED)
			elif luck < 0.42 and place == 1:
				engine_out = 20.0
				g.say_feed("ENGINE ROOM HIT", Pix.RED)
			elif luck < 0.54 and place == 1:
				out_radar = 26.0
				g.say_feed("RADAR IS DOWN", Pix.RED)
	foe.soot(clampf(1.0 - hull / 100.0, 0.0, 1.0) * 0.75)
	for m in hulk.mats:
		m.set_shader_parameter("burn", clampf(1.0 - hull / 100.0, 0.0, 1.0) * 0.75)
	if hull < 40.0:
		sea._once("a42")
	if hull <= 0.0 or water[0] + water[1] + water[2] > 2.9:
		_lost()


## She has run into one of our own.
func scrape(at: Vector3, way: Vector3) -> void:
	if not g.state in ["won", "lost"]:
		hull -= 2.0
	fast *= 0.8
	g.shake = maxf(g.shake, 0.6)
	g.fx.sparks(at + Vector3.UP * 6.0, 14, 30.0, way * -4.0)
	Snd.play("crash", -2.0, 0.55)
	Snd.rumble(1.0, 0.6, 0.4)


## The men with the hoses: three jobs at once, and he says which comes first.
func _repairs(dt: float) -> void:
	var quick := 2.0 if sea.help == "divers" else 1.0
	var first := PARTY[party]
	var burns: float = fire[0] + fire[1] + fire[2]
	var wet: float = water[0] + water[1] + water[2]
	if first == "auto":
		first = "fires" if burns > wet * 1.2 else "pumps"
	var hose := 0.030 * quick * (2.2 if first == "fires" else 0.7)
	var pump := 0.014 * quick * (2.4 if first == "pumps" else 0.7)
	rudder_out = maxf(rudder_out - dt * quick * (1.8 if first == "guns" else 1.0), 0.0)
	engine_out = maxf(engine_out - dt * quick * (1.8 if first == "guns" else 1.0), 0.0)
	out_radar = maxf(out_radar - dt * quick * (1.8 if first == "guns" else 1.0), 0.0)
	for i in 3:
		if float(fire[i]) > 0.0:
			if (sea.clear_t < 0.0 or hull > 5.0) and not g.state in ["won", "lost"]:      # (with nobody left to fight, or when it is over, they save her)
				hull -= float(fire[i]) * 0.26 * dt
				g.hurt_by["fire"] = float(g.hurt_by.get("fire", 0.0)) + float(fire[i]) * 0.26 * dt
			fire[i] = clampf(float(fire[i]) + (0.012 if fire[i] > 0.6 else 0.0) * dt - hose * dt, 0.0, 1.6)
			if randf() < dt * (3.0 + 9.0 * float(fire[i])):
				var p := foe.position + foe.att * Vector3(randf_range(-9, 9), 12.0 if i != 1 else 18.0, [-70.0, 4.0, 78.0][i] + randf_range(-26, 26))
				g.fx.puff(p, Vector3(2, 9, 1.5), 4.0, 11.0, 0.8, Color.WHITE, 1, 4.0, 1.0)
				g.fx.puff(p + Vector3.UP * 5.0, Vector3(3, 11, 2), 6.0, 26.0, 4.4, Color(0.14, 0.13, 0.15), 0, 7.0, 0.5)
		water[i] = maxf(float(water[i]) - pump * dt, 0.0)
	if wet < 0.05:
		lean = move_toward(lean, 0.0, dt * 0.03)
	if hull <= 0.0 and not g.state in ["won", "lost"]:
		_lost()


func _lost() -> void:
	if sinking >= 0.0:
		return
	hull = 0.0
	sinking = 0.0
	if aboard():
		seat = "bridge"
		seat_i = 2
	g.lose("a50")


func _go_under(dt: float) -> void:
	sinking += dt
	fast = move_toward(fast, 0.0, dt * 1.5)
	foe.position += ahead() * fast * dt
	foe.position.y -= dt * 1.1 * smoothstep(1.0, 6.0, sinking)
	heel = lerpf(heel, (signf(lean) if lean != 0.0 else 1.0) * 0.55, 1.0 - exp(-0.10 * dt))
	foe.att = basis_of() * Basis(Vector3.BACK, heel) * Basis(Vector3.RIGHT, 0.05 * smoothstep(2.0, 12.0, sinking))
	if fmod(sinking, 0.35) < dt:
		var p := foe.position + foe.att * Vector3(randf_range(-12, 12), randf_range(6, 26), randf_range(-110, 110))
		g.fx.boom(p, randf_range(10, 26))
		if randf() < 0.4:
			g.bang(p, 1.0)
	if aboard():                                      # (out in the jump jet he flies on)
		g.player.position = foe.position + Vector3.UP * 30.0


## The transports say thank you: horns, and flares over all of them.
func _salute() -> void:
	var t := 0.4
	for i in sea.ships.size():
		if sea.fate[i] == "through" and is_instance_valid(sea.ships[i]) and sea.ships[i].alive():
			var who := sea.ships[i].get_instance_id()
			get_tree().create_timer(t).timeout.connect(func() -> void:
				var it := instance_from_id(who) as Foe
				if it and it.alive():
					Snd.at("horn", it.position, g.cam, 6.0)
					for n in 5:
						g.fx.puff(it.position + Vector3.UP * 20.0, Vector3(randf_range(-9, 9), randf_range(48, 72), randf_range(-9, 9)), 1.8, 3.0, randf_range(1.8, 2.8), [Color(1.0, 0.45, 0.15), Color(1.0, 0.95, 0.8), Color(0.4, 0.8, 1.0)][n % 3], 1, -14.0, 0.5))
			t += randf_range(0.7, 1.3)
	get_tree().create_timer(t).timeout.connect(func() -> void: Snd.play("horn2", 0.0))


## For the page with the results.
func tally() -> Array:
	var word := sea.last_word if sea.last_word != "" else ("away" if sea.rivals.any(func(r: Rival) -> bool: return r.kind == "behemoth") else "")
	return [sea.many("through"), sea.ships.size(), maxf(hull, 0.0), hits, shells, word]


## The grade: how she looks, how many came through, and whether the big one is at the bottom.
func grade() -> float:
	return 100.0 - 34.0 * (1.0 - hull / 100.0) - 13.0 * sea.many("lost") + (7.0 if sea.last_word == "sunk" else (-9.0 if sea.big else 0.0))


# ---------------------------------------------------------------- the first time he does something

func _teach() -> void:
	if not aboard() or g.hint_t > 0.0 or g.state != "fly" or sea.age < 3.0:
		return
	var now := ""
	if not sea.card.is_empty() and not g.used.has("shipcard"):
		now = "shipcard"
	elif not sea.danger().is_empty() and not g.used.has("shiphelm"):
		now = "shipturns"
	elif not g.used.has("shiphelm"):
		now = "shiphelm"
	elif not g.used.has("shipseat"):
		now = "shipseat"
	elif seat == "guns" and not g.used.has("shipfire"):
		now = "shipfire"
	elif seat == "guns" and not g.used.has("shipone"):
		now = "shipone"
	elif seat == "guns" and not g.used.has("shellcam") and eye.flies():
		now = "shellcam"
	elif seat == "flak" and not g.used.has("shipflak"):
		now = "shipflak"
	elif not g.used.has("shipjet") and sea.age > 45.0 and jet.ready_now():
		now = "shipjet"
	elif not g.used.has("shipsmoke") and sea.rivals.any(func(r: Rival) -> bool: return r.fix > 0.6):
		now = "shipsmoke"
	elif not g.used.has("shipparty") and float(fire[0]) + float(fire[1]) + float(fire[2]) + float(water[0]) + float(water[1]) + float(water[2]) > 0.7:
		now = "shipparty"
	if now != "" and not g.used.has("told_" + now):
		g.used["told_" + now] = true
		g.hint = now
		g.hint_t = 8.0


func _close() -> float:
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(Spy.WIDE) * 0.5) / power))


## [place, basis, field of view]
func rig() -> Array:
	var up := foe.position + Vector3.UP * 22.0
	match seat:
		"guns":
			return [eye_at(), Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch), lerpf(48.0, _close(), g.aim.zoom)]
		"flak":
			var side := 1.0 if dir().dot(foe.att.x) > 0.0 else -1.0
			return [foe.position + foe.att * Vector3(7.0 * side, 39.0, 2.0), Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch), lerpf(64.0, _close(), g.aim.zoom)]
	var a := head + orbit.x
	var q := up + Vector3(sin(a) * cos(orbit.y), sin(orbit.y), cos(a) * cos(orbit.y)) * lerpf(far, far * 0.5, g.aim.zoom)
	return [q, Basis.looking_at(up - ahead() * -30.0 * (1.0 - g.aim.zoom) - q, Vector3.UP), 58.0]
