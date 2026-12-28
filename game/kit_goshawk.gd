extends Flight
## GOSHAWK: two drones ride on its wings. The trick button sends them after somebody, and once more calls them back; held, they fly out to the side with flares and
## a lot of noise, and the missiles that are after him go for them. They let go the first time they are needed, and are back on the wings after a landing.

const ON_WING := Vector3(4.2, 0.98, 1.3)      # where they hang, in the model's own metres (tools/flock.py)
const PLACE := Vector3(31.0, 3.0, -7.0)       # where they fly beside him: to the side, up, back
const HEAVY := 0.06               # what each of them adds to its drag ...
const LAZY := 0.07                # ... and takes away from how fast it rolls
const POINTS := 11.0              # so near to where he points somebody has to be (degrees), and so near to him (m)
const FAR := 6500.0
const NEAR := 1100.0              # beside him they go for whoever comes nearer than this
const DRAW_S := 14.0              # so long they draw missiles away, and so long they need until they can do it again
const DRAW_AGAIN := 12.0
const WORDS := {"wing": "ON THE WINGS", "place": "WITH YOU", "strike": "ATTACK", "draw": "DRAW FIRE", "lost": "LOST"}

var wing: Array[bool] = [true, true]      # still on it: right, left
var gone: Array[bool] = [false, false]
var target: Foe                   # whom they were sent after ...
var after_him := false                # ... and that they were (he may be gone by now)
var draw_t := 0.0
var again_t := 0.0
var clean := 0.0                  # its drag with nothing on its wings
var quick := 0.0                  # ... and how fast it rolls then


func _init(game: Game) -> void:
	super(game)
	team = [null, null]


func fresh() -> void:
	for i in 2:
		var w := team[i]
		team[i] = null
		if w and is_instance_valid(w):                # (they have come down with him, or they fly home)
			_forget(w)
			if g.player.wheels:
				g.drop(w)
			else:
				w.leave()
				w.mates = []
				w.fled = true
	wing = [true, true]
	gone = [false, false]
	_forget_him()
	draw_t = 0.0
	again_t = 0.0
	_show()


func needs() -> bool:
	return wing.has(false)


# ---------------------------------------------------------------- orders

func trick(held: bool) -> void:
	if g.player.wheels:
		say("DRONES: ONLY IN THE AIR", Pix.DIM, "empty")
		return
	if gone[0] and gone[1]:
		say("NO DRONES LEFT. LAND FOR NEW ONES", Pix.RED, "empty")
		return
	if held:
		_draw_them()
		return
	if not is_instance_valid(target):
		target = null
	var f := meant(POINTS, FAR, target)
	if f == null:
		_back()
		return
	if not hurtable(f):
		say("%s: THEIR GUNS ARE TOO SMALL" % f.t.title, Pix.DIM, "empty")
		return
	var fell := _let_go()
	target = f
	after_him = true
	draw_t = 0.0
	for w in team:
		if w:
			w.strike(f)
	say("DRONES: ATTACK %s" % f.t.title, Pix.GOLD, "release" if fell else "click")


func _forget_him() -> void:
	target = null
	after_him = false


func _back() -> void:
	var fell := _let_go()
	_forget_him()
	draw_t = 0.0
	for w in team:
		if w:
			w.leave()
	say("DRONES: STAY WITH ME" if fell else "DRONES: BACK TO ME", Pix.BLUE, "release" if fell else "click")


func _draw_them() -> void:
	if draw_t > 0.0 or again_t > 0.0:
		say("DRONES: STILL AT IT" if draw_t > 0.0 else "DRONES: FLARES IN %d S" % ceili(again_t), Pix.DIM, "empty")
		return
	_let_go()
	_forget_him()
	draw_t = DRAW_S
	for w in team:
		if w:
			w.leave()
			w.job = "draw"
	say("DRONES: DRAW THEIR MISSILES", Pix.FIRE, "charge")


## Off the wings, if they still hang there: a step down and to the side first.
func _let_go() -> bool:
	if not wing.has(true):
		return false
	var p := g.player
	for i in 2:
		if not wing[i]:
			continue
		wing[i] = false
		var out := 1.0 if i == 0 else -1.0
		var w := Wingman.call_in(g, "chick", p.position + p.pose() * (ON_WING * Vector3(out, 1, 1)) * float(g.plane.size), p.ahead(), p.speed)
		_join(i, w, PLACE * Vector3(out, 1, 1))
		w.mode = "break"
		w.mode_t = 0.7
		w.break_dir = (p.ahead() + p.frame.x * out * 0.22 - p.frame.y * 0.10).normalized()
		g.fx.puff(w.position, p.vel * 0.9, 1.0, 3.0, 0.4, Color(0.95, 0.96, 0.98), 0, 0.0, 0.5)
	_show()
	Snd.play("clunk", -3.0, 1.25)
	Snd.rumble(0.4, 0.2, 0.15)
	return true


func _show() -> void:
	for m: Dictionary in g.player.moving if g.player else []:
		if m.kind == "chick":
			(m.node as Node3D).visible = wing[0 if float(m.side) > 0.0 else 1]
	if g.shade:                                       # (its flat shadow, near the ground)
		g.shade.mesh = Models.mesh("goshawk" if wing.has(true) else "goshawk_b")


