class_name Pix
## Pixel lettering and the colours the screens share.

const INK := Color(0.05, 0.05, 0.09)
const PAPER := Color(0.93, 0.94, 0.96)
const DIM := Color(0.60, 0.64, 0.72)
const FIRE := Color(0.98, 0.50, 0.14)
const GOLD := Color(1.0, 0.80, 0.34)
const RED := Color(0.96, 0.24, 0.20)
const GREEN := Color(0.36, 1.0, 0.52)
const BLUE := Color(0.42, 0.74, 1.0)
const PANEL := Color(0.05, 0.06, 0.11, 0.80)

static var font: Texture2D = preload("res://art/font.png")


## Metres a second as miles an hour: every speed on the screen goes through here, and has MPH behind it.
static func mph(v: float) -> int:
	return int(v * 2.23694)


## A limit from planes.gd (km/h) as miles an hour, rounded down to fives: who keeps to it is on the safe side.
static func limit(kmh: float) -> int:
	return int(kmh / 1.609344 / 5.0 + 0.001) * 5


static func wide(s: String, size := 1) -> int:
	return maxi(s.length() * 6 - 1, 0) * size


## align: 0 from the left, 1 centred, 2 from the right. shade: a dark copy one pixel down and right.
static func text(ci: CanvasItem, at: Vector2, s: String, col := PAPER, size := 1, align := 0, shade := true) -> void:
	var x := roundf(at.x - wide(s, size) * 0.5 * align)
	var y := roundf(at.y)
	for pass_i in (2 if shade else 1):
		var c := col if pass_i == 1 or not shade else Color(INK, col.a * 0.8)
		var o := 0.0 if pass_i == 1 or not shade else float(size)
		for i in s.length():
			var k := s.unicode_at(i) - 32
			if k <= 0 or k > 94:
				continue
			ci.draw_texture_rect_region(font, Rect2(x + i * 6 * size + o, y + o, 5 * size, 9 * size), Rect2(k % 16 * 6, floorf(k / 16.0) * 10, 5, 9), c)


static func wrap(s: String, chars: int) -> PackedStringArray:
	var out := PackedStringArray()
	for para in s.split("\n"):
		var line := ""
		for word in para.split(" "):
			if line != "" and line.length() + 1 + word.length() > chars:
				out.append(line)
				line = word
			else:
				line = word if line == "" else line + " " + word
		out.append(line)
	return out


static func panel(ci: CanvasItem, r: Rect2, col := PANEL, edge := Color(0.36, 0.40, 0.50, 0.9)) -> void:
	ci.draw_rect(r, col)
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), edge)
	ci.draw_rect(Rect2(r.position + Vector2(0, r.size.y - 1), Vector2(r.size.x, 1)), edge * Color(0.6, 0.6, 0.6, 1))
	ci.draw_rect(Rect2(r.position, Vector2(1, r.size.y)), edge * Color(0.8, 0.8, 0.8, 1))
	ci.draw_rect(Rect2(r.position + Vector2(r.size.x - 1, 0), Vector2(1, r.size.y)), edge * Color(0.6, 0.6, 0.6, 1))


## A pixel-stepped line (no smoothing), one or more pixels thick.
static func line(ci: CanvasItem, a: Vector2, b: Vector2, c: Color, w := 1.0) -> void:
	var d := b - a
	var n := int(maxf(absf(d.x), absf(d.y))) + 1
	if n > 700:
		return
	if absf(d.x) < 0.5 or absf(d.y) < 0.5:
		var r := Rect2(a.round(), Vector2.ZERO).expand(b.round())
		ci.draw_rect(Rect2(r.position, r.size + Vector2(w, w)), c)
		return
	for i in n:
		var p := a + d * (float(i) / maxf(n - 1, 1))
		ci.draw_rect(Rect2(roundf(p.x), roundf(p.y), w, w), c)


static func bar(ci: CanvasItem, at: Vector2, cells: int, full: float, on: Color, off := Color(0.2, 0.22, 0.28, 0.8), size := Vector2(4, 5)) -> void:
	for i in cells:
		ci.draw_rect(Rect2(at + Vector2(i * (size.x + 1), 0), size), on if full * cells > i + 0.02 else off)
