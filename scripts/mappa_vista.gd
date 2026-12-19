class_name MappaVista
extends Control
## Mappa del sistema solare (immagine originale a riquadri) con pedine, claim, fabbriche, colonie,
## glorie e il percorso del razzo. Spostamento, zoom e rotazione con mouse e con le dita (iPad).

signal nodo_cliccato(n: int)
signal nodo_sopra(n: int)

const W_MAPPA := 6000.0
const H_MAPPA := 4027.0

var mondo: Mondo
var tocco := ToccoMappa.new()
var R: Regole
var font: Font
var evidenziati := {}      # nodo -> colore (destinazioni raggiungibili)
var percorso: Array = []   # nodi del percorso mostrato
var sel := -1
var sopra := -1
var trascina := false
var ultimo_mouse := Vector2.ZERO
var mosso_mouse := false

class Mondo extends Control:
	var vista: MappaVista

## strato sopra le tessere della mappa: percorsi, destinazioni, dischi, razzi
class Sopra extends Control:
	var vista: MappaVista
	func _draw() -> void:
		vista._disegna_mondo(self)

var strato: Control

func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	mondo = Mondo.new()
	mondo.vista = self
	mondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mondo.size = Vector2(W_MAPPA, H_MAPPA)
	add_child(mondo)
	for r in 2:
		for c in 3:
			var t := TextureRect.new()
			t.texture = load("res://assets/img/mappa/m_%d_%d.webp" % [r, c])
			t.position = Vector2(c * 2000, r * 2014)
			t.size = t.texture.get_size()
			t.mouse_filter = Control.MOUSE_FILTER_IGNORE
			t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			mondo.add_child(t)
	var sopra_tex := Sopra.new()
	sopra_tex.vista = self
	sopra_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sopra_tex.size = Vector2(W_MAPPA, H_MAPPA)
	mondo.add_child(sopra_tex)
	strato = sopra_tex
	resized.connect(_adatta)
	call_deferred("_adatta")

func _adatta() -> void:
	if size.x < 10:
		return
	if (mondo.scale == Vector2.ONE and mondo.position == Vector2.ZERO) or mondo.scale.x < 0.01:
		inquadra_tutto()

func inquadra_tutto() -> void:
	if size.x < 10 or size.y < 10:
		return
	var sc: float = min(size.x / W_MAPPA, size.y / H_MAPPA)
	mondo.rotation = 0.0
	mondo.scale = Vector2(sc, sc)
	mondo.position = (size - Vector2(W_MAPPA, H_MAPPA) * sc) / 2.0
	ridisegna()

## centra la vista su un nodo con lo zoom dato
func centra(n: int, zoom := -1.0) -> void:
	var p := pos_nodo(n)
	if zoom > 0:
		mondo.scale = Vector2(zoom, zoom)
	var schermo := mondo.get_transform() * p
	mondo.position += size / 2.0 - schermo
	ridisegna()

func pos_nodo(n: int) -> Vector2:
	var d: Dictionary = Dati.nodi[n]
	return Vector2(float(d["x"]) * W_MAPPA, float(d["y"]) * H_MAPPA)

func ridisegna() -> void:
	if strato:
		strato.queue_redraw()

## nodo più vicino a un punto dello schermo (nelle coordinate della vista)
func nodo_a(p: Vector2, raggio_schermo := 26.0) -> int:
	var q := mondo.get_transform().affine_inverse() * p
	var sc: float = mondo.scale.x
	var best := -1
	var bd: float = raggio_schermo / sc
	# preferisce i nodi evidenziati e i siti
	for i in Dati.nodi.size():
		var d := pos_nodo(i).distance_to(q)
		var bonus := 1.0
		if evidenziati.has(i):
			bonus = 0.7
		elif Dati.nodi[i].has("sito"):
			bonus = 0.85
		if d * bonus < bd:
			bd = d * bonus
			best = i
	return best