func _lost(i: int) -> void:
	gone[i] = true
	say("DRONE LOST" if not gone.all(func(q: bool) -> bool: return q) else "BOTH DRONES LOST. LAND FOR NEW ONES", Pix.RED, "jam")


# ---------------------------------------------------------------- every moment

func tick(dt: float) -> void:
	var p := g.player
	if clean == 0.0:
		clean = p.cd0
		quick = p.roll_rate
	p.cd0 = clean * (1.0 + HEAVY * wing.count(true))
	p.roll_rate = quick * (1.0 - LAZY * wing.count(true))
	again_t = maxf(again_t - dt, 0.0)
	if after_him and (not is_instance_valid(target) or not can(target)):
		target = null
		after_him = false
		if draw_t <= 0.0:
			say("DRONES: DONE, COMING BACK", Pix.BLUE)
	elif after_him and here() > 0 and team.all(func(w: Wingman) -> bool: return w == null or w.job == "place"):      # (hills all round it: they have tried)
		_forget_him()
		say("DRONES: CAN'T GET AT IT, COMING BACK", Pix.DIM)
	if draw_t > 0.0:
		_draws(dt)
	elif not p.wheels and not after_him:
		_guard(dt, NEAR, 2)


## Whatever flies at him goes for the nearest of them, as soon as that one is far enough out.
func _draws(dt: float) -> void:
	draw_t -= dt
	for m in g.rockets:
		if m.mine or m.lost or m.target != g.player:
			continue
		var best: Wingman = null
		var far := 2500.0
		for w in team:
			if w and w.job == "draw" and w.position.distance_to(g.player.position) > 90.0 and w.position.distance_to(m.position) < far:
				far = w.position.distance_to(m.position)
				best = w
		if best:
			m.target = best
			g.say_feed("MISSILE GOES FOR A DRONE", Pix.BLUE)
	if draw_t <= 0.0:
		again_t = DRAW_AGAIN
		for w in team:
			if w:
				w.leave()
		if here() > 0:
			say("DRONES: OUT OF FLARES, COMING BACK", Pix.BLUE)


## (Whoever has them for a target already stays with them. A new missile takes the noisy one.)
func bait(f: Foe) -> Craft:
	return super(f) if draw_t <= 0.0 or f.position.distance_to(g.player.position) > GUNS else _noisiest(f)


func _noisiest(f: Foe) -> Craft:
	var best: Wingman = null
	for w in team:
		if w and (best == null or w.position.distance_to(f.position) < best.position.distance_to(f.position)):
			best = w
	return best


func tips() -> Array:
	return [["kit_goshawk_go", 4.0, "%s: DRONES, GET THE ONE I POINT AT" % Main.key("seat")], ["kit_goshawk_back", 16.0, "%s AGAIN: BACK.  HELD: DRAW MISSILES AWAY" % Main.key("seat")]]


# ---------------------------------------------------------------- what he sees of them

func _state(i: int) -> String:
	if wing[i]:
		return "wing"
	var w := team[i]
	return "lost" if w == null else ("strike" if w.job == "bomb" else w.job)


## One small line: a mark for each (left, right), and what they are doing.
func draw(c: Control, w: float, h: float) -> void:
	var at := Vector2(w - 9.0, h - 84.0) if g.seated() < 0.35 else Vector2(w - 9.0, 40.0)
	var word := ""
	for i: int in [0, 1]:
		var s := _state(i)
		var col: Color = {"wing": Pix.PAPER, "place": Pix.BLUE, "strike": Pix.GOLD, "draw": Pix.FIRE, "lost": Pix.DIM}[s]
		_mark(c, at + Vector2(-5.0 - 10.0 * i, 0.0), s, col)
		if s != "lost" or word == "":
			word = s
	Pix.text(c, at + Vector2(-20.0, -1.0), WORDS[word] if draw_t <= 0.0 or fmod(draw_t, 0.5) < 0.35 else "", {"wing": Pix.DIM, "place": Pix.BLUE, "strike": Pix.GOLD, "draw": Pix.FIRE, "lost": Pix.RED}[word], 1, 2)


## A small jet seen from above; a lost one is only its outline, crossed out.
func _mark(c: Control, p: Vector2, s: String, col: Color) -> void:
	p = p.round()
	c.draw_rect(Rect2(p + Vector2(-1, -1), Vector2(9, 9)), Color(0.04, 0.05, 0.10, 0.62))
	if s == "lost":
		for i in 7:
			c.draw_rect(Rect2(p + Vector2(i, i), Vector2.ONE), Pix.RED)
			c.draw_rect(Rect2(p + Vector2(6 - i, i), Vector2.ONE), Pix.RED)
		return
	c.draw_rect(Rect2(p + Vector2(3, 0), Vector2(1, 7)), col)
	c.draw_rect(Rect2(p + Vector2(1, 3), Vector2(5, 1)), col)
	c.draw_rect(Rect2(p + Vector2(0, 4), Vector2(7, 1)), col)
	c.draw_rect(Rect2(p + Vector2(2, 6), Vector2(3, 1)), col)
