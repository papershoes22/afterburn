extends RefCounted
## The test pilot in MAGPIE (kit_magpie.gd), on top of what he does in any jet (bot.gd): a missile for every radar he hears, noise when launchers or missiles are
## near, and a missile that comes too close is sent back. --plain: none of that, he flies it like any other plane.

var b: RefCounted                 # bot.gd
var shot_t := 0.0
var trick_t := 0.0


func _init(bot: RefCounted) -> void:
	b = bot


func play(g: Game, dt: float) -> void:
	var k := g.kit
	shot_t -= dt
	trick_t -= dt
	if b.o.has("plain") or g.state != "fly" or g.player.wheels or g.strike.watching:
		return
	if k.next and g.rack >= 1.0:                      # (no bombs for as long as a missile finds something)
		g.pad.swap = g.arm == "bomb" and b.swap_t <= 0.0
		b.swap_t = 0.3
		if g.arm == "missile" and shot_t <= 0.0:
			g.pad.rocket = true
			shot_t = 1.6
	if trick_t > 0.0:
		return
	var m: Missile = k._nearest()
	if m and m.position.distance_to(g.player.position) < 1100.0 and k.turn_t <= 0.0 and k.power > k.TURNS:
		g.pad.trick = 2
		trick_t = 0.5
		return
	var near := g.foes.any(func(f: Foe) -> bool: return f.side == 1 and f.alive() and f.type in k.LAUNCHERS and f.position.distance_to(g.player.position) < 2300.0)
	var want: bool = near and g.rack < 1.0 or g.rockets_at_me() > 0      # (first the missiles, while they are still switched on)
	if want != k.on and (not want or k.power > 0.4):
		g.pad.trick = 1
		trick_t = 2.0
