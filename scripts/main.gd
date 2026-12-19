extends Control
## High Frontier 4 All: menu, nuova partita, tavolo con la mappa originale, plancia, mano e mercato dei brevetti,
## pilotaggio con calcolo dei percorsi, aste, IA, partita online (Firebase) con telefoni e giocatori da casa,
## salvataggi, tutorial guidato e regolamento completo.

const NOTTE := Color("070512")
const PANNELLO := Color(0.06, 0.05, 0.14, 0.94)
const PANNELLO2 := Color("1c1640")
const MAGENTA := Color("e6007e")
const ARANCIO := Color("f7941d")
const CIANO := Color("5ff3ff")
const ORO := Color("ffd36b")
const TESTO := Color("eeeaff")
const GRIGIO := Color("9a94c0")
const ROSSO := Color("ff4d6d")
const VERDE := Color("49e39a")
const BTN := Color("2a1f63")
const BTN_OP := Color("6b1d5c")
const BTN_FINE := Color("7a3b0c")

var font_t: Font
var font_b: Font
var font_m: Font
var radice: Control
var mappa: MappaVista
var rete: Rete
var par := {}
var schermo := "menu"
var sporco := true
var telefono := false

# partita
var R: Regole
var overlay := ""
var overlay_dati := {}
var pilota := {}           # {opz: indice, dests: {}, dest: nodo, finao: bool}
var vista_g := 0
var banner := ""
var banner_t := 0.0
var attesa := 0.0
var salvato := ""
var versione := 0
var info_nodo := -1
var gruppo_aperto := ""
var parametro := {}        # voce che chiede un numero
var pagina_regole := 0
var tutorial := false
var tut_passo := 0

# nuova partita / stanza
var posti_cfg: Array = []
var opz_cicli := 4
var opz_eroismi := true
var ospite := false
var ospite_slot := -1
var ospite_stato := ""
var ospite_codice := ""
var ospite_nome := ""
var stanza_posti := {}
var inviato := false

func _ready() -> void:
	Dati.carica()
	font_t = load("res://assets/font/Michroma-Regular.ttf")
	font_b = load("res://assets/font/SairaSemiCondensed-Regular.ttf")
	font_m = load("res://assets/font/SairaSemiCondensed-Bold.ttf")
	(font_t as FontFile).fallbacks = [font_b]
	var th := Theme.new()
	th.default_font = font_b
	th.default_font_size = 18
	theme = th
	var sf := ColorRect.new()
	sf.color = NOTTE
	sf.set_anchors_preset(Control.PRESET_FULL_RECT)
	sf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sf)
	mappa = MappaVista.new()
	mappa.font = font_m
	mappa.visible = false
	add_child(mappa)
	mappa.nodo_cliccato.connect(_clic_nodo)
	mappa.nodo_sopra.connect(func(n): info_nodo = n; _aggiorna_info_nodo())
	radice = Control.new()
	radice.set_anchors_preset(Control.PRESET_FULL_RECT)
	radice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(radice)
	rete = Rete.new()
	add_child(rete)
	rete.evento.connect(_evento)
	par = rete.parametri()
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			par[a.get_slice("=", 0)] = a.get_slice("=", 1)
		else:
			par[a] = "1"
	salvato = rete.carica("hf4_salvato") if rete.web else _leggi_file("user://salvato.json")
	posti_cfg = [{"nome": "Stefano", "tipo": "umano", "eq": "", "lato": ""}, {"nome": "", "tipo": "ia", "eq": "", "lato": ""}, {"nome": "", "tipo": "ia", "eq": "", "lato": ""}]
	if par.has("s"):
		ospite_codice = str(par["s"]).to_upper().left(4)
		ospite_nome = rete.carica("hf4_nome")
		schermo = "entra"
	if rete.web:
		rete.inizia()
	get_viewport().size_changed.connect(_dimensioni)
	_dimensioni()
	if par.has("prova"):
		_prova.call_deferred(str(par["prova"]))

func _dimensioni() -> void:
	var fin := get_window()
	var dim := fin.size
	var scala := maxf(1.0, DisplayServer.screen_get_scale())
	var css := Vector2(dim) / scala
	telefono = minf(css.x, css.y) < 560.0 or par.has("telefono")
	var voluta := Vector2i(1600, 1000)
	if dim.y > dim.x * 1.05:
		voluta = Vector2i(1000, int(1000.0 * dim.y / maxf(1.0, dim.x)))
	elif float(dim.x) / maxf(1.0, dim.y) > 1.6:
		voluta = Vector2i(int(1000.0 * dim.x / maxf(1.0, dim.y)), 1000)
	if fin.content_scale_size != voluta:
		fin.content_scale_size = voluta
	sporco = true

func _leggi_file(p: String) -> String:
	if not FileAccess.file_exists(p):
		return ""
	return FileAccess.get_file_as_string(p)

