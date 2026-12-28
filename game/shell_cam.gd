class_name ShellCam
extends RefCounted
## At the guns of our own island (post.gd) and of the battleship (flagship.gd): the camera that follows his last shell or missile while the look button is held, the way the big ships of
## other games do it, and the spotter, who calls out by how much a shell has missed. The gun goes on loading meanwhile. On a pad the right thumb
## holds that button, so the left stick takes the camera round, the triggers nearer and further, as with the bomb camera (strike.gd).

const FRESH := 6.0                # so many seconds after it came down there is still something to look at
const CALL_S := 3.4               # so long the spotter's call stands beside the sight ...
const MARK_S := 6.0               # ... and the mark where it came down
const LET_GO := 0.45              # so many seconds before the end the camera stays back
const NEAR_SHIP := 900.0          # further from every ship than this nobody counts metres

var g: Game
var post: Node3D                  # whose guns: Post or Flagship. Both have sits, power, hold_fire, nothing_flies and loaded_share
var on := false
var since := 0.0
var asked := false                # the button has been held since before there was anything to follow
var shell: Array = []             # his last one, as it flies (one of Post.shells); empty: none
var ends := Vector3.ZERO          # where it comes down, if no ship is in the way ...
var ends_in := 0.0                # ... and after how many seconds
var full_s := 0.0                 # so many seconds it had when it left the barrel
var rocket: Missile
var rising := false               # ... that is still on its way
var what := "SHELL"              # ... or "MISSILE"
var prey: Foe                     # what the missile is after, and what that had left a moment ago
var prey_hp := 0.0
var head := Vector3.ZERO          # what it follows: where that is, and how it flies
var speed := Vector3.ZERO
var left := 0.0                   # seconds and metres to go
var away := 0.0
var hit_at := Vector3.ZERO
var hit_age := 99.0
var hit_ship: Foe
var beside: Foe                   # ... or the nearest one, if it has missed them all
var body: Node3D                  # the shell itself: only this camera is ever near enough to see one
var call := ""                    # what the spotter says
var call_col := Pix.PAPER
var call_t := 0.0
var marks: Array = []             # [where one came down, how long ago]
var place := Vector3.ZERO
var look := Vector3.ZERO
var turn := 0.0
var lift := 0.3
var far := 130.0
var by_hand := false
var left_free := false            # what is still held from before must not swing the camera
var near_free := false
var mouse_free := false           # ... and the mouse: a hand that was aiming a moment ago is still moving
var still_t := 0.0
var open_t := 0.0
var focus := Vector3.ZERO
var zoom_was := 0.0


func _init(game: Game, guns: Node3D) -> void:
	g = game
	post = guns


# ---------------------------------------------------------------- what has been fired, and what came of it

func sent(s: Array) -> void:
	shell = s
	what = "SHELL"
	rising = false
	asked = false
	var a: Vector3 = s[0]
	var v: Vector3 = s[1]
	ends_in = 0.0
	full_s = s[3]
	var fall: float = post.falls()
	for n in 400:
		v += Vector3.DOWN * fall * 0.05
		a += v * 0.05
		ends_in += 0.05
		if a.y <= World.floor_y(a.x, a.z):
			break
	ends = a


func launched(m: Missile, at: Foe) -> void:
	rocket = m
	rising = true
	what = "MISSILE"
	shell = []
	asked = false
	prey = at
	prey_hp = at.hp


func flies() -> bool:
	return not shell.is_empty() or rising


## His shell is gone: it has hit a ship, or water, or land. near: close enough beside a ship to hurt it.
func landed(s: Array, at: Vector3, ship: Foe, near: bool) -> void:
	marks.append([at, 0.0])
	beside = null
	if ship:
		_say("HIT", Pix.GOLD)
	elif near:
		_say("NEAR MISS", Pix.GOLD)
	else:
		_say(missed_by(at), Pix.PAPER)
	if is_same(s, shell):
		shell = []
		_over(at, ship)


## It has flown out of the world.
func gone(s: Array) -> void:
	if is_same(s, shell):
		shell = []
		_say("OUT OF SIGHT", Pix.DIM)
		_over(s[0], null)


func _over(at: Vector3, ship: Foe) -> void:
	hit_at = at
	hit_age = 0.0
	hit_ship = ship
	if on and not by_hand:
		var off := place - at
		turn = atan2(off.z, off.x)
		far = clampf(Vector2(off.x, off.z).length(), 90.0, 420.0)


func _say(what: String, col: Color) -> void:
	call = what
	call_col = col
	call_t = CALL_S


