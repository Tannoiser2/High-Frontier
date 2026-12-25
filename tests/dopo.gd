extends SceneTree
## Traccia: cosa fa un giocatore dopo la prima fabbrica
func _init() -> void:
	var seme := int(OS.get_environment("SEME")) if OS.get_environment("SEME") != "" else 1000
	var anni := int(OS.get_environment("ANNI")) if OS.get_environment("ANNI") != "" else 14
	var gioc := []
	for k in 3:
		gioc.append({"nome": "IA %d" % (k + 1), "ia": true})
	var st := Regole.nuova_partita({"giocatori": gioc, "seme": seme, "cicli": 4})
	var r := Regole.new(st)
	var chi_b := -1
	var a0 := 0
	var passi := 0
	while not st["fine"] and passi < 40000:
		passi += 1
		if chi_b < 0:
			for i in 3:
				if not r.fabbriche_di(i).is_empty():
					chi_b = i
					a0 = int(st["anno"])
					print("fabbrica: IA ", i + 1, " anno ", a0, " a ", Dati.nome_nodo(int(r.fabbriche_di(i)[0])))
		elif int(st["anno"]) > a0 + anni:
			break
		var chi := r.corrente()
		var a: Dictionary
		if st["fase"] == "asta":
			chi = int(st["asta"]["turno"]); a = IA.offerta(r, chi)
		else:
			a = IA.scegli_azione(r, chi)
		if chi == chi_b and st["fase"] != "asta" and a.get("t", "") != "fine_turno":
			var mem: Dictionary = r.g(chi)["ia_mem"]
			var b := int(mem.get("bersaglio", -1))
			var rz = r.pila(chi, "razzo")
			var dove := "-"
			if rz != null:
				dove = "%s [%s] carb %d" % [Dati.nome_nodo(int(rz["pos"])), ",".join(rz["carte"].map(func(c): return Dati.nome_carta(c) + ("*" if c["l"] == "b" else ""))), r.carburante(chi)]
			print("[%d] aq %d mano %d | razzo %s | bers %s -> %s" % [st["anno"], r.g(chi)["aqua"], r.g(chi)["mano"].size(), dove, Dati.nome_nodo(b) if b >= 0 else "-", str(a)])
		if chi == chi_b and a.get("t", "") == "in_avamposto":
			print("   AVAMPOSTO: prof ", IA.profilo_spinta(r, chi), " opz ", r.opzioni_razzo(chi).map(func(o): return "%s n%d c%s" % [o["testo"], o["netta"], o["consumo"]]), " bag ", r.pila(chi, "razzo")["bagnata"], " sim ", IA.simula_viaggio(r, chi, Dati.leo, 0, 10), " mem ", r.g(chi)["ia_mem"].get("rientro"))
			var vv := Navigazione.distanze_verso(Dati.leo)
			print("   dist verso LEO da qui: ", vv.get(int(r.pila(chi, "razzo")["pos"]), -1))
			for oi in r.opzioni_razzo(chi).size():
				var dd := r.destinazioni(chi, oi)
				print("   opz ", oi, " dest ", dd.size(), " ", dd.keys().slice(0, 12).map(func(n): return "%s(%s)" % [Dati.nome_nodo(int(n)), str(vv.get(int(n), -1))]))
		var e := r.applica(a, chi)
		if e != "":
			if chi == chi_b: print("   rifiuto: ", e)
			r.applica({"t": "fine_turno"}, chi)
	if chi_b >= 0:
		var rzf = r.pila(chi_b, "razzo")
		if rzf != null and int(rzf["pos"]) == Dati.leo:
			print("OPZ ", r.opzioni_razzo(chi_b).map(func(o): return "%s n%d c%s" % [o["testo"], o["netta"], o["consumo"]]), " bag ", rzf["bagnata"], " secca ", r.secca(rzf), " isru ", IA.migliore_isru(r, chi_b), " esclusi ", r.g(chi_b)["ia_mem"].get("esclusi", []).map(func(n): return Dati.nome_nodo(int(n))))
			for nome in ["Marte: polo nord", "Marte: grotte di Arsia Mons", "Marte: ghiacciai sepolti di Hellas Planitia", "Hertha", "Karin B", "Luna: bordo polare di Shackleton"]:
				for n in Dati.siti:
					if Dati.nome_nodo(n) == nome:
						print("  ", nome, " valido ", IA._bersaglio_valido(r, chi_b, n), " idr ", r.idratazione(chi_b, n), " q ", IA.serbatoi_minimi(r, chi_b, n), " sim15 ", IA.simula_viaggio(r, chi_b, n, 15, 10)["ok"])
		print(r.punteggio(chi_b))
		for k in Regole.PILE:
			var pl = r.pila(chi_b, k)
			if pl != null:
				print("  ", k, " @ ", Dati.nome_nodo(int(pl["pos"])), ": ", pl["carte"].map(func(c): return Dati.nome_carta(c) + ("*" if c["l"] == "b" else "")))
	quit()
