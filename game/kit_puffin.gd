extends FishKit
## PUFFIN: a flying boat. It lands on calm water and starts again from there (hull.gd), and standing still on it is at home: repaired and reloaded, only slower than on a
## runway. Two torpedoes (fish_kit.gd) or eight depth charges: a mission with submarines begins with those, and on the ground or afloat the trick button, held, changes over.
## It also fetches our pilots out of the sea (rafts.gd). Five gunners shoot by themselves (crew.gd, seats.gd): tapped, the seat button is theirs, in the air and when it has landed. None of them reaches far down.

const LOADS := {"fish": 2, "depth": 8}
const MENDS := 0.4                # so fast its own crew works, with a wrench in one hand (1 = a runway's)

var hull: Hull
var rafts: Rafts
var warned := false


func _init(game: Game) -> void:
	super(game)
	hull = Hull.new(game)
	rafts = Rafts.new(game)
	add_child(rafts)
	if not g.plane.load.has("fish"):                  # (this one was last against submarines)
		carry("fish")


## Is somebody going to be under water? Then depth charges.
func mission(data: Dictionary) -> Dictionary:
	var isle: Dictionary = data.get("isle", {})
	carry("depth" if isle.get("plan", "") == "escort" and not isle.run.air else "fish")
	return data


## Hangs this under its wings, all of it.
func carry(what: String) -> void:
	g.plane = g.plane.duplicate()
	g.plane["load"] = {what: LOADS[what]}
	g.load_now = (g.plane.load as Dictionary).duplicate()
	g.arm = "bomb"
	g.kind = what


## (In the air the button changes seats, as in every plane with gunners.)
func tricky() -> bool:
	return g.player.wheels


func trick(held: bool) -> void:
	if not held:                                      # to the guns, also while it is being mended
		g.seats.swap()
		return
	var is_now: String = g.plane.load.keys()[0]
	if g.player.speed > 4.0:
		g.say_feed("STAND STILL FIRST", Pix.DIM)
		return
	var other := "depth" if is_now == "fish" else "fish"
	var share := float(g.bombs) / float(LOADS[is_now])      # (what he has used up stays used up, until somebody has reloaded it)
	carry(other)
	g.load_now[other] = int(share * float(LOADS[other]) + 0.01)
	g.service = maxf(g.service, 0.0)
	g.say_feed("%s  %d" % [Bomb.KINDS[other].name, int(g.load_now[other])], Bomb.KINDS[other].col)
	Snd.play("clunk", -3.0, 0.85)


## Over open water it stays low: nobody gets under it there.
func keeps() -> Vector2:
	var p := g.player
	for i in 24:
		var q := p.position + p.vel * i
		if World.solid_y(q.x, q.z) > 1.0:
			return super.keeps()
	return Vector2(45, 45)


func afloat() -> bool:
	return hull.on


func mends() -> float:
	return MENDS if hull.on and not hull.rough() and g.player.speed < 1.8 else 0.0


## On its way down to the water, wheels up? Then nobody has to shout.
func soft(at: Vector3) -> bool:
	return not hull.rough() and g.player.gear < 0.3 and at.y < 70.0 and World.wet(at.x, at.z) and -g.player.vel.y < Hull.HARD + 1.5 and g.player.speed < Hull.FAST + 8.0


func stick(s: Vector2) -> Vector2:
	if hull.on and g.pad.gear:                        # (its wheels stay where they are)
		g.pad.gear = false
		g.hands.say("AFLOAT: ITS WHEELS STAY UP", Pix.DIM)
	return s


func flies(dt: float) -> bool:
	if hull.on:
		hull.floats(dt)
		return true
	hull.cushion(dt)
	if Snd.easy() and slow_over_water():              # simple steering sets the flaps, and here nobody has put the wheels out
		g.player.notch = 3
	return false


func touch() -> bool:
	return hull.on or not g.player.wheels and hull.comes_down(g.step_dt)


## Low over the water and slow, or lower and still sinking: he wants to land there.
func slow_over_water() -> bool:
	var p := g.player
	var to := p.position + p.vel * 2.0
	return not p.wheels and hull.height() < 60.0 and (p.speed < Hull.FAST or hull.height() < 26.0 and p.vel.y < -1.5) and p.vel.y < 3.0 and p.air_t > 6.0 and World.wet(p.position.x, p.position.z) and World.wet(to.x, to.z)


