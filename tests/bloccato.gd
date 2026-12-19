extends SceneTree
func _init() -> void:
	var seme := int(OS.get_environment("SEME")) if OS.get_environment("SEME") != "" else 2000
	var gioc := []
	for k in 3:
		gioc.append({"nome": "IA %d" % (k + 1), "ia": true})
	var st := Regole.nuova_partita({"giocatori": gioc, "seme": seme, "cicli": 3})
	var r := Regole.new(st)
	var chi_b := -1
	var passi := 0
	while not st["fine"] and passi < 30000 and int(st["anno"]) < 28:
		passi += 1
		if chi_b < 0 and int(st["anno"]) >= 24:
			for i in 3:
				var raz = r.pila(i, "razzo")
				if r.fabbriche_di(i).is_empty() and raz != null and int(raz["pos"]) == Dati.leo and IA.kit_completo(r, i, true):
					chi_b = i
			if chi_b < 0:
				print("nessun bloccato"); quit(); return
			print("bloccato: ", chi_b)
		var chi := r.corrente()
		var a: Dictionary
		if st["fase"] == "asta":
			chi = int(st["asta"]["turno"]); a = IA.offerta(r, chi)
		else:
			a = IA.scegli_azione(r, chi)
		if chi == chi_b:
			var mem: Dictionary = r.g(chi)["ia_mem"]
			var b := int(mem.get("bersaglio", -1))
			print("[%d] aqua %d carb %d bers %s q %d -> %s" % [st["anno"], r.g(chi)["aqua"], r.carburante(chi), Dati.nome_nodo(b) if b >= 0 else "-", IA.serbatoi_minimi(r, chi, b) if b >= 0 else -9, str(a)])
		var e := r.applica(a, chi)
		if e != "":
			if chi == chi_b: print("   rifiuto: ", e)
			r.applica({"t": "fine_turno"}, chi)
	quit()