func _scrivi_file(p: String, t: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f:
		f.store_string(t)

# ============================================================================ ciclo
func _process(d: float) -> void:
	if banner_t > 0.0:
		banner_t -= d
		if banner_t <= 0.0:
			banner = ""
			sporco = true
	if schermo == "partita" and R != null and not ospite and not par.has("ferma"):
		_controllo_ia(d)
	if sporco:
		sporco = false
		_ridisegna()

## chi deve decidere adesso: [giocatore, tipo]
func decisore() -> int:
	if R == null or R.s["fine"]:
		return -1
	if R.s["fase"] == "asta":
		return int(R.s["asta"]["turno"])
	return R.corrente()

func tipo_g(i: int) -> String:
	if R == null or i < 0:
		return ""
	var g: Dictionary = R.g(i)
	if g.get("ia", false):
		return "ia"
	return str(g.get("tipo", "umano"))

func _controllo_ia(d: float) -> void:
	var chi := decisore()
	if chi < 0 or tipo_g(chi) != "ia":
		return
	if overlay in ["regole", "menu", "fine"]:
		return
	attesa += d
	var pausa := 0.45 if R.s["fase"] != "asta" else 0.3
	if par.has("veloce"):
		pausa = 0.02
	if attesa < pausa:
		return
	attesa = 0.0
	var a: Dictionary
	if tutorial and tut_passo < Tutorial.PASSI.size():
		# nel tutorial gli avversari restano a guardare
		a = {"t": "passa"} if R.s["fase"] == "asta" else {"t": "fine_turno"}
	elif R.s["fase"] == "asta":
		a = IA.offerta(R, chi)
	else:
		a = IA.scegli_azione(R, chi)
	var e := _esegui(a, chi)
	if e != "":
		if R.s["fase"] == "asta":
			_esegui({"t": "passa"}, chi)
		else:
			_esegui({"t": "fine_turno"}, chi)

## esegue un'azione sulla partita (solo chi tiene la partita)
func _esegui(a: Dictionary, chi: int) -> String:
	var t: String = a.get("t", "")
	var e := R.applica(a, chi)
	if e != "":
		return e
	versione += 1
	for ev in R.eventi:
		_effetto(ev)
	if tutorial:
		_tut_dopo(a)
	if t in ["muovi", "fine_turno", "in_avamposto"] or R.pila(chi, "razzo") == null:
		pilota = {}
		mappa.evidenziati = {}
		mappa.percorso = []
	if t == "fine_turno" and tipo_g(R.corrente()) != "ia" and not ospite:
		vista_g = R.corrente()
	_salva()
	_pubblica()
	sporco = true
	return ""

func _effetto(ev: Dictionary) -> void:
	match ev.get("k", ""):
		"claim":
			rete.suono("punto")
			_banner("%s piazza un claim su %s" % [R.g(int(ev["p"]))["nome"], Dati.nome_nodo(int(ev["n"]))])
		"fabbrica":
			rete.suono("punto")
			_banner("%s costruisce una fabbrica su %s!" % [R.g(int(ev["p"]))["nome"], Dati.nome_nodo(int(ev["n"]))])
		"parata":
			rete.suono("punto")
			_banner("Parata trionfale per %s: Gloria di %s!" % [R.g(int(ev["p"]))["nome"], Dati.ZONE[int(ev["z"])]])
		"distrutto":
			rete.suono("errore")
			_banner("Disastro: %s perde il razzo." % R.g(int(ev["p"]))["nome"], 5.0)
		"evento":
			rete.suono("gira")
		"fine":
			overlay = "fine"
		"asta_vinta":
			rete.suono("tocca")
		"turno":
			if tipo_g(int(ev["p"])) != "ia":
				rete.suono("tocca")

## manda un'azione: la esegue chi tiene la partita, oppure la spedisce alla stanza
func _manda(a: Dictionary) -> void:
	var chi := decisore()
	if ospite:
		if inviato:
			return
		inviato = true
		rete.atto(ospite_slot, "a", JSON.stringify(a))
		sporco = true
		return
	var e := _esegui(a, chi)
	if e != "":
		_banner(e, 5.0)
		rete.suono("errore")

func _banner(t: String, durata := 4.0) -> void:
	banner = t
	banner_t = durata
	sporco = true

## posso decidere io da questo schermo?
func io_decido() -> bool:
	var chi := decisore()
	if chi < 0:
		return false
	if ospite:
		return int(R.g(chi).get("slot", -1)) == ospite_slot and not inviato
	return tipo_g(chi) == "umano"

# ============================================================================ salvataggi e rete
func _salva() -> void:
	if ospite or R == null:
		return
	var j := "" if R.s["fine"] else JSON.stringify({"s": R.s, "tutorial": tutorial, "tut_passo": tut_passo})
	salvato = j
	if rete.web:
		rete.salva("hf4_salvato", j)
		if versione % 5 == 0 or j == "":
			rete.salva_remoto(j)
	else:
		_scrivi_file("user://salvato.json", j)

static func ripara(x):
	if x is Dictionary:
		var o := {}
		for k in x:
			o[k] = ripara(x[k])
		return o
	if x is Array:
		var l := []
		for v in x:
			l.append(ripara(v))
		return l
	if x is float and x == floor(x) and absf(x) < 1e12:
		return int(x)
	return x

func _riprendi() -> void:
	var d = JSON.parse_string(salvato)
	if not d is Dictionary or not d.has("s"):
		return
	R = Regole.new(ripara(d["s"]))
	tutorial = bool(d.get("tutorial", false))
	tut_passo = int(d.get("tut_passo", 0))
	_inizia_partita()

func _pubblica() -> void:
	if ospite or not rete.web or rete.codice == "" or R == null:
		return
	var copia := R.s.duplicate()
	var dia: Array = R.s["log"]
	copia["log"] = dia.slice(maxi(0, dia.size() - 30))
	# comandi per i telefoni e per chi gioca da casa
	var viste := {}
	for i in R.s["giocatori"].size():
		var g: Dictionary = R.g(i)
		if str(g.get("tipo", "")) in ["telefono", "casa"]:
			var lista := []
			for v in Comandi.elenco(R, i):
				if v["a"].get("t", "") == "scegli_spinta":
					continue
				lista.append({"g": v["g"], "t": v["t"], "a": v["a"], "par": v.get("par", ""), "min": v.get("min", 0), "max": v.get("max", 0), "id": v["id"], "carta": v.get("carta", "")})
			var pos := {}
			for k in g["pile"]:
				pos[k] = Dati.nome_nodo(int(g["pile"][k]["pos"]))
			viste[str(g.get("slot", i))] = {"g": i, "comandi": lista, "pilota": _pilota_telefono(i), "pos": pos}
	rete.stato({"fase": "gioco", "v": versione, "S": copia, "viste": viste, "banner": banner})

## destinazioni del razzo per i telefoni: per ogni propulsore, i siti e i punti utili raggiungibili
func _pilota_telefono(i: int) -> Array:
	var out := []
	if not R.turno_di(i) or R.s["turno"]["mosso"] or R.pila(i, "razzo") == null:
		return out
	var opz := R.opzioni_razzo(i)
	for oi in opz.size():
		var o: Dictionary = opz[oi]
		var d := R.destinazioni(i, oi)
		var voci := []
		for n in d:
			var info: Dictionary = d[n]
			var nd: Dictionary = Dati.nodi[int(n)]
			if not nd.has("sito") and not nd.has("nome") and nd["t"] != "lagrange":
				continue
			voci.append({"n": int(n), "t": Dati.nome_nodo(int(n)), "carb": info["carb"], "acc": info["accensioni"], "per": info["pericoli"], "via": info["via"]})
		voci.sort_custom(func(a, b): return [not Dati.nodi[a["n"]].has("sito"), a["carb"]] < [not Dati.nodi[b["n"]].has("sito"), b["carb"]])
		out.append({"opz": oi, "t": o["testo"], "netta": o["netta"], "cons": R._testo_cons(o["consumo"]), "dest": voci.slice(0, 40)})
	return out

func _evento(e: Dictionary) -> void:
	match e.get("e"):
		"pronto":
			if salvato == "" and str(e.get("salvato", "")) != "":
				salvato = str(e["salvato"])
			sporco = true
		"stanza":
			sporco = true
			if R != null:
				_pubblica()
			else:
				rete.stato({"fase": "sala", "posti": _posti_sala()})
		"posto":
			stanza_posti[int(e["s"])] = {"uid": str(e["uid"]), "nome": str(e["nome"])}
			if R != null:
				for g in R.s["giocatori"]:
					if int(g.get("slot", -1)) == int(e["s"]) and str(g.get("tipo", "")) in ["casa", "telefono"]:
						g["nome"] = str(e["nome"]).left(14)
				_pubblica()
			else:
				if int(e["s"]) < posti_cfg.size():
					posti_cfg[int(e["s"])]["nome"] = str(e["nome"]).left(14)
				rete.stato({"fase": "sala", "posti": _posti_sala()})
			rete.suono("gira")
			sporco = true
		"via":
			stanza_posti.erase(int(e["s"]))
			sporco = true
		"atto":
			_atto_rete(int(e["s"]), str(e["k"]), str(e["v"]))
		"seduto":
			ospite_slot = int(e["slot"])
			ospite_stato = "seduto"
			sporco = true
		"gioco":
			_ricevi_gioco(str(e["d"]))
		"cacciato":
			ospite_stato = "La partita è stata chiusa da chi l'ha creata."
			sporco = true
		"errore_stanza", "errore":
			ospite_stato = str(e.get("msg", "errore"))
			sporco = true

func _posti_sala() -> Array:
	var l := []
	for i in posti_cfg.size():
		var p: Dictionary = posti_cfg[i]
		l.append({"nome": p["nome"], "tipo": p["tipo"], "preso": stanza_posti.has(i)})
	return l

func _atto_rete(slot: int, k: String, v: String) -> void:
	if ospite or R == null:
		return
	var a = JSON.parse_string(v)
	if not a is Dictionary:
		return
	a = ripara(a)
	var chi := decisore()
	if chi < 0:
		return
	var g: Dictionary = R.g(chi)
	if not str(g.get("tipo", "")) in ["casa", "telefono"] or int(g.get("slot", -1)) != slot:
		_pubblica()
		return
	var e := _esegui(a, chi)
	if e != "":
		_banner(e)
		_pubblica()

func _ricevi_gioco(d: String) -> void:
	var j = JSON.parse_string(d)
	if not j is Dictionary or j.get("fase") != "gioco":
		return
	var prima := R == null
	R = Regole.new(ripara(j["S"]))
	inviato = false
	if str(j.get("banner", "")) != "":
		_banner(str(j["banner"]))
	if prima or schermo != "partita":
		_inizia_partita()
	if R.s["fine"] and overlay == "":
		overlay = "fine"
	for i in R.s["giocatori"].size():
		if int(R.g(i).get("slot", -1)) == ospite_slot:
			vista_g = i
	if io_decido():
		rete.suono("tocca")
	mappa.R = R
	mappa.ridisegna()
	sporco = true

func _crea_stanza() -> void:
	stanza_posti = {}
	if rete.web:
		rete.avvia("")
	schermo = "sala"
	sporco = true

# ============================================================================ nuova partita
func _nuova_partita() -> void:
	var seme := int(Time.get_unix_time_from_system()) % 1000000 + randi() % 1000
	if par.has("seme"):
		seme = int(par["seme"])
	var gioc := []
	for i in posti_cfg.size():
		var p: Dictionary = posti_cfg[i]
		var nome: String = str(p["nome"]).strip_edges().left(14)
		if nome == "":
			nome = ["Ada", "Wernher", "Valentina", "Sergej", "Kalpana"][i % 5] if p["tipo"] == "ia" else "Giocatore %d" % (i + 1)
		gioc.append({"nome": nome, "ia": p["tipo"] == "ia", "eq": p.get("eq", ""), "lato": p.get("lato", ""), "uid": ""})
	var st := Regole.nuova_partita({"giocatori": gioc, "seme": seme, "cicli": opz_cicli, "eroismi": opz_eroismi})
	for i in posti_cfg.size():
		st["giocatori"][i]["tipo"] = posti_cfg[i]["tipo"]
		st["giocatori"][i]["slot"] = i
	R = Regole.new(st)
	tutorial = false
	_inizia_partita()
	_salva()
	_pubblica()

func _inizia_partita() -> void:
	schermo = "partita"
	overlay = ""
	pilota = {}
	mappa.R = R
	mappa.visible = true
	mappa.evidenziati = {}
	mappa.percorso = []
	vista_g = 0
	if not ospite:
		for i in R.s["giocatori"].size():
			if tipo_g(i) == "umano":
				vista_g = i
				break
		if tipo_g(R.corrente()) == "umano":
			vista_g = R.corrente()
	mappa.ridisegna()
	sporco = true
	call_deferred("_centra_leo")

func _centra_leo() -> void:
	mappa.inquadra_tutto()

# ============================================================================ clic sulla mappa
func _clic_nodo(n: int) -> void:
	info_nodo = n
	mappa.sel = n
	if not pilota.is_empty() and pilota.get("dests", {}).has(n):
		pilota["dest"] = n
		mappa.percorso = pilota["dests"][n]["percorso"]
	mappa.ridisegna()
	sporco = true

func _aggiorna_info_nodo() -> void:
	sporco = true

func _scegli_spinta(oi: int) -> void:
	var chi := decisore()
	pilota = {"opz": oi, "dests": R.destinazioni(chi, oi), "dest": -1, "finao": true}
	var ev := {}
	for n in pilota["dests"]:
		var info: Dictionary = pilota["dests"][n]
		var c: float = float(info["carb"])
		var nd: Dictionary = Dati.nodi[int(n)]
		if nd.has("sito"):
			ev[int(n)] = ORO
		elif nd["t"] == "lagrange" or nd.has("nome"):
			ev[int(n)] = CIANO.lerp(ROSSO, clamp(c / 14.0, 0.0, 1.0))
	mappa.evidenziati = ev
	mappa.percorso = []
	mappa.ridisegna()
	sporco = true

# ============================================================================ disegno
func _ridisegna() -> void:
	for c in radice.get_children():
		c.queue_free()
	var vp := get_viewport_rect().size
	var w := vp.x
	var h := vp.y
	match schermo:
		"menu":
			mappa.visible = false
			_menu(w, h)
		"nuova":
			mappa.visible = false
			_schermo_nuova(w, h)
		"sala":
			mappa.visible = false
			_sala(w, h)
		"entra":
			mappa.visible = false
			_entra(w, h)
		"partita":
			mappa.visible = true
			_partita(w, h)
	if overlay != "":
		_overlay(w, h)
	if banner != "":
		var bw: float = min(w - 40, 900)
		var b := _pan(radice, (w - bw) / 2, 70, bw, 50, Color(0.12, 0.02, 0.12, 0.95), MAGENTA, 2, 10)
		_lab(b, 14, 10, bw - 28, banner, 20, TESTO, font_m, HORIZONTAL_ALIGNMENT_CENTER)

func _stile(sf: Color, bordo: Color, spess: int, rag: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = sf
	s.border_color = bordo
	s.set_border_width_all(spess)
	s.set_corner_radius_all(rag)
	return s

func _pan(padre: Control, x: float, y: float, w: float, h: float, sf: Color, bordo: Color, spess := 2, rag := 8) -> Panel:
	var p := Panel.new()
	p.position = Vector2(x, y)
	p.size = Vector2(w, h)
	p.add_theme_stylebox_override("panel", _stile(sf, bordo, spess, rag))
	padre.add_child(p)
	return p

func _lab(padre: Control, x: float, y: float, w: float, testo: String, dim := 18, col := TESTO, f: Font = null, allinea := HORIZONTAL_ALIGNMENT_LEFT, a_capo := false) -> Label:
	var l := Label.new()
	# prima il modo di andare a capo, poi il testo: altrimenti l'etichetta si allarga sul testo intero
	if a_capo:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.custom_minimum_size = Vector2(w, 0)
	l.horizontal_alignment = allinea
	l.add_theme_font_size_override("font_size", dim)
	l.add_theme_color_override("font_color", col)
	if f:
		l.add_theme_font_override("font", f)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = Vector2(x, y)
	l.size = Vector2(w, 0)
	l.text = testo
	padre.add_child(l)
	return l

func _rtl(padre: Control, x: float, y: float, w: float, h: float, testo: String, dim := 18) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.position = Vector2(x, y)
	r.size = Vector2(w, h)
	r.bbcode_enabled = true
	r.scroll_active = false
	r.fit_content = false
	r.add_theme_font_size_override("normal_font_size", dim)
	r.add_theme_font_size_override("bold_font_size", dim)
	r.add_theme_font_override("normal_font", font_b)
	r.add_theme_font_override("bold_font", font_m)
	r.add_theme_color_override("default_color", TESTO)
	r.text = testo
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(r)
	return r

func _btn(padre: Control, x: float, y: float, w: float, h: float, testo: String, cb: Callable, sf := BTN, dim := 17, attivo := true, bordo := CIANO) -> Button:
	var b := Button.new()
	b.position = Vector2(x, y)
	b.size = Vector2(w, h)
	b.text = testo
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.add_theme_font_override("font", font_m)
	b.add_theme_font_size_override("font_size", dim)
	b.add_theme_color_override("font_color", TESTO)
	b.add_theme_color_override("font_disabled_color", Color(0.55, 0.53, 0.7))
	b.add_theme_stylebox_override("normal", _stile(sf, bordo.darkened(0.3), 2, 8))
	b.add_theme_stylebox_override("hover", _stile(sf.lightened(0.15), bordo, 2, 8))
	b.add_theme_stylebox_override("pressed", _stile(sf.darkened(0.2), bordo, 2, 8))
	b.add_theme_stylebox_override("disabled", _stile(Color(0.12, 0.11, 0.2), Color(0.25, 0.24, 0.35), 2, 8))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.disabled = not attivo
	b.pressed.connect(cb)
	padre.add_child(b)
	return b

func _img(padre: Control, x: float, y: float, w: float, h: float, percorso: String) -> TextureRect:
	var t := TextureRect.new()
	t.position = Vector2(x, y)
	t.size = Vector2(w, h)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists(percorso):
		t.texture = load(percorso)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(t)
	return t

## carta cliccabile: la carta stessa è il comando
func _carta(padre: Control, x: float, y: float, w: float, c: Dictionary, cb: Callable) -> Control:
	var h := w * 1.53
	var b := Button.new()
	b.position = Vector2(x, y)
	b.size = Vector2(w, h)
	b.flat = true
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("normal", _stile(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 6))
	b.add_theme_stylebox_override("hover", _stile(Color(1, 1, 1, 0.08), CIANO, 3, 6))
	b.add_theme_stylebox_override("pressed", _stile(Color(1, 1, 1, 0.12), ORO, 3, 6))
	b.pressed.connect(cb)
	padre.add_child(b)
	var t := _img(b, 0, 0, w, h, Dati.immagine(c))
	return b

# ---------------------------------------------------------------------------- menu
func _sfondo(w: float, h: float) -> void:
	var t := _img(radice, 0, 0, w, h, "res://assets/img/mappa/mappa_piccola.webp")
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var v := ColorRect.new()
	v.color = Color(0.02, 0.01, 0.06, 0.72)
	v.size = Vector2(w, h)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radice.add_child(v)

func _menu(w: float, h: float) -> void:
	_sfondo(w, h)
	var vert := h > w
	var lato: float = min(h * 0.72, w * 0.46) if not vert else min(w * 0.7, h * 0.4)
	var cx: float = w * 0.27 - lato / 2 if not vert else (w - lato) / 2
	var cy: float = (h - lato) / 2 - 20 if not vert else 40.0
	var cop := _pan(radice, cx - 6, cy - 6, lato + 12, lato + 12, Color(0, 0, 0, 0.6), ARANCIO, 2, 10)
	_img(cop, 6, 6, lato, lato, "res://assets/img/copertina.webp")
	var bw := 470.0
	var x: float = w * 0.56 if not vert else (w - bw) / 2
	var y: float = h * 0.2 if not vert else cy + lato + 40
	if not vert:
		_lab(radice, x, y - 90, bw + 200, "Corsa allo sfruttamento del sistema solare", 24, ARANCIO, font_m)
		_lab(radice, x, y - 56, bw + 200, "Conversione digitale con calcolo automatico di masse, carburante, percorsi e regole.", 17, GRIGIO, null, HORIZONTAL_ALIGNMENT_LEFT, true)
	var bh := 58.0
	_btn(radice, x, y, bw, bh, "Nuova partita", func(): schermo = "nuova"; sporco = true, BTN, 24, true, ARANCIO)
	y += bh + 14
	_btn(radice, x, y, bw, bh, "Riprendi la partita salvata", _riprendi, BTN, 22, salvato != "", ARANCIO)
	y += bh + 14
	_btn(radice, x, y, bw, bh, "Tutorial: la prima missione su Marte", _avvia_tutorial, Color("214a2a"), 21, true, VERDE)
	y += bh + 14
	_btn(radice, x, y, bw, bh, "Entra in una partita online", func(): schermo = "entra"; sporco = true, BTN, 22, true, CIANO)
	y += bh + 14
	_btn(radice, x, y, bw, bh, "Regolamento completo", func(): overlay = "regole"; pagina_regole = 0; sporco = true, BTN, 22, true, CIANO)
	_lab(radice, 0, h - 36, w, "High Frontier 4 All di Phil Eklund (Ion Game Design / Sierra Madre Games). Conversione digitale per la ludoteca.", 15, GRIGIO, null, HORIZONTAL_ALIGNMENT_CENTER)

func _nome_tipo(t: String) -> String:
	return {"umano": "Su questo schermo", "ia": "Computer", "telefono": "Smartphone (QR)", "casa": "Online da casa"}.get(t, t)

func _schermo_nuova(w: float, h: float) -> void:
	_sfondo(w, h)
	var pw: float = min(w - 40, 1200)
	var ph: float = min(h - 60, 820)
	var px := (w - pw) / 2
	var py := (h - ph) / 2
	var p := _pan(radice, px, py, pw, ph, PANNELLO, ARANCIO, 2, 14)
	_lab(p, 0, 18, pw, "NUOVA PARTITA", 32, Color("ffe7b0"), font_t, HORIZONTAL_ALIGNMENT_CENTER)
	_lab(p, 30, 80, pw - 60, "Da 2 a 5 giocatori. Ognuno riceve a caso una carta equipaggio e ne sceglie il lato (la fazione); puoi anche sceglierla tu. I posti del computer giocano da soli; quelli «Smartphone» e «Online da casa» entrano con il codice della stanza o il QR code.", 17, GRIGIO, null, HORIZONTAL_ALIGNMENT_LEFT, true)
	var y := 150.0
	for i in posti_cfg.size():
		var cfg: Dictionary = posti_cfg[i]
		var riga := _pan(p, 30, y, pw - 60, 64, PANNELLO2, Color(0.3, 0.25, 0.5), 1, 8)
		_lab(riga, 14, 18, 40, str(i + 1), 22, ORO, font_t)
		var le := LineEdit.new()
		le.position = Vector2(60, 12)
		le.size = Vector2(220, 40)
		le.text = cfg["nome"]
		le.placeholder_text = "nome"
		le.max_length = 14
		le.add_theme_font_size_override("font_size", 19)
		var ii := i
		le.text_changed.connect(func(t): posti_cfg[ii]["nome"] = t)
		riga.add_child(le)
		var tipi := ["umano", "ia", "telefono", "casa"]
		var tx := 295.0
		for tp in tipi:
			var tt: String = tp
			_btn(riga, tx, 12, 150, 40, _nome_tipo(tp), func(): posti_cfg[ii]["tipo"] = tt; sporco = true, BTN_OP if cfg["tipo"] == tp else BTN, 15, true, ORO if cfg["tipo"] == tp else CIANO)
			tx += 156
		var eq_txt := "Equipaggio a caso"
		if cfg.get("eq", "") != "":
			var e: Dictionary = Dati.equipaggi[cfg["eq"]][cfg.get("lato", "a") if cfg.get("lato", "") != "" else "a"]
			eq_txt = Testi.nome_carta(e["nome"])
		_btn(riga, tx + 6, 12, pw - 60 - tx - 20, 40, eq_txt, func(): _cicla_equipaggio(ii), BTN, 15, true, VERDE)
		y += 72
	var by := y + 6
	_btn(p, 30, by, 220, 44, "+ Giocatore", func(): if posti_cfg.size() < 5: posti_cfg.append({"nome": "", "tipo": "ia", "eq": "", "lato": ""}); sporco = true, BTN, 17, posti_cfg.size() < 5)
	_btn(p, 260, by, 220, 44, "- Giocatore", func(): if posti_cfg.size() > 2: posti_cfg.pop_back(); sporco = true, BTN, 17, posti_cfg.size() > 2)
	_btn(p, 500, by, 300, 44, "Durata: %d cicli solari (%d anni)" % [opz_cicli, opz_cicli * 12], func(): opz_cicli = 4 if opz_cicli == 2 else (3 if opz_cicli == 4 else 2); sporco = true, BTN, 16)
	_btn(p, 810, by, pw - 840, 44, "Segnalini Eroismo: %s" % ("sì" if opz_eroismi else "no"), func(): opz_eroismi = not opz_eroismi; sporco = true, BTN, 16)
	var online := false
	for cfg in posti_cfg:
		if cfg["tipo"] in ["telefono", "casa"]:
			online = true
	_lab(p, 30, by + 60, pw - 60, "La partita standard dura 4 cicli solari (48 anni). Gli Eroismi si usano solo con 3 o più giocatori.", 16, GRIGIO, null, HORIZONTAL_ALIGNMENT_LEFT, true)
	_btn(p, 30, ph - 76, 200, 54, "Indietro", func(): schermo = "menu"; sporco = true, BTN, 20)
	if online:
		_btn(p, pw - 430, ph - 76, 400, 54, "Crea la stanza online", _crea_stanza, BTN_OP, 22, true, ORO)
	else:
		_btn(p, pw - 330, ph - 76, 300, 54, "Inizia la partita", _nuova_partita, BTN_OP, 22, true, ORO)

func _cicla_equipaggio(i: int) -> void:
	var lista := [""]
	var ids := Dati.equipaggi.keys()
	ids.sort()
	for id in ids:
		lista.append(id + ":a")
		lista.append(id + ":b")
	var cur: String = posti_cfg[i].get("eq", "")
	if cur != "":
		cur += ":" + posti_cfg[i].get("lato", "a")
	var k := (lista.find(cur) + 1) % lista.size()
	var v: String = lista[k]
	if v == "":
		posti_cfg[i]["eq"] = ""
		posti_cfg[i]["lato"] = ""
	else:
		posti_cfg[i]["eq"] = v.get_slice(":", 0)
		posti_cfg[i]["lato"] = v.get_slice(":", 1)
		# niente doppioni
		for j in posti_cfg.size():
			if j != i and posti_cfg[j].get("eq", "") == posti_cfg[i]["eq"]:
				posti_cfg[j]["eq"] = ""
				posti_cfg[j]["lato"] = ""
	sporco = true

func _sala(w: float, h: float) -> void:
	_sfondo(w, h)
	var pw: float = min(w - 40, 1200)
	var ph: float = min(h - 60, 820)
	var px := (w - pw) / 2
	var py := (h - ph) / 2
	var p := _pan(radice, px, py, pw, ph, PANNELLO, ARANCIO, 2, 14)
	_lab(p, 0, 18, pw, "STANZA ONLINE", 32, Color("ffe7b0"), font_t, HORIZONTAL_ALIGNMENT_CENTER)
	if rete.codice == "":
		_lab(p, 0, 120, pw, "Preparo la stanza..." if rete.web else "Le stanze online funzionano nella versione web.", 22, GRIGIO, null, HORIZONTAL_ALIGNMENT_CENTER)
		_btn(p, 30, ph - 76, 200, 54, "Indietro", func(): schermo = "nuova"; sporco = true, BTN, 20)
		return
	_lab(p, 30, 80, pw - 60, "Codice della stanza: %s" % rete.codice, 30, ORO, font_t)
	_lab(p, 30, 130, pw * 0.55, "Smartphone: inquadra il QR code (o apri il link) e scegli il tuo posto. Sul telefono vedi la tua mano, le tue pile e tutte le scelte; la mappa resta su questo schermo.", 17, TESTO, null, HORIZONTAL_ALIGNMENT_LEFT, true)
	_lab(p, 30, 210, pw * 0.55, rete.url_tel, 16, CIANO)
	_lab(p, 30, 240, pw * 0.55, "Da casa (gioco completo con la mappa): %s" % rete.url_casa, 16, GRIGIO)
	_qr(p, pw - 330, 90, 300, rete.url_tel)
	var y := 300.0
	for i in posti_cfg.size():
		var cfg: Dictionary = posti_cfg[i]
		var stato := ""
		if cfg["tipo"] in ["telefono", "casa"]:
			stato = ("seduto: " + str(stanza_posti[i]["nome"])) if stanza_posti.has(i) else "in attesa..."
		else:
			stato = _nome_tipo(cfg["tipo"])
		var riga := _pan(p, 30, y, pw * 0.6, 50, PANNELLO2, Color(0.3, 0.25, 0.5), 1, 8)
		_lab(riga, 14, 12, 300, "%d. %s" % [i + 1, cfg["nome"] if cfg["nome"] != "" else "(libero)"], 19, TESTO, font_m)
		_lab(riga, 320, 12, pw * 0.6 - 330, stato, 17, VERDE if stanza_posti.has(i) else GRIGIO)
		y += 56
	_btn(p, 30, ph - 76, 200, 54, "Indietro", func(): schermo = "nuova"; sporco = true, BTN, 20)
	_btn(p, pw - 330, ph - 76, 300, 54, "Inizia la partita", _nuova_partita, BTN_OP, 22, true, ORO)

func _qr(padre: Control, x: float, y: float, lato: float, testo: String) -> void:
	var bits := rete.qr(testo)
	var n := int(sqrt(float(bits.length())))
	if n <= 0:
		return
	var sf := ColorRect.new()
	sf.color = Color.WHITE
	sf.position = Vector2(x, y)
	sf.size = Vector2(lato, lato)
	padre.add_child(sf)
	var img := Image.create(n + 2, n + 2, false, Image.FORMAT_RGB8)
	img.fill(Color.WHITE)
	for yy in n:
		for xx in n:
			if bits[yy * n + xx] == "1":
				img.set_pixel(xx + 1, yy + 1, Color.BLACK)
	var t := TextureRect.new()
	t.texture = ImageTexture.create_from_image(img)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.position = Vector2(x + 6, y + 6)
	t.size = Vector2(lato - 12, lato - 12)
	padre.add_child(t)

func _entra(w: float, h: float) -> void:
	_sfondo(w, h)
	var pw: float = min(w - 40, 760)
	var ph := 460.0
	var p := _pan(radice, (w - pw) / 2, (h - ph) / 2, pw, ph, PANNELLO, ARANCIO, 2, 14)
	_lab(p, 0, 18, pw, "ENTRA IN UNA PARTITA", 28, Color("ffe7b0"), font_t, HORIZONTAL_ALIGNMENT_CENTER)
	_lab(p, 30, 90, 200, "Codice stanza", 18, GRIGIO)
	var le := LineEdit.new()
	le.position = Vector2(230, 80)
	le.size = Vector2(200, 46)
	le.text = ospite_codice
	le.max_length = 4
	le.add_theme_font_size_override("font_size", 24)
	le.text_changed.connect(func(t): ospite_codice = t.to_upper())
	p.add_child(le)
	_lab(p, 30, 160, 200, "Il tuo nome", 18, GRIGIO)
	var ln := LineEdit.new()
	ln.position = Vector2(230, 150)
	ln.size = Vector2(300, 46)
	ln.text = ospite_nome
	ln.max_length = 14
	ln.add_theme_font_size_override("font_size", 22)
	ln.text_changed.connect(func(t): ospite_nome = t)
	p.add_child(ln)
	_lab(p, 30, 220, pw - 60, ospite_stato if ospite_stato != "seduto" else "Sei seduto: aspetta che chi ha creato la stanza avvii la partita.", 17, ORO, null, HORIZONTAL_ALIGNMENT_LEFT, true)
	_btn(p, 30, ph - 76, 200, 54, "Indietro", func(): schermo = "menu"; sporco = true, BTN, 20)
	_btn(p, pw - 300, ph - 76, 270, 54, "Entra", func():
		ospite = true
		rete.salva("hf4_nome", ospite_nome)
		ospite_stato = "Entro..."
		rete.entra(ospite_codice, ospite_nome if ospite_nome != "" else "Ospite")
		sporco = true, BTN_OP, 22, ospite_codice.length() == 4, ORO)

# ---------------------------------------------------------------------------- partita
func _partita(w: float, h: float) -> void:
	if h > w:
		_partita_verticale(w, h)
		return
	var alto := 58.0
	var sin := 300.0
	var des := 420.0
	var basso := 230.0
	if w < 1300:
		sin = 0.0
	mappa.position = Vector2(sin, alto)
	mappa.size = Vector2(w - sin - des, h - alto - basso)
	mappa.R = R
	_barra_alta(w, alto)
	if sin > 0:
		_colonna_sinistra(0, alto, sin, h - alto - basso)
	_pannello_destro(w - des, alto, des, h - alto)
	_barra_bassa(0, h - basso, w - des, basso)
	_info_mappa(sin + 10, alto + 10)

## schermo verticale (tablet in piedi): mappa in alto, sotto giocatori e mercato a sinistra, plancia a destra
func _partita_verticale(w: float, h: float) -> void:
	var alto := 104.0
	var mh: float = min(w * 0.62, h * 0.42)
	var basso := 200.0
	mappa.position = Vector2(0, alto)
	mappa.size = Vector2(w, mh)
	mappa.R = R
	_barra_alta(w, alto)
	var y0 := alto + mh
	var sin := 340.0
	_colonna_sinistra(0, y0, sin, h - y0 - basso)
	_pannello_destro(sin, y0, w - sin, h - y0)
	_barra_bassa(0, h - basso, sin, basso)
	_info_mappa(10, alto + 10)

func _barra_alta(w: float, h: float) -> void:
	var b := _pan(radice, 0, 0, w, h, Color(0.04, 0.03, 0.1, 0.97), Color(0.3, 0.2, 0.5), 0, 0)
	_lab(b, 14, 14, 270, "HIGH FRONTIER", 22, Color("ffe7b0"), font_t)
	var s := R.s
	var anni_tot := int(s["dischi"]) * 12 - int(s["sole"])
	_lab(b, 290, 6, 170, "Anno %d" % s["anno"], 22, TESTO, font_m)
	_lab(b, 290, 32, 200, "ancora %d anni" % anni_tot, 15, GRIGIO)
	# ciclo solare
	var cx := 470.0
	for i in 12:
		var st: String = Dati.STAGIONE[i]
		var col: Color = {"blu": Color("2f8fdc"), "giallo": Color("e8c531"), "rosso": Color("c2246b")}[st]
		var r := ColorRect.new()
		r.position = Vector2(cx + i * 22, 14)
		r.size = Vector2(18, 18)
		r.color = col if i == int(s["sole"]) else col.darkened(0.55)
		b.add_child(r)
		if i in Dati.CASELLE_EVENTO:
			var e := ColorRect.new()
			e.position = Vector2(cx + i * 22 - 3, 10)
			e.size = Vector2(2, 26)
			e.color = Color(1, 1, 1, 0.6)
			b.add_child(e)
	_lab(b, cx, 34, 270, "stagione %s%s" % [Dati.NOME_STAGIONE[R.stagione()], " · ANARCHIA" if s["anarchia"] else ""], 14, ROSSO if s["anarchia"] else GRIGIO)
	_lab(b, cx + 275, 8, 160, "Dischi di anzianità: %d" % s["dischi"], 15, GRIGIO)
	var chi := decisore()
	var testo := "Partita finita" if s["fine"] else ("Asta: offre %s" % R.g(chi)["nome"] if s["fase"] == "asta" else "Turno di %s" % R.g(chi)["nome"])
	_lab(b, cx + 275, 30, 330, testo, 17, Dati.COLORI[R.g(max(chi, 0))["colore"]] if chi >= 0 else TESTO, font_m)
	var bx := w - 520
	var by := 10.0
	if h > 80:
		bx = w - 520
		by = h - 46
	_btn(b, bx, by, 120, 38, "Regole", func(): overlay = "regole"; sporco = true, BTN, 16)
	_btn(b, bx + 126, by, 120, 38, "Consigli", func(): overlay = "consigli"; sporco = true, BTN, 16)
	_btn(b, bx + 252, by, 120, 38, "Diario", func(): overlay = "diario"; sporco = true, BTN, 16)
	_btn(b, bx + 378, by, 130, 38, "Menu", func(): overlay = "menu"; sporco = true, BTN, 16)

func _colonna_sinistra(x: float, y: float, w: float, h: float) -> void:
	var p := _pan(radice, x, y, w, h, PANNELLO, Color(0.3, 0.2, 0.5), 0, 0)
	_lab(p, 12, 8, w - 24, "GIOCATORI", 16, ARANCIO, font_t)
	var yy := 36.0
	var n: int = R.s["giocatori"].size()
	var rh: float = min(92.0, (h * 0.52 - 40) / n)
	for i in n:
		var g: Dictionary = R.g(i)
		var col: Color = Dati.COLORI[g["colore"]]
		var att := i == decisore()
		var r := _pan(p, 8, yy, w - 16, rh - 6, Color(0.1, 0.08, 0.2, 0.95) if not att else Color(0.2, 0.12, 0.3), col if att else col.darkened(0.5), 2 if att else 1, 8)
		var pt := R.punteggio(i)
		_lab(r, 10, 4, w - 120, g["nome"] + ("  (computer)" if tipo_g(i) == "ia" else ""), 18, col, font_m)
		_lab(r, w - 120, 4, 90, "%d PV" % pt["totale"], 18, ORO, font_m, HORIZONTAL_ALIGNMENT_RIGHT)
		var eq: Dictionary = Dati.equipaggi[g["eq"]][g["lato"]]
		_lab(r, 10, 28, w - 36, "%s · %d Aqua · mano %d" % [Testi.nome_carta(eq["nome"]), g["aqua"], g["mano"].size()], 14, GRIGIO)
		if rh > 70:
			_lab(r, 10, 48, w - 36, "claim %d · fabbriche %d · colonie %d · glorie %d" % [pt["claim"], pt["fabbriche"], pt["colonie"], g["glorie"].size()], 14, GRIGIO)
		var bb := Button.new()
		bb.flat = true
		bb.position = Vector2.ZERO
		bb.size = r.size
		var ii := i
		bb.pressed.connect(func(): vista_g = ii; sporco = true)
		r.add_child(bb)
		yy += rh
	# mercato dei brevetti: la prima carta di ogni mazzo (cliccala per l'asta)
	_lab(p, 12, yy + 4, w - 24, "BREVETTI IN CIMA AI MAZZI", 14, ARANCIO, font_t)
	yy += 28
	var cw: float = min((w - 32) / 3.0, (h - yy - 10) / 2.0 / 1.53)
	var i := 0
	for m in Dati.MAZZI:
		if R.s["mazzi"][m].is_empty():
			i += 1
			continue
		var id: String = R.s["mazzi"][m][0]
		var cx := 10 + (i % 3) * (cw + 6)
		var cy := yy + (i / 3) * (cw * 1.53 + 6)
		var mm: String = m
		_carta(p, cx, cy, cw, {"c": id, "l": "w"}, func(): overlay = "carta"; overlay_dati = {"id": id, "l": "w", "mazzo": mm}; sporco = true)
		i += 1

func _info_mappa(x: float, y: float) -> void:
	if info_nodo < 0:
		return
	var nd: Dictionary = Dati.nodi[info_nodo]
	var righe := [Dati.nome_nodo(info_nodo)]
	if nd.has("sito"):
		var si: Dictionary = nd["sito"]
		var ic := []
		if si.get("atm", false):
			ic.append("atmosferico")
		if si.get("astro", false):
			ic.append("astrobiologia")
		if si.get("sub", false):
			ic.append("oceano sotterraneo")
		if si.get("push", false):
			ic.append("Powersat")
		if si.get("sin", "") != "":
			ic.append("cometa sinodica (stagione %s)" % si["sin"])
		righe.append("Dimensione %d · tipo %s (%s) · idratazione %d%s" % [si["sz"], si["sp"], Dati.NOME_SPETTRO[si["sp"]], si["idr"], (" · " + ", ".join(ic)) if not ic.is_empty() else ""])
		var st := R.sito_info(info_nodo)
		if int(st["claim"]) >= 0:
			righe.append("Claim di %s%s%s" % [R.g(int(st["claim"]))["nome"], " con fabbrica" if st["fab"] else "", " e colonia" if st["col"] else ""])
		elif st["bust"]:
			righe.append("Sito sterile")
	righe.append("Zona %s (modificatore %+d)" % [Dati.ZONE[int(nd["z"])], Dati.MOD_ZONA[int(nd["z"])]])
	if not pilota.is_empty() and pilota["dests"].has(info_nodo):
		var d: Dictionary = pilota["dests"][info_nodo]
		righe.append("Raggiungibile: %d accensioni, %d passi di carburante, %d pericoli%s" % [d["accensioni"], d["carb"], d["pericoli"], (" · " + d["via"]) if d["via"] != "" else ""])
	var w := 560.0
	var p := _pan(radice, x, y, w, 26 + righe.size() * 24, Color(0.03, 0.02, 0.08, 0.88), ARANCIO, 1, 8)
	for i in righe.size():
		_lab(p, 12, 8 + i * 24, w - 24, righe[i], 17 if i == 0 else 15, ORO if i == 0 else TESTO, font_m if i == 0 else null)

## plancia del giocatore e comandi
func _pannello_destro(x: float, y: float, w: float, h: float) -> void:
	var p := _pan(radice, x, y, w, h, PANNELLO, Color(0.3, 0.2, 0.5), 0, 0)
	var g: Dictionary = R.g(vista_g)
	var col: Color = Dati.COLORI[g["colore"]]
	var eq: Dictionary = Dati.equipaggi[g["eq"]][g["lato"]]
	_lab(p, 12, 8, w - 24, "PLANCIA DI " + str(g["nome"]).to_upper(), 16, col, font_t)
	_lab(p, 12, 34, w - 24, "%s (%s) · %d Aqua" % [Testi.nome_carta(eq["nome"]), Testi.IDEOLOGIE.get(eq["ideologia"], ""), g["aqua"]], 16, TESTO, font_m)
	var priv: String = Dati.PRIVILEGI.get(R.privilegio(vista_g), "")
	_lab(p, 12, 58, w - 24, priv, 14, GRIGIO, null, HORIZONTAL_ALIGNMENT_LEFT, true)
	var righe_priv: int = int(ceil(priv.length() * 6.6 / (w - 24)))
	var yy: float = 64.0 + 21.0 * max(1, righe_priv)
	var cw := 66.0
	for k in Regole.PILE:
		var pl = R.pila(vista_g, k)
		if pl == null:
			continue
		var titolo := "%s · %s" % [Regole.NOME_PILA[k].to_upper(), Dati.nome_nodo(int(pl["pos"]))]
		var extra := ""
		if k == "leo":
			extra = ""
		elif int(pl.get("ft", 0)) > 0:
			extra = "%d serbatoi" % pl["ft"]
		if pl.get("glitch", false):
			extra += "  GUASTO"
		var altezza := 24.0 + cw * 1.53 + 8
		if pl["carte"].is_empty():
			altezza = 30.0
		if k == "razzo":
			altezza += 46
		var box := _pan(p, 8, yy, w - 16, altezza, Color(0.1, 0.08, 0.2), Color(0.35, 0.28, 0.6), 1, 8)
		_lab(box, 8, 2, w - 140, titolo, 14, ARANCIO, font_m)
		_lab(box, w - 150, 2, 130, extra, 14, ROSSO if pl.get("glitch", false) else CIANO, null, HORIZONTAL_ALIGNMENT_RIGHT)
		if pl["carte"].is_empty():
			_lab(box, 140, 4, w - 300, "vuota", 14, GRIGIO)
		var cx := 8.0
		var passo: float = min(cw + 4, (w - 40 - cw) / max(1, pl["carte"].size() - 1)) if pl["carte"].size() > 1 else cw + 4
		for c in pl["carte"]:
			var cc: Dictionary = c
			_carta(box, cx, 24, cw, c, func(): overlay = "carta"; overlay_dati = {"c": cc, "p": vista_g}; sporco = true)
			cx += passo
		if k == "razzo":
			var sec := R.secca(pl)
			var bag := float(pl["bagnata"])
			var carb := R.carburante(vista_g)
			var cl := Dati.classe_peso(bag)
			_lab(box, 8, 24 + cw * 1.53 + 6, w - 32, "Massa secca %d · bagnata %s · carburante %d passi (%s) · classe %s (%+d)" % [sec, Dati.testo_massa(bag), carb,
				"sporcizia" if pl.get("grado", "blu") == "grigio" else "acqua", cl[0], cl[1]], 14, TESTO, null, HORIZONTAL_ALIGNMENT_LEFT, true)
		yy += altezza + 6
	# comandi
	var cy := yy + 4
	if vista_g != decisore() or not io_decido():
		var chi := decisore()
		var msg := ""
		if R.s["fine"]:
			msg = "Partita finita."
		elif chi >= 0 and tipo_g(chi) == "ia":
			msg = "Gioca il computer (%s)..." % R.g(chi)["nome"]
		elif chi >= 0 and tipo_g(chi) in ["telefono", "casa"] and not ospite:
			msg = "%s decide dal suo dispositivo." % R.g(chi)["nome"]
		elif chi >= 0 and chi != vista_g and io_decido():
			_btn(p, 12, cy, w - 24, 50, "Tocca a %s: mostra la sua plancia" % R.g(chi)["nome"], func(): vista_g = chi; sporco = true, BTN_OP, 18, true, ORO)
		elif ospite and inviato:
			msg = "Mossa inviata..."
		_lab(p, 12, cy + 60, w - 24, msg, 17, GRIGIO, null, HORIZONTAL_ALIGNMENT_LEFT, true)
		return
	_comandi(p, 8, cy, w - 16, h - cy - 8)

func _comandi(p: Control, x: float, y: float, w: float, h: float) -> void:
	var lista := Comandi.elenco(R, vista_g)
	if R.s["fase"] == "asta":
		overlay = "asta"
		return
	# pilotaggio
	if not pilota.is_empty():
		_pannello_pilota(p, x, y, w, h)
		return
	var gruppi := {}
	for v in lista:
		if not gruppi.has(v["g"]):
			gruppi[v["g"]] = []
		gruppi[v["g"]].append(v)
	var t: Dictionary = R.s["turno"]
	var yy := y
	_lab(p, x + 4, yy, w, "Operazione %s · razzo %s" % ["fatta" if t["op"] else "da fare", "mosso" if t["mosso"] else ("pronto" if R.pila(vista_g, "razzo") != null else "assente")], 15, GRIGIO)
	yy += 26
	var bh := 46.0
	if gruppi.has("Movimento"):
		_btn(p, x, yy, w, bh, "Pilota il razzo (%d propulsori)" % gruppi["Movimento"].size(), func(): gruppo_aperto = "Movimento"; overlay = "gruppo"; sporco = true, BTN, 18, true, CIANO)
		yy += bh + 6
	if gruppi.has("Operazione"):
		_btn(p, x, yy, w, bh, "Operazione (una per turno): %d possibili" % gruppi["Operazione"].size(), func(): gruppo_aperto = "Operazione"; overlay = "gruppo"; sporco = true, BTN_OP, 18, true, ORO)
		yy += bh + 6
	if gruppi.has("Azioni gratuite"):
		_btn(p, x, yy, w, bh, "Azioni gratuite: %d" % gruppi["Azioni gratuite"].size(), func(): gruppo_aperto = "Azioni gratuite"; overlay = "gruppo"; sporco = true, BTN, 18, true, VERDE)
		yy += bh + 6
	_btn(p, x, yy, w, bh, "Calcolatore di missione", func(): overlay = "calcolatore"; overlay_dati = {}; sporco = true, BTN, 17, true, CIANO)
	yy += bh + 6
	_btn(p, x, max(yy, y + h - bh - 4), w, bh, "Fine turno", func(): _manda({"t": "fine_turno"}), BTN_FINE, 20, true, ORO)

func _pannello_pilota(p: Control, x: float, y: float, w: float, h: float) -> void:
	var chi := decisore()
	var opz := R.opzioni_razzo(chi)
	var oi: int = pilota["opz"]
	if oi >= opz.size():
		pilota = {}
		return
	var o: Dictionary = opz[oi]
	var yy := y
	_lab(p, x + 4, yy, w - 8, "PILOTAGGIO", 16, CIANO, font_t)
	yy += 26
	_lab(p, x + 4, yy, w - 8, "%s\nspinta netta %d · consumo %s per accensione · classe %s" % [o["testo"], o["netta"], R._testo_cons(o["consumo"]), o["classe"]], 15, TESTO, null, HORIZONTAL_ALIGNMENT_LEFT, true)
	yy += 64
	_lab(p, x + 4, yy, w - 8, "Tocca sulla mappa una destinazione cerchiata (oro = siti). Il percorso scelto minimizza carburante, pericoli e accensioni.", 14, GRIGIO, null, HORIZONTAL_ALIGNMENT_LEFT, true)
	yy += 56
	var dest: int = pilota.get("dest", -1)
	if dest >= 0 and pilota["dests"].has(dest):
		var d: Dictionary = pilota["dests"][dest]
		_lab(p, x + 4, yy, w - 8, "Verso %s" % Dati.nome_nodo(dest), 17, ORO, font_m)
		yy += 26
		_lab(p, x + 4, yy, w - 8, "%d accensioni · %d passi di carburante (ne hai %d) · %d pericoli%s" % [d["accensioni"], d["carb"], R.carburante(chi), d["pericoli"], ("\n" + d["via"]) if d["via"] != "" else ""], 15, TESTO, null, HORIZONTAL_ALIGNMENT_LEFT, true)
		yy += 54
		if int(d["pericoli"]) > 0:
			var costo := 3 if R.privilegio(chi) == "finao3" else 4
			_btn(p, x, yy, w, 40, "FINAO sui pericoli (%d Aqua ciascuno): %s" % [costo, "sì" if pilota.get("finao", true) else "no, tiro il dado"], func(): pilota["finao"] = not pilota.get("finao", true); sporco = true, BTN, 15)
			yy += 46
		_btn(p, x, yy, w, 50, "Vola!", func(): _manda({"t": "muovi", "opz": oi, "dest": dest, "finao": pilota.get("finao", true)}), BTN_OP, 22, true, ORO)
		yy += 56
	_lab(p, x + 4, yy, w - 8, "%d destinazioni raggiungibili in questo turno." % pilota["dests"].size(), 14, GRIGIO)
	_btn(p, x, y + h - 50, w, 46, "Annulla", func(): pilota = {}; mappa.evidenziati = {}; mappa.percorso = []; mappa.ridisegna(); sporco = true, BTN, 18)

## mano del giocatore (le carte sono i comandi) e diario
func _barra_bassa(x: float, y: float, w: float, h: float) -> void:
	var p := _pan(radice, x, y, w, h, PANNELLO, Color(0.3, 0.2, 0.5), 0, 0)
	var g: Dictionary = R.g(vista_g)
	_lab(p, 12, 6, 400, "MANO DI %s (%d)" % [str(g["nome"]).to_upper(), g["mano"].size()], 15, ARANCIO, font_t)
	var cw := 118.0
	var mano: Array = g["mano"]
	var area := w * 0.62
	var con_diario := w > 700
	if not con_diario:
		area = w - 20
		cw = min(118.0, (h - 40) / 1.53)
	var passo: float = min(cw + 8, (area - cw) / max(1, mano.size() - 1)) if mano.size() > 1 else cw + 8
	var cx := 12.0
	for id in mano:
		var ii: String = id
		_carta(p, cx, 30, cw, {"c": id, "l": "w"}, func(): overlay = "carta"; overlay_dati = {"id": ii, "l": "w", "mano": true}; sporco = true)
		cx += passo
	if not con_diario:
		return
	# diario
	var dx := w * 0.62 + 20
	var dw := w - dx - 10
	_lab(p, dx, 6, dw, "DIARIO", 15, ARANCIO, font_t)
	var dia: Array = R.s["log"]
	var n: int = min(8, dia.size())
	for i in n:
		var l: Dictionary = dia[dia.size() - n + i]
		_lab(p, dx, 30 + i * 24, dw, "[%d] %s" % [l["a"], l["t"]], 14, TESTO if i == n - 1 else GRIGIO)

# ============================================================================ finestre
func _finestra(w: float, h: float, pw: float, ph: float, titolo: String) -> Panel:
	var v := ColorRect.new()
	v.color = Color(0, 0, 0, 0.55)
	v.size = Vector2(w, h)
	radice.add_child(v)
	var p := _pan(radice, (w - pw) / 2, (h - ph) / 2, pw, ph, PANNELLO, ARANCIO, 2, 14)
	_lab(p, 20, 14, pw - 40, titolo, 24, Color("ffe7b0"), font_t)
	return p

func _overlay(w: float, h: float) -> void:
	match overlay:
		"carta":
			_ov_carta(w, h)
		"gruppo":
			_ov_gruppo(w, h)
		"asta":
			_ov_asta(w, h)
		"regole":
			_ov_regole(w, h)
		"diario":
			_ov_diario(w, h)
		"consigli":
			_ov_consigli(w, h)
		"menu":
			_ov_menu(w, h)
		"fine":
			_ov_fine(w, h)
		"parametro":
			_ov_parametro(w, h)
		"calcolatore":
			_ov_calcolatore(w, h)
		"tutorial":
			_ov_tutorial(w, h)

func _ov_carta(w: float, h: float) -> void:
	var c: Dictionary
	if overlay_dati.has("c"):
		c = overlay_dati["c"]
	else:
		c = {"c": overlay_dati["id"], "l": overlay_dati.get("l", "w")}
	var id: String = c["c"]
	var pw: float = min(w - 40, 1180)
	var ph: float = min(h - 40, 780)
	var p := _finestra(w, h, pw, ph, Dati.nome_carta(c))
	var ih := ph - 150
	var iw := ih / 1.53
	_img(p, 20, 60, iw, ih, Dati.immagine(c))
	if not id.begins_with("EQ"):
		var altro := c.duplicate()
		altro["l"] = "b" if c.get("l", "w") == "w" else "w"
		_lab(p, 20, 60 + ih + 6, iw, "Retro (lato %s): %s" % ["nero, prodotto nello spazio" if altro["l"] == "b" else "bianco, costruito sulla Terra", Dati.nome_carta(altro)], 14, GRIGIO, null, HORIZONTAL_ALIGNMENT_LEFT, true)
		_btn(p, 20, ph - 56, iw, 40, "Gira la carta", func():
			var nc := c.duplicate()
			nc["l"] = altro["l"]
			overlay_dati["c"] = nc
			sporco = true, BTN, 16)
	var tx := 40 + iw
	var tw := pw - tx - 20
	_rtl(p, tx, 60, tw, ph - 200, _descrizione_carta(c), 18)
	# comandi legati alla carta
	var voci := []
	if io_decido() and vista_g == decisore():
		for v in Comandi.elenco(R, vista_g):
			var a: Dictionary = v["a"]
			if v.get("carta", "") == id and c.get("u", -1) == -1:
				voci.append(v)
			elif c.has("u") and (int(a.get("carta", -1)) == int(c["u"]) or (a.has("carte") and a["carte"] is Array and a["carte"].size() == 1 and typeof(a["carte"][0]) != TYPE_DICTIONARY and int(a["carte"][0]) == int(c["u"])) or int(a.get("uid", -2)) == int(c["u"])):
				voci.append(v)
	if overlay_dati.has("mazzo") and io_decido() and vista_g == decisore():
		for v in Comandi.elenco(R, vista_g):
			if v["id"] == "asta_" + overlay_dati["mazzo"]:
				voci = [v]
	var by: float = ph - 70 - 50 * min(voci.size(), 6)
	for i in min(voci.size(), 6):
		var v: Dictionary = voci[i]
		_btn(p, tx, by + i * 50, tw, 44, v["t"], func(): _scegli_voce(v), BTN_OP if v["g"] == "Operazione" else BTN, 16, true, ORO if v["g"] == "Operazione" else CIANO)
	_btn(p, pw - 180, ph - 56, 160, 44, "Chiudi", func(): overlay = ""; sporco = true, BTN, 18)

func _descrizione_carta(c: Dictionary) -> String:
	var d := Dati.lato(c)
	var id: String = c["c"]
	var t := ""
	if id.begins_with("EQ"):
		t += "[b]Equipaggio[/b] · fazione %s · clout %s\n" % [Testi.IDEOLOGIE.get(d["ideologia"], ""), d["clout"]]
		t += "Massa %d · resistenza alle radiazioni %d\n" % [d["massa"], d["rh"]]
		if d["spinta"] is Dictionary:
			var sp: Dictionary = d["spinta"]
			t += "Spinta %d · consumo %s%s%s\n" % [sp["base"], sp["cons"], " · spingibile" if sp["push"] else "", (" · postcombustione %d passi" % sp["ab"]) if int(sp["ab"]) > 0 else ""]
		var piat := []
		for x in d["isru"]:
			piat.append("%s ISRU %d" % [x[0], x[1]])
		t += "Piattaforme: %s\n\n[b]Privilegio:[/b] %s\n\nÈ umano: difende dai reati, ripara i guasti, raccoglie le Glorie. Non si vende né si scarta." % [", ".join(piat), Dati.PRIVILEGI.get(d["privilegio"], "")]
		return t
	var m: String = Dati.carte[id]["mazzo"]
	t += "[b]%s[/b] · lato %s%s\n" % [Dati.NOME_MAZZO1[m], "bianco (Terra)" if c.get("l", "w") == "w" else "nero (spazio)", (" · tipo spettrale %s (%s)" % [Dati.carte[id]["b"]["spec"], Dati.NOME_SPETTRO.get(Dati.carte[id]["b"]["spec"], "")])]
	if m == "radiator":
		t += "Lato leggero: %d therm, massa %d, resistenza %d\nLato pesante: %d therm, massa %d, resistenza %d\n" % [d["leggero"][0], d["leggero"][1], d["leggero"][2], d["pesante"][0], d["pesante"][1], d["pesante"][2]]
	else:
		t += "Massa %d · resistenza alle radiazioni %d\n" % [d["massa"], d["rh"]]
	if d.get("spinta") is Dictionary:
		var sp: Dictionary = d["spinta"]
		t += "[b]Propulsione:[/b] spinta %d · consumo %s per accensione%s%s%s%s%s\n" % [sp["base"], sp["cons"], " · carburante sporcizia" if sp["dirt"] else " · carburante acqua",
			" · spingibile dal Powersat" if sp["push"] else "", (" · postcombustione: %d passi per +1" % sp["ab"]) if int(sp["ab"]) > 0 else "", " · solare" if sp["sol"] else "", (" · %d piroetta gratuita" % sp["pir"]) if int(sp["pir"]) > 0 else ""]
	if d.get("isru") != null:
		t += "[b]Piattaforma:[/b] %s con ISRU %d (prospetta siti con idratazione ≥ %d)\n" % [str(d["isru"][0]).replace("+", " e "), d["isru"][1], d["isru"][1]]
	if d.has("sub"):
		var subt := []
		for ch in str(d["sub"]):
			subt.append(Testi.simbolo_req(ch))
		t += "[b]Fornisce:[/b] %s\n" % ", ".join(subt)
	if d.get("mod") is Dictionary:
		var mo: Dictionary = d["mod"]
		var parti := []
		if mo.get("sol", false):
			parti.append("modificatore solare della zona")
		if int(mo.get("spinta", 0)) != 0:
			parti.append("%+d spinta" % mo["spinta"])
		if mo.get("cons") != null:
			parti.append("consumo ×%s" % mo["cons"])
		if not parti.is_empty():
			t += "[b]Se sostiene il propulsore:[/b] %s\n" % ", ".join(parti)
	t += "[b]Richiede:[/b] %s\n" % Testi.requisiti(d.get("req", []))
	if d.get("vela", false):
		t += "Vela: brucia se entra in un'aerofrenata; immune a brillamenti e fasce di radiazione.\n"
	if d.get("pacman", false):
		t += "Mangia-aria: può raccogliere carburante nelle aerofrenate.\n"
	if d.get("abil", "") != "":
		t += "[b]Abilità:[/b] %s\n" % Testi.ABILITA.get(d["abil"], d["abil"])
	return t

func _scegli_voce(v: Dictionary) -> void:
	var a: Dictionary = v["a"]
	if a.get("t", "") == "scegli_spinta":
		overlay = ""
		_scegli_spinta(int(a["opz"]))
		return
	if v.get("par", "") != "":
		parametro = v
		parametro["valore"] = int(v.get("min", 0)) if v["par"] != "ft" else int(v.get("max", 1))
		overlay = "parametro"
		sporco = true
		return
	overlay = ""
	_manda(a)

func _ov_parametro(w: float, h: float) -> void:
	var v: Dictionary = parametro
	var p := _finestra(w, h, 640, 330, v["t"])
	var val: int = v["valore"]
	_lab(p, 0, 110, 640, str(val), 54, ORO, font_t, HORIZONTAL_ALIGNMENT_CENTER)
	_btn(p, 120, 110, 90, 70, "−", func(): parametro["valore"] = max(int(v["min"]), val - 1); sporco = true, BTN, 34)
	_btn(p, 430, 110, 90, 70, "+", func(): parametro["valore"] = min(int(v["max"]), val + 1); sporco = true, BTN, 34)
	_lab(p, 0, 190, 640, "da %d a %d" % [v["min"], v["max"]], 16, GRIGIO, null, HORIZONTAL_ALIGNMENT_CENTER)
	_btn(p, 30, 250, 200, 54, "Annulla", func(): overlay = ""; sporco = true, BTN, 18)
	_btn(p, 410, 250, 200, 54, "Conferma", func():
		var a: Dictionary = v["a"].duplicate()
		a[{"offerta": "offerta", "valore": "valore", "ft": "ft", "n": "n"}[v["par"]]] = int(parametro["valore"])
		overlay = ""
		_manda(a), BTN_OP, 20, true, ORO)

func _ov_gruppo(w: float, h: float) -> void:
	var lista := []
	for v in Comandi.elenco(R, vista_g):
		if v["g"] == gruppo_aperto:
			lista.append(v)
	var pw: float = min(w - 40, 1400)
	var ph: float = min(h - 40, 900)
	var p := _finestra(w, h, pw, ph, gruppo_aperto.to_upper())
	var colonne := 1 if lista.size() <= 12 else (2 if lista.size() <= 30 else 3)
	var bw := (pw - 40 - (colonne - 1) * 10) / colonne
	var righe_max := int((ph - 150) / 46)
	var dim := 16
	var bh := 40.0
	if lista.size() > righe_max * colonne:
		bh = max(26.0, (ph - 150) / ceil(float(lista.size()) / colonne) - 4)
		dim = 13 if bh < 34 else 15
	for i in lista.size():
		var v: Dictionary = lista[i]
		var col := i % colonne
		var riga := i / colonne
		_btn(p, 20 + col * (bw + 10), 60 + riga * (bh + 4), bw, bh, v["t"], func(): _scegli_voce(v), BTN_OP if v["g"] == "Operazione" else BTN, dim)
	_btn(p, pw - 180, ph - 56, 160, 44, "Chiudi", func(): overlay = ""; sporco = true, BTN, 18)

func _ov_asta(w: float, h: float) -> void:
	if R.s["fase"] != "asta":
		overlay = ""
		return
	var a: Dictionary = R.s["asta"]
	var pw: float = min(w - 40, 980)
	var ph: float = min(h - 40, 640)
	var p := _finestra(w, h, pw, ph, "ASTA PER UN BREVETTO")
	var ih := ph - 140
	_img(p, 20, 60, ih / 1.53, ih, Dati.immagine({"c": a["carta"], "l": "w"}))
	var tx := 40 + ih / 1.53
	var tw := pw - tx - 20
	_rtl(p, tx, 60, tw, 260, "[b]%s[/b]\n%s\n\nAperta da %s. Offerta migliore: [b]%d Aqua[/b] di %s.\nChi apre vince le parità; chi vince paga a chi ha aperto (o alla riserva se vince chi ha aperto). Con 4 o più carte in mano non si può offrire (limite accademico)." % [
		Testi.nome_carta(Dati.carte[a["carta"]]["w"]["nome"]), _descrizione_carta({"c": a["carta"], "l": "w"}).get_slice("\n", 1), R.g(int(a["iniz"]))["nome"], a["offerta"], R.g(int(a["migliore"]))["nome"]], 17)
	var chi := int(a["turno"])
	_lab(p, tx, 330, tw, "Tocca a %s." % R.g(chi)["nome"], 20, Dati.COLORI[R.g(chi)["colore"]], font_m)
	if io_decido():
		var m := R.minimo_asta(chi)
		var v: int = int(overlay_dati.get("offerta", m))
		v = clamp(v, m, int(R.g(chi)["aqua"]))
		overlay_dati["offerta"] = v
		_btn(p, tx, 380, 70, 60, "−", func(): overlay_dati["offerta"] = max(m, v - 1); sporco = true, BTN, 30)
		_lab(p, tx + 80, 386, 120, str(v), 38, ORO, font_t, HORIZONTAL_ALIGNMENT_CENTER)
		_btn(p, tx + 210, 380, 70, 60, "+", func(): overlay_dati["offerta"] = min(int(R.g(chi)["aqua"]), v + 1); sporco = true, BTN, 30)
		_btn(p, tx, ph - 76, 200, 56, "Passa", func(): overlay_dati = {}; _manda({"t": "passa"}), BTN, 20)
		_btn(p, pw - 260, ph - 76, 240, 56, "Offri %d Aqua" % v, func(): overlay_dati = {}; _manda({"t": "offerta", "valore": v}), BTN_OP, 20, m <= int(R.g(chi)["aqua"]), ORO)
	else:
		_lab(p, tx, 390, tw, "In attesa dell'offerta...", 18, GRIGIO)

func _ov_diario(w: float, h: float) -> void:
	var pw: float = min(w - 40, 1300)
	var ph: float = min(h - 40, 900)
	var p := _finestra(w, h, pw, ph, "DIARIO DI BORDO")
	var dia: Array = R.s["log"]
	var righe := int((ph - 130) / 24)
	var pag: int = overlay_dati.get("pag", 0)
	var fine: int = max(0, dia.size() - pag * righe)
	var inizio: int = max(0, fine - righe)
	for i in range(inizio, fine):
		var l: Dictionary = dia[i]
		_lab(p, 20, 60 + (i - inizio) * 24, pw - 40, "[anno %d] %s" % [l["a"], l["t"]], 15, TESTO)
	_btn(p, 20, ph - 56, 200, 44, "Più vecchi", func(): overlay_dati["pag"] = pag + 1; sporco = true, BTN, 16, inizio > 0)
	_btn(p, 230, ph - 56, 200, 44, "Più recenti", func(): overlay_dati["pag"] = max(0, pag - 1); sporco = true, BTN, 16, pag > 0)
	_btn(p, pw - 180, ph - 56, 160, 44, "Chiudi", func(): overlay = ""; overlay_dati = {}; sporco = true, BTN, 18)

func _ov_consigli(w: float, h: float) -> void:
	var pw: float = min(w - 40, 1100)
	var ph: float = min(h - 40, 760)
	var p := _finestra(w, h, pw, ph, "CONSIGLI")
	_rtl(p, 24, 64, pw - 48, ph - 140, Regolamento.consiglio(R, vista_g), 18)
	_btn(p, pw - 180, ph - 56, 160, 44, "Chiudi", func(): overlay = ""; sporco = true, BTN, 18)

func _ov_menu(w: float, h: float) -> void:
	var p := _finestra(w, h, 560, 440, "MENU")
	_btn(p, 40, 80, 480, 54, "Torna alla partita", func(): overlay = ""; sporco = true, BTN, 20)
	_btn(p, 40, 146, 480, 54, "Schermo intero", func(): rete.schermo_intero(); overlay = ""; sporco = true, BTN, 20)
	_btn(p, 40, 212, 480, 54, "Inquadra tutta la mappa", func(): mappa.inquadra_tutto(); mappa.ridisegna(); overlay = ""; sporco = true, BTN, 20)
	_btn(p, 40, 278, 480, 54, "Esci al menu principale (la partita resta salvata)", func():
		overlay = ""
		schermo = "menu"
		R = null
		mappa.visible = false
		sporco = true, BTN_FINE, 18)
	_btn(p, 40, 360, 480, 54, "Chiudi", func(): overlay = ""; sporco = true, BTN, 18)

func _ov_fine(w: float, h: float) -> void:
	var p := _finestra(w, h, min(w - 40, 1000), min(h - 40, 720), "FINE DELLA PARTITA")
	var pw: float = min(w - 40, 1000)
	var cl := R.classifica()
	var y := 70.0
	for k in cl.size():
		var i: int = cl[k][0]
		var pt := R.punteggio(i)
		var g: Dictionary = R.g(i)
		_lab(p, 30, y, pw - 60, "%d. %s — %d PV" % [k + 1, g["nome"], pt["totale"]], 26, Dati.COLORI[g["colore"]], font_m)
		_lab(p, 60, y + 36, pw - 90, "gettoni %d (claim %d, fabbriche %d, colonie %d, razzo %d) · borsa delle fabbriche %d · colonie %d · glorie %d · eroismi %d · Aqua %d" % [
			pt["gettoni"], pt["claim"], pt["fabbriche"], pt["colonie"], pt["razzo"], pt["bonus_fabbriche"], pt["bonus_colonie"], pt["glorie"], pt["eroi"], pt["aqua"]], 15, GRIGIO, null, HORIZONTAL_ALIGNMENT_LEFT, true)
		y += 92
	_btn(p, 30, min(h - 40, 720) - 70, 280, 50, "Guarda la mappa", func(): overlay = ""; sporco = true, BTN, 18)
	_btn(p, pw - 310, min(h - 40, 720) - 70, 280, 50, "Menu principale", func(): overlay = ""; schermo = "menu"; R = null; sporco = true, BTN_OP, 18, true, ORO)

func _ov_regole(w: float, h: float) -> void:
	var pw: float = min(w - 40, 1300)
	var ph: float = min(h - 40, 920)
	var cap := Regolamento.CAPITOLI
	pagina_regole = clamp(pagina_regole, 0, cap.size() - 1)
	var p := _finestra(w, h, pw, ph, "REGOLAMENTO · %d/%d · %s" % [pagina_regole + 1, cap.size(), cap[pagina_regole][0]])
	# indice a sinistra
	var iw := 300.0
	var righe: int = cap.size()
	var rh: float = min(30.0, (ph - 140) / righe)
	for i in righe:
		var ii := i
		_btn(p, 16, 60 + i * rh, iw, rh - 3, cap[i][0], func(): pagina_regole = ii; sporco = true, BTN_OP if i == pagina_regole else BTN, 13 if rh < 28 else 14)
	_rtl(p, iw + 36, 60, pw - iw - 56, ph - 130, cap[pagina_regole][1], 19 if str(cap[pagina_regole][1]).length() < 2300 else 17)
	_btn(p, iw + 36, ph - 56, 180, 44, "Indietro", func(): pagina_regole = max(0, pagina_regole - 1); sporco = true, BTN, 16, pagina_regole > 0)
	_btn(p, iw + 226, ph - 56, 180, 44, "Avanti", func(): pagina_regole = min(cap.size() - 1, pagina_regole + 1); sporco = true, BTN, 16, pagina_regole < cap.size() - 1)
	_btn(p, pw - 180, ph - 56, 160, 44, "Chiudi", func(): overlay = ""; sporco = true, BTN, 18)

## calcolatore di missione: accensioni e turni dal razzo (o da LEO) a un sito
func _ov_calcolatore(w: float, h: float) -> void:
	var pw: float = min(w - 40, 1200)
	var ph: float = min(h - 40, 860)
	var p := _finestra(w, h, pw, ph, "CALCOLATORE DI MISSIONE")
	var pos := Dati.leo
	var raz = R.pila(vista_g, "razzo")
	if raz != null:
		pos = int(raz["pos"])
	_lab(p, 24, 60, pw - 48, "Da %s: accensioni minime (sostando negli incroci per cambiare direzione) e anni di viaggio verso i siti. Tocca un sito per vederlo sulla mappa." % Dati.nome_nodo(pos), 16, GRIGIO, null, HORIZONTAL_ALIGNMENT_LEFT, true)
	var dist := IA.distanze(pos)
	var isru := IA.migliore_isru(R, vista_g)
	var lista := []
	for n in Dati.siti:
		if not dist.has(n):
			continue
		var st := R.sito_info(n)
		if int(st["claim"]) >= 0 or st["bust"]:
			continue
		var si: Dictionary = Dati.nodi[n]["sito"]
		lista.append([dist[n][0], dist[n][1], n, si])
	lista.sort_custom(func(a, b): return [a[0], a[1]] < [b[0], b[1]])
	var colonne := 2
	var righe := int((ph - 170) / 34)
	var bw := (pw - 58) / colonne
	for i in min(lista.size(), righe * colonne):
		var x: Array = lista[i]
		var si: Dictionary = x[3]
		var n: int = x[2]
		var ok_isru := isru <= R.idratazione(vista_g, n)
		var testo := "%s · %s acc. · %d anni · %d%s idr %d%s" % [si["it"], Dati.testo_massa(float(x[0])), x[1] + 1, si["sz"], si["sp"], si["idr"], "" if ok_isru else " (ISRU insufficiente)"]
		_btn(p, 24 + (i % colonne) * (bw + 10), 110 + (i / colonne) * 34, bw, 30, testo, func(): info_nodo = n; mappa.sel = n; mappa.centra(n, 0.45); overlay = ""; sporco = true, BTN if ok_isru else Color(0.15, 0.1, 0.2), 14)
	_btn(p, pw - 180, ph - 56, 160, 44, "Chiudi", func(): overlay = ""; sporco = true, BTN, 18)

# ============================================================================ tutorial
func _avvia_tutorial() -> void:
	var st := Tutorial.prepara()
	R = Regole.new(st)
	tutorial = true
	tut_passo = 0
	_inizia_partita()
	overlay = "tutorial"
	sporco = true

func _tut_dopo(a: Dictionary) -> void:
	var passi := Tutorial.PASSI
	if tut_passo < passi.size():
		var atteso: String = passi[tut_passo].get("attesa", "")
		if atteso != "" and str(a.get("t", "")) == atteso:
			tut_passo += 1
			overlay = "tutorial"
	sporco = true

func _ov_tutorial(w: float, h: float) -> void:
	var passi := Tutorial.PASSI
	if tut_passo >= passi.size():
		overlay = ""
		return
	var ps: Dictionary = passi[tut_passo]
	var pw: float = min(w - 40, 760)
	var testo: String = ps["testo"]
	var righe := 0.0
	for par_ in testo.split("\n"):
		righe += max(1.0, ceil(par_.length() / ((pw - 40) / 8.6)))
	var ph: float = clamp(130.0 + righe * 28.0, 220.0, h - 80)
	var x := w - pw - 440
	if x < 10:
		x = 10
	var v := _pan(radice, x, 70, pw, ph, Color(0.04, 0.1, 0.06, 0.96), VERDE, 2, 12)
	_lab(v, 20, 14, pw - 40, "TUTORIAL · passo %d di %d · %s" % [tut_passo + 1, passi.size(), ps["titolo"]], 18, VERDE, font_t)
	_rtl(v, 20, 50, pw - 40, ph - 130, ps["testo"], 17)
	if ps.get("attesa", "") == "":
		_btn(v, pw - 240, ph - 64, 220, 48, "Avanti", func(): tut_passo += 1; sporco = true, Color("214a2a"), 18, true, VERDE)
	else:
		_lab(v, 20, ph - 56, pw - 280, "Fai l'azione indicata per proseguire.", 15, ORO)
		_btn(v, pw - 240, ph - 64, 220, 48, "Nascondi", func(): overlay = ""; sporco = true, BTN, 16)
	if ps.get("evidenzia", "") == "marte" and mappa.sel != Tutorial.nodo_marte():
		mappa.sel = Tutorial.nodo_marte()
		mappa.centra(mappa.sel, 0.32)
		mappa.ridisegna()

# ============================================================================ prove automatiche (screenshot)
func _prova(cosa: String) -> void:
	match cosa:
		"menu":
			pass
		"nuova":
			schermo = "nuova"
		"partita", "pilota", "carta", "regole", "asta":
			posti_cfg = [{"nome": "Stefano", "tipo": "umano", "eq": "EQ02", "lato": "a"}, {"nome": "", "tipo": "ia", "eq": "", "lato": ""}, {"nome": "", "tipo": "ia", "eq": "", "lato": ""}]
			_nuova_partita()
			if cosa == "pilota":
				Tutorial.dai_razzo(R, 0)
				_scegli_spinta(R.opzioni_razzo(0).size() - 1)
			elif cosa == "carta":
				overlay = "carta"
				overlay_dati = {"id": R.s["mazzi"]["thruster"][0], "l": "w"}
			elif cosa == "regole":
				overlay = "regole"
				pagina_regole = 6
		"tutorial":
			_avvia_tutorial()
			tut_passo = int(par.get("passo", "0"))
	if par.has("pagina"):
		pagina_regole = int(par["pagina"])
	sporco = true
	if par.has("foto"):
		await get_tree().create_timer(2.5).timeout
		var img := get_viewport().get_texture().get_image()
		img.save_png(str(par["foto"]))
		get_tree().quit()