func always(dt: float) -> void:
	super.always(dt)
	for m: Dictionary in g.player.moving:
		if m.kind == "drum":
			(m.node as Node3D).visible = int(m.way) <= int(g.load_now.get("depth", 0))
	if hull.on and g.state in ["eject", "chute", "pickup", "crash"]:      # it has been shot from under him
		hull.on = false
		g.player.wheels = false
	rafts.tick(dt, hull)


func tick(dt: float) -> void:
	super.tick(dt)
	if hull.rough() and not warned and g.player.air_t > 3.0 and not g.player.wheels:
		warned = true
		g.say_feed("STORM: THE SEA IS TOO ROUGH TO LAND ON", Pix.GOLD)
	if g.landing and g.goal_of == "home" and not hull.rough() and not g.goal_text.ends_with("WATER"):      # (the water counts, too)
		g.goal_text += ", OR ON THE WATER"
	if g.player.wheels and g.player.speed < 1.0:
		_tip("kit_puffin_seats" if not hull.on else "kit_puffin_off")


func tips() -> Array:
	return [["kit_puffin_water", 7.0, "CALM WATER IS A RUNWAY.  WHEELS UP, SLOW, AND SOFTLY"],
		["kit_puffin_drop", 20.0, "%s: LOW AND SLOW FOR TORPEDOES" % Main.key("rocket") if g.plane.load.has("fish") else "%s: DEPTH CHARGES, ON THE STREAK OF A PERISCOPE" % Main.key("rocket")],
		["kit_puffin_guns", 34.0, "%s: SIT DOWN AT ONE OF ITS FIVE GUNS.  FROM BELOW NOBODY GUARDS YOU" % Main.key("seat")],
		["kit_puffin_seats", 1e9, "%s: ITS FIVE GUNS.  HOLD: TORPEDOES OR DEPTH CHARGES" % Main.key("seat")],
		["kit_puffin_off", 1e9, "STANDING STILL IT IS MENDED.  THEN FULL THROTTLE, AND PULL"]]


func sounds(_dt: float) -> void:
	var v := g.player.speed
	Snd.loop("wash", -24.0 + 15.0 * clampf(v / 34.0, 0.0, 1.0) if hull.on and v > 0.8 and g.state == "fly" else -60.0, 0.65 + v * 0.013)


func draw(c: Control, w: float, h: float) -> void:
	super.draw(c, w, h)
	if g.player.wheels and g.player.speed < 4.0 and g.seats.at == "pilot" and g.state == "fly":      # landed: what the button does here
		var at := Vector2(w - 148.0, 34.0)
		Pix.panel(c, Rect2(at, Vector2(144, 25)), Color(0.04, 0.05, 0.10, 0.62), Color(0.3, 0.33, 0.42, 0.7))
		Pix.text(c, at + Vector2(5, 5), "%s: ITS FIVE GUNS" % Main.key("seat"), Pix.GOLD)
		Pix.text(c, at + Vector2(5, 15), "HOLD %s: %s" % [Main.key("seat"), "DEPTH CHARGES" if g.plane.load.has("fish") else "TORPEDOES"], Pix.PAPER)
	rafts.draw(c, w, h, c.get_parent() as Hud)
	if hull.on and g.player.notch < 2 and g.player.speed > 10.0 and g.player.thrust > 0.5:
		Pix.text(c, Vector2(w * 0.5, h * 0.34), "FLAPS TO TAKE-OFF  %s.  IT NEEDS HALF THE WAY" % Main.key("flap_down"), Pix.GOLD, 1, 1)
	if not slow_over_water() or in_hand() and who != "":
		return
	var no := hull.words()
	Pix.text(c, Vector2(w * 0.5, h * 0.34), no if no != "" else "LET IT DOWN.  SINK %.0f M/S" % maxf(-g.player.vel.y, 0.0), Pix.GREEN if no == "" else (Pix.RED if hull.rough() else Pix.GOLD), 1, 1)