## By how much, and which way: along the line of fire, and along the ship's own course (or to the side, if it comes straight at us).
func missed_by(at: Vector3) -> String:
	var ship: Foe = null
	for f in g.foes:
		if f.side == 1 and not f.alive() and f.kind == "sea" and f.position.distance_to(at) < 60.0:
			return "ALREADY SINKING"
		if f.side == 1 and f.alive() and f.kind == "sea" and (ship == null or f.position.distance_squared_to(at) < ship.position.distance_squared_to(at)):
			ship = f
	if ship == null or ship.position.distance_to(at) > NEAR_SHIP:
		return "NO SHIP NEAR IT"
	beside = ship
	var from := g.player.position
	var fire := Vector2(ship.position.x - from.x, ship.position.z - from.z).normalized()
	var off := Vector2(at.x - ship.position.x, at.z - ship.position.z)
	var side := Vector2(-fire.y, fire.x)              # to the right, seen from the gun
	var course := Vector2(ship.vel.x, ship.vel.z)
	var along := off.dot(fire)
	var across := off.dot(side)
	var says := []
	if absf(along) > 14.0:
		says.append(["SHORT" if along < 0.0 else "OVER", absf(along)])
	if absf(across) > 14.0:
		var to := course.normalized().dot(side) if course.length() > 1.0 else 0.0
		if absf(to) > 0.35:
			says.append(["AHEAD" if across * to > 0.0 else "BEHIND", absf(across)])
		else:
			says.append(["RIGHT" if across > 0.0 else "LEFT", absf(across)])
	if says.is_empty():
		return "CLOSE"
	says.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	if says.size() > 1 and float(says[1][1]) < float(says[0][1]) * 0.3:      # (the small one only distracts)
		says.pop_back()
	return "  ".join(says.map(func(q: Array) -> String: return "%s %d M" % [q[0], maxi(roundi(float(q[1]) / 10.0) * 10, 10)]))


## Every frame, whether he looks or not.
func tick(dt: float) -> void:
	hit_age += dt
	call_t -= dt
	for q: Array in marks:
		q[1] += dt
	while not marks.is_empty() and marks[0][1] > MARK_S:
		marks.pop_front()
	if not shell.is_empty():
		head = shell[0]
		speed = shell[1]
		left = maxf(ends_in - (full_s - float(shell[3])), 0.0)
		away = head.distance_to(ends)
	elif rising:
		var there := is_instance_valid(prey)
		if is_instance_valid(rocket) and g.rockets.has(rocket):
			head = rocket.position
			speed = rocket.vel
			away = head.distance_to(prey.position) if there else 0.0
			left = away / maxf(rocket.speed, 1.0)
			prey_hp = prey.hp if there else 0.0
		else:
			var hit := not there or not prey.alive() or prey.hp < prey_hp and prey.position.distance_to(head) < 90.0
			rising = false
			_say("HIT" if hit else "MISSED", Pix.GOLD if hit else Pix.PAPER)
			_over(head, prey if hit and there else null)
	if on and (g.state != "fly" or not post.sits()):
		shut()
	_show_it()


func _show_it() -> void:
	var near := on and not shell.is_empty()
	if not shell.is_empty():
		var glare := clampf(head.distance_to(g.player.position) / (60.0 * post.power), 0.12, 1.0)
		shell[5] = 0.22 if near else lerpf(1.0, glare, g.aim.zoom)      # (from so near, or through strong glass, its own light would hide everything)
	if body == null and near:
		body = Models.make("bomb_deep", 1.6, 0.0)
		g.add_child(body)
	if body:
		body.visible = near
		if near:
			body.global_transform = Transform3D(Basis.looking_at(speed.normalized(), Vector3.UP), head + speed.normalized() * 2.0).scaled_local(Vector3(0.8, 0.8, 1.0))


# ---------------------------------------------------------------- the camera

## He holds the button, or not. True: the picture is out there, and his hands move the camera and not the gun.
func hold(dt: float) -> bool:
	if not g.pad.look:
		asked = false
		if on:
			shut()
		return false
	if not on:
		if asked:
			return false
		if not flies() and hit_age > FRESH:
			asked = true                              # (whoever holds it and fires follows that one)
			if post.nothing_flies():
				g.say_feed("NOTHING TO FOLLOW AT A FLAK GUN", Pix.DIM)
			Snd.play("empty", -8.0)
			return false
		_open()
	_follow(dt)
	return true


func _open() -> void:
	on = true
	since = 0.0
	by_hand = false
	left_free = false
	near_free = false
	mouse_free = false
	still_t = 0.0
	open_t = 0.0
	lift = 0.3
	zoom_was = g.aim.zoom
	g.used["shellcam"] = true
	Snd.play("click", -8.0)
	if flies():
		place = _behind()
		look = head + speed * 0.35
	else:
		var from := g.player.position - hit_at
		turn = atan2(from.z, from.x)
		far = 150.0
		place = _round(hit_at)
		look = hit_at + Vector3.UP * 9.0


