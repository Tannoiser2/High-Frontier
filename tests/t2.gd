extends SceneTree
func _init() -> void:
	var st := Regole.nuova_partita({"giocatori": [{"nome":"A","ia":true},{"nome":"B","ia":true},{"nome":"C","ia":true}], "seme": int(OS.get_environment("SEME") if OS.has_environment("SEME") else "5"), "cicli": 3})
	var r := Regole.new(st)
	var passi := 0
	var anno := 0
	while not st["fine"] and passi < 8000:
		passi += 1
		if int(st["anno"]) != anno:
			anno = int(st["anno"])
			for i in 3:
				var p := r.g(i)
				var mem: Dictionary = p.get("ia_mem", {})
				var b := int(mem.get("bersaglio", -1))
				var raz = r.pila(i, "razzo")
				var t := "%d %s aq%d mano%d kit%.1f bers=%s" % [anno, p["nome"], p["aqua"], p["mano"].size(), IA.prontezza(IA.kit(r, i)), Dati.nome_nodo(b) if b >= 0 else "-"]
				if raz != null:
					t += " | razzo@%s carb%d serve%d cards%d" % [Dati.nome_nodo(int(raz["pos"])), r.carburante(i), IA.carburante_necessario(r, i, b) if b >= 0 else -9, raz["carte"].size()]
				print(t)
		if anno == 20 and OS.has_environment("ISPEZIONA"):
			var gi := int(OS.get_environment("GI"))
			var raz = r.pila(gi, "razzo")
			print("leo ", r.pila(gi, "leo")["carte"].map(func(c): return Dati.nome_carta(c)), " mano ", r.g(gi)["mano"].map(func(x): return Testi.nome_carta(Dati.carte[x]["w"]["nome"])), " aqua ", r.g(gi)["aqua"])
			print("opz ", r.opzioni_razzo(gi).map(func(o): return "%s n%d c%s" % [o["testo"], o["netta"], o["consumo"]]))
			print("prof ", IA.profilo_spinta(r, gi), " bers ", r.g(gi)["ia_mem"])
			print("carte ", raz["carte"].map(func(c): return Dati.nome_carta(c) + "/" + str(Dati.lato(c).get("isru"))), " secca ", r.secca(raz), " bag ", raz["bagnata"])

			quit()
			return
		var chi := r.corrente()
		var a: Dictionary
		if st["fase"] == "asta":
			chi = int(st["asta"]["turno"]); a = IA.offerta(r, chi)
		else:
			a = IA.scegli_azione(r, chi)
		if r.applica(a, chi) != "":
			r.applica({"t": "fine_turno"}, chi)
	quit()
