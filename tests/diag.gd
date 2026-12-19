extends SceneTree
var NG := 3
## Diagnosi: a certi anni, in che stato è ogni giocatore del computer
func stato(r: Regole, i: int) -> String:
	var raz = r.pila(i, "razzo")
	if not r.fabbriche_di(i).is_empty():
		return "fabbrica"
	if not r.claim_di(i).is_empty():
		return "claim"
	if raz != null and int(raz["pos"]) != Dati.leo:
		return "in volo/sito"
	if IA.kit_completo(r, i, true):
		return "kit in orbita, non parte"
	if IA.kit_completo(r, i):
		return "kit completo in mano"
	return "kit incompleto"
func _init() -> void:
	NG = int(OS.get_environment("NG")) if OS.get_environment("NG") != "" else 3
	var conta := {}
	var np := int(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else 5
	for partita in np:
		var gioc := []
		for k in NG:
			gioc.append({"nome": "IA %d" % (k + 1), "ia": true})
		var st := Regole.nuova_partita({"giocatori": gioc, "seme": 2000 + partita, "cicli": 3})
		var r := Regole.new(st)
		var passi := 0
		var visti := {}
		while not st["fine"] and passi < 30000:
			passi += 1
			var y := int(st["anno"])
			if y in [12, 24, 36] and not visti.has(y):
				visti[y] = true
				for i in NG:
					var k := "%d: %s" % [y, stato(r, i)]
					if y == 36 and stato(r, i) != "fabbrica":
						var mem: Dictionary = r.g(i).get("ia_mem", {})
						var b := int(mem.get("bersaglio", -1))
						var raz = r.pila(i, "razzo")
						var dett := "   " + stato(r, i) + " aqua %d bers %s esclusi %d" % [r.g(i)["aqua"], Dati.nome_nodo(b) if b >= 0 else "-", mem.get("esclusi", []).size()]
						if raz != null:
							dett += " pos %s fermo %d razzo %d carte carb %d bag %.1f q %d prof %s" % [Dati.nome_nodo(int(raz["pos"])), int(mem.get("fermo", 0)), raz["carte"].size(), r.carburante(i), raz["bagnata"], IA.serbatoi_minimi(r, i, b) if b >= 0 else -9, str(IA.profilo_spinta(r, i))]
						else:
							dett += " nessun razzo; LEO " + str(r.pila(i, "leo")["carte"].map(func(c): return Dati.nome_carta(c))) + " mano " + str(r.g(i)["mano"].size()) + " piano " + str(IA.piano(r, i, r.pila(i, "leo")["carte"]))
						print(dett)
						if raz != null and b >= 0:
							for q in [5, 10, 15]:
								var sm := IA.simula_viaggio(r, i, b, q, 10)
								print("      q=%d ok=%s turni=%d usati=%d rimasti=%d prima=%s" % [q, sm["ok"], sm["turni"], sm["carb_usato"], sm["carb_rimasto"], str(sm["prima"])])
							print("      carte: ", raz["carte"].map(func(c): return Dati.nome_carta(c)), " opz ", r.opzioni_razzo(i).map(func(o): return "%s n%d c%s" % [o["testo"], o["netta"], o["consumo"]]))
					conta[k] = conta.get(k, 0) + 1
			var chi := r.corrente()
			var a: Dictionary
			if st["fase"] == "asta":
				chi = int(st["asta"]["turno"]); a = IA.offerta(r, chi)
			else:
				a = IA.scegli_azione(r, chi)
			if r.applica(a, chi) != "":
				r.applica({"t": "fine_turno"}, chi)
	var k := conta.keys()
	k.sort()
	for x in k:
		print(x, " -> ", conta[x])
	quit()