## Back at the gun, in the same picture as before.
func shut() -> void:
	if not on:
		return
	on = false
	g.view_t = 0.0                                    # (a cut, not a flight: Game._camera)
	g.aim.zoom = zoom_was
	post.hold_fire = Main.by_pad and g.pad.fire       # (R2 has just moved the camera back)
	Snd.play("click", -12.0, 0.8)


func _follow(dt: float) -> void:
	since += dt
	var up := flies()
	var goal := head if up else hit_at + Vector3.UP * 9.0
	if not up and is_instance_valid(hit_ship) and hit_ship.position.distance_to(hit_at) < 260.0:      # the ship sails on
		goal = hit_ship.position + Vector3.UP * 9.0
	elif not up and is_instance_valid(beside) and beside.position.distance_to(hit_at) < 260.0:        # missed: that place and the ship, both in the picture
		goal = hit_at.lerp(beside.position, 0.5) + Vector3.UP * 9.0
	if _move(dt, goal, up):
		return
	if up:
		if left > LET_GO:
			var late := exp(-14.0 * dt)
			place = place.lerp(_behind(), 1.0 - late) + speed * dt * late
			look = look.lerp(head + speed * 0.35, 1.0 - exp(-10.0 * dt))
		else:                                         # it lets it go and stays back, to see where it comes down
			place += speed * 0.12 * dt
			look = look.lerp(head, 1.0 - exp(-10.0 * dt))
	else:
		turn += dt * 0.12
		far = lerpf(far, 125.0 if is_instance_valid(hit_ship) else 175.0, 1.0 - exp(-1.1 * dt))
		place = place.lerp(_round(goal), 1.0 - exp(-1.9 * dt))
		look = look.lerp(goal, 1.0 - exp(-2.5 * dt))
	place.y = maxf(place.y, World.solid_y(place.x, place.z) + 6.0)


func _behind() -> Vector3:
	var way := speed.normalized()
	return head - way * 17.0 + Vector3.UP * 4.6 + way.cross(Vector3.UP).normalized() * 4.4


func _round(at: Vector3) -> Vector3:
	return at + Vector3(cos(turn) * far, 40.0, sin(turn) * far)


## True: he has taken the camera into his own hands. (The same moves as Strike._move_by_hand.)
func _move(dt: float, goal: Vector3, up: bool) -> bool:
	still_t = still_t + dt if g.pad.aim_mouse == Vector2.ZERO else 0.0
	open_t += dt
	mouse_free = mouse_free or still_t > 0.15 or open_t > 0.6
	var s: Vector2 = g.pad.aim * dt * 2.2 + (g.pad.aim_mouse * 1.3 if mouse_free else Vector2.ZERO)
	var near: float = float(g.pad.more) - float(g.pad.less) if Main.by_pad else 0.0
	if Main.by_pad:
		var l: Vector2 = g.pad.left
		left_free = left_free or l.length() < 0.15
		near_free = near_free or absf(g.pad.near) < 0.15
		if left_free:
			s += Vector2(l.x, -l.y if Snd.opt.aim_invert else l.y) * pow(l.length(), 0.4) * dt * 2.2
		if near_free:
			near += float(g.pad.near)
	else:
		var held: float = float(g.pad.more) - float(g.pad.less) + float(g.pad.steer.y) * (-1.0 if Snd.opt.invert else 1.0)
		near_free = near_free or float(g.pad.more) < 0.15 and float(g.pad.less) < 0.15 and absf(g.pad.steer.y) < 0.15
		if near_free:
			near += held
	if not by_hand:
		if s.length() < 0.004 and absf(near) < 0.25 and g.pad.wheel == 0.0:
			return false
		by_hand = true                                # from exactly where it is now
		focus = goal
		var off := place - focus
		far = maxf(off.length(), 16.0)
		turn = atan2(off.z, off.x)
		lift = asin(clampf(off.y / far, -0.9, 0.999))
	turn += s.x
	lift = clampf(lift - s.y, -0.2, 1.5)
	far = clampf(far * exp(-near * 1.5 * dt - float(g.pad.wheel) * 0.14), 12.0, 900.0)
	if up:
		focus = goal
	else:                                             # after the bang: gently over to where it hit
		focus = focus.lerp(goal, 1.0 - exp(-2.2 * dt))
		far = maxf(far, 30.0)
	place = focus + Vector3(cos(turn) * cos(lift), sin(lift), sin(turn) * cos(lift)) * far
	place.y = maxf(place.y, World.solid_y(place.x, place.z) + 5.0)
	look = focus
	return true


func rig() -> Array:
	var to := look - place
	if to.length() < 0.5:
		to = Vector3.DOWN
	return [place, Basis.looking_at(to, Vector3.UP if absf(to.normalized().y) < 0.985 else Vector3.FORWARD), lerpf(56.0, 22.0, g.aim.zoom)]
