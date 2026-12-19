extends SceneTree
## traccia anno per anno di un giocatore del computer (per capire dove si blocca)
func nomi(l: Array) -> String:
	return ", ".join(l.map(func(c): return Dati.nome_carta(c) if c is Dictionary else Testi.nome_carta(Dati.carte[c]["w"]["nome"])))
func _init() -> void:
	var seme := int(OS.get_environment("SEME")) if OS.has_environment("SEME") else 5
	var gi := int(OS.get_environment("GI")) if OS.has_environment("GI") else 1
	var st := Regole.nuova_partita({"giocatori": [{"nome":"IA 1","ia":true},{"nome":"IA 2","ia":true},{"nome":"IA 3","ia":true}], "seme": seme, "cicli": 4})
	var r := Regole.new(st)
	var passi := 0
	var anno := 0
	var azioni := []
	while not st["fine"] and passi < 8000 and int(st["anno"]) <= int(OS.get_environment("FINO") if OS.has_environment("FINO") else "24"):
		passi += 1
		if int(st["anno"]) != anno:
			if anno > 0:
				var p := r.g(gi)
				var mem: Dictionary = p.get("ia_mem", {})
				var b := int(mem.get("bersaglio", -1))
				var raz = r.pila(gi, "razzo")
				print("== anno %d aqua %d kit_completo %s bers %s" % [anno, p["aqua"], IA.kit_completo(r, gi), Dati.nome_nodo(b) if b >= 0 else "-"])
				print("   mano: ", nomi(p["mano"]))
				print("   LEO: ", nomi(r.pila(gi, "leo")["carte"]))
				if raz != null:
					print("   razzo @%s: %s | carb %d serve %d | %s" % [Dati.nome_nodo(int(raz["pos"])), nomi(raz["carte"]), r.carburante(gi), IA.carburante_necessario(r, gi, b) if b >= 0 else -9, str(IA.profilo_spinta(r, gi))])
				print("   azioni: ", azioni)
			azioni = []
			anno = int(st["anno"])
		var chi := r.corrente()
		var a: Dictionary
		if st["fase"] == "asta":
			chi = int(st["asta"]["turno"]); a = IA.offerta(r, chi)
		else:
			a = IA.scegli_azione(r, chi)
		if chi == gi and a.get("t") != "fine_turno":
			azioni.append(str(a.get("t")) + ("" if not a.has("mazzo") else ":" + str(a["mazzo"])))
		if r.applica(a, chi) != "":
			r.applica({"t": "fine_turno"}, chi)
	quit()