func _zoom_a(c: Vector2, f: float) -> void:
	var sc: float = clamp(mondo.scale.x * f, min(size.x / W_MAPPA, size.y / H_MAPPA) * 0.8, 2.2)
	f = sc / mondo.scale.x
	mondo.position = c + (mondo.position - c) * f
	mondo.scale = Vector2(sc, sc)
	ridisegna()

func _ruota_a(c: Vector2, ang: float) -> void:
	mondo.position = c + (mondo.position - c).rotated(ang)
	mondo.rotation += ang
	ridisegna()

func _gui_input(e: InputEvent) -> void:
	var g := tocco.evento(e)
	if not g.is_empty():
		if g["sposta"] != Vector2.ZERO:
			mondo.position += g["sposta"]
		if g["zoom"] != 1.0:
			_zoom_a(g["centro"], g["zoom"])
		if g["ruota"] != 0.0:
			_ruota_a(g["centro"], g["ruota"])
		if g["clic"]:
			var n := nodo_a(g["centro"], 34.0)
			if n >= 0:
				nodo_cliccato.emit(n)
		ridisegna()
		accept_event()
		return
	if ToccoMappa.mouse_finto(e):
		return
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			_zoom_a(e.position, 1.15)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			_zoom_a(e.position, 1.0 / 1.15)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				trascina = true
				mosso_mouse = false
				ultimo_mouse = e.position
			else:
				trascina = false
				if not mosso_mouse:
					var n := nodo_a(e.position)
					if n >= 0:
						nodo_cliccato.emit(n)
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			_ruota_a(e.position, deg_to_rad(15.0) * (-1.0 if e.shift_pressed else 1.0))
		accept_event()
	elif e is InputEventMouseMotion:
		if trascina:
			if e.position.distance_to(ultimo_mouse) > 4.0:
				mosso_mouse = true
			mondo.position += e.relative
			ultimo_mouse = e.position
			ridisegna()
		else:
			var n := nodo_a(e.position)
			if n != sopra:
				sopra = n
				nodo_sopra.emit(n)
				ridisegna()
	elif e is InputEventMagnifyGesture:
		_zoom_a(e.position, e.factor)
	elif e is InputEventPanGesture:
		mondo.position -= e.delta * 12.0
		ridisegna()

