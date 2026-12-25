class_name Ground
extends RefCounted
## The ground remembers: where it burnt, where the enemy's dirt roads run, and which houses of the villages are gone. Two small pictures
## that the land's shader reads (war.gdshaderinc). Around the place a sortie is about; the houses everywhere.

const N := 1024

const CELLS := 1024               # the villages' houses stand in squares of 30 m; so many of them are remembered

var m := 4.0                      # metres a pixel
var corner := Vector2.ZERO
var paint: Image
var gone: Image
var paint_tex: ImageTexture
var gone_tex: ImageTexture
var paint_new := false
var gone_new := false
var wait := 0.0


func _init(mid: Vector3, per := 4.0) -> void:
	m = per
	corner = Vector2(snappedf(mid.x, 8.0), snappedf(mid.z, 8.0)) - Vector2.ONE * N * m * 0.5
	paint = Image.create_empty(N, N, false, Image.FORMAT_RG8)
	gone = Image.create_empty(CELLS, CELLS, false, Image.FORMAT_R8)
	paint_tex = ImageTexture.create_from_image(paint)
	gone_tex = ImageTexture.create_from_image(gone)
	World.fallen.clear()
	RenderingServer.global_shader_parameter_set("paint_map", paint_tex)
	RenderingServer.global_shader_parameter_set("gone_map", gone_tex)
	RenderingServer.global_shader_parameter_set("paint_at", Vector4(corner.x, corner.y, 1.0 / (N * m), 1.0))


## Burnt for good, about `wide` metres round this place.
func burn(at: Vector3, wide: float, strong := 1.0) -> void:
	var c := (Vector2(at.x, at.z) - corner) / m
	var r := wide / m
	if c.x < -r or c.y < -r or c.x > N + r or c.y > N + r:
		return
	paint_new = true
	for y in range(maxi(int(c.y - r), 0), mini(int(c.y + r) + 2, N)):
		for x in range(maxi(int(c.x - r), 0), mini(int(c.x + r) + 2, N)):
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c) / maxf(r, 0.7)
			var k := clampf((1.15 - d) * 1.6, 0.0, 1.0) * strong
			if k > 0.0:
				var was := paint.get_pixel(x, y)
				if k > was.r:
					paint.set_pixel(x, y, Color(k, was.g, 0))


## A dirt road along these points.
func road(points: Array, wide := 7.0) -> void:
	paint_new = true
	for i in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var n := maxi(int(a.distance_to(b) / 3.0), 1)
		for j in n:
			var c := (Vector2(lerpf(a.x, b.x, float(j) / n), lerpf(a.z, b.z, float(j) / n)) - corner) / m
			for y in range(maxi(int(c.y) - 2, 0), mini(int(c.y) + 3, N)):
				for x in range(maxi(int(c.x) - 2, 0), mini(int(c.x) + 3, N)):
					var k := clampf(1.25 - Vector2(x + 0.5, y + 0.5).distance_to(c) * m / wide, 0.0, 1.0)
					var was := paint.get_pixel(x, y)
					if k > was.g:
						paint.set_pixel(x, y, Color(was.r, k, 0))


func fell(cell: Vector2i) -> void:
	var c := Vector2i(posmod(cell.x, CELLS), posmod(cell.y, CELLS))
	World.fallen[c] = true
	gone.set_pixel(c.x, c.y, Color.WHITE)
	gone_new = true


## The pictures go to the graphics chip a few times a second, not for every hit.
func tick(dt: float) -> void:
	wait -= dt
	if wait > 0.0:
		return
	if paint_new:
		paint_tex.update(paint)
		paint_new = false
		wait = 0.12
	if gone_new:
		gone_tex.update(gone)
		gone_new = false
		wait = 0.12