# ---------------------------------------------------------------- disegno
func _disegna_mondo(c: Control) -> void:
	if R == null:
		return
	var sc: float = max(mondo.scale.x, 0.05)
	var k: float = clamp(0.33 / sc, 0.55, 3.2)   # dimensione delle pedine: leggibili a ogni zoom
	var s := R.s
	# percorso
	if percorso.size() > 1:
		var punti := PackedVector2Array()
		for i in range(percorso.size() - 1):
			punti.append(pos_nodo(percorso[i]))
			var a: int = percorso[i]
			var b: int = percorso[i + 1]
			for ad in Dati.adiacenti[a]:
				if int(ad["m"]) == b:
					var poly: Array = Dati.archi[ad["e"]]["p"]
					if ad["inv"]:
						poly = poly.duplicate()
						poly.reverse()
					for q in poly:
						punti.append(Vector2(float(q[0]) * W_MAPPA, float(q[1]) * H_MAPPA))
					break
		punti.append(pos_nodo(percorso[percorso.size() - 1]))
		c.draw_polyline(punti, Color(0, 0, 0, 0.75), 22.0 * k, true)
		c.draw_polyline(punti, Color(0.35, 1.0, 0.95, 0.95), 11.0 * k, true)
		for n in percorso:
			var nd: Dictionary = Dati.nodi[n]
			if nd["t"] == "burn":
				c.draw_circle(pos_nodo(n), 14.0 * k, Color(1, 0.2, 0.75))
			elif nd.has("hz"):
				c.draw_circle(pos_nodo(n), 14.0 * k, Color(1, 0.55, 0.1))
	# destinazioni raggiungibili
	for n in evidenziati:
		var p := pos_nodo(n)
		var col: Color = evidenziati[n]
		c.draw_arc(p, 30.0 * k, 0, TAU, 28, Color(0, 0, 0, 0.6), 12.0 * k)
		c.draw_arc(p, 30.0 * k, 0, TAU, 28, col, 7.0 * k)
	# siti: claim, fabbriche, colonie, sterili
	for key in s["siti"]:
		var n := int(key)
		var v: Dictionary = s["siti"][key]
		var p := pos_nodo(n) + Vector2(0, -34) * k
		if v["bust"]:
			c.draw_circle(p, 26.0 * k, Color(0.85, 0.05, 0.05, 0.75))
			c.draw_arc(p, 26.0 * k, 0, TAU, 24, Color(0, 0, 0, 0.8), 4.0 * k)
		if int(v["claim"]) >= 0:
			var col: Color = Dati.COLORI[s["giocatori"][int(v["claim"])]["colore"]]
			c.draw_circle(p, 28.0 * k, Color(0, 0, 0, 0.85))
			c.draw_circle(p, 24.0 * k, col)
			if v["fab"]:
				var r := Rect2(p - Vector2(15, 30) * k, Vector2(30, 30) * k)
				c.draw_rect(r.grow(4.0 * k), Color(0, 0, 0, 0.9))
				c.draw_rect(r, col.darkened(0.15))
			if v["col"]:
				var cp := p + Vector2(0, -44) * k
				c.draw_circle(cp, 18.0 * k, Color(0, 0, 0, 0.9))
				c.draw_circle(cp, 14.0 * k, col.lightened(0.25))
	# pile dei giocatori
	for i in s["giocatori"].size():
		var g: Dictionary = s["giocatori"][i]
		var col: Color = Dati.COLORI[g["colore"]]
		var off := Vector2(cos(i * 1.3), sin(i * 1.3)) * 26.0 * k
		for kk in ["razzo", "av1", "av2"]:
			var pl = g["pile"].get(kk, null)
			if pl == null:
				continue
			var p := pos_nodo(int(pl["pos"])) + off
			if kk == "razzo":
				_razzo(c, p, col, k, pl.get("glitch", false))
			else:
				var r := Rect2(p - Vector2(22, 14) * k, Vector2(44, 28) * k)
				c.draw_rect(r.grow(4 * k), Color(0, 0, 0, 0.85))
				c.draw_rect(r, col)
				if font:
					c.draw_string(font, r.position + Vector2(10, 24) * k, "1" if kk == "av1" else "2", HORIZONTAL_ALIGNMENT_LEFT, -1, int(26 * k), Color.BLACK)
	# selezione / nodo sotto il mouse
	if sopra >= 0:
		c.draw_arc(pos_nodo(sopra), 40.0 * k, 0, TAU, 32, Color(1, 1, 1, 0.9), 5.0 * k)
	if sel >= 0:
		c.draw_arc(pos_nodo(sel), 46.0 * k, 0, TAU, 32, Color(1, 0.85, 0.2), 7.0 * k)

func _razzo(c: Control, p: Vector2, col: Color, k: float, guasto: bool) -> void:
	var pts := PackedVector2Array([p + Vector2(0, -44) * k, p + Vector2(18, 4) * k, p + Vector2(26, 28) * k, p + Vector2(0, 16) * k,
		p + Vector2(-26, 28) * k, p + Vector2(-18, 4) * k])
	var bordo := PackedVector2Array()
	for q in pts:
		bordo.append(p + (q - p) * 1.25)
	c.draw_colored_polygon(bordo, Color(0, 0, 0, 0.9))
	c.draw_colored_polygon(pts, col)
	c.draw_circle(p + Vector2(0, -12) * k, 7.0 * k, Color(0.1, 0.12, 0.2))
	if guasto:
		c.draw_circle(p + Vector2(22, -30) * k, 11.0 * k, Color(0.9, 0.1, 0.1))
