extends SceneTree
func _init() -> void:
	Dati.carica()
	var st := Regole.nuova_partita({"giocatori": [{"nome":"A","ia":true},{"nome":"B","ia":true},{"nome":"C","ia":true}], "seme": 1000, "cicli": 2})
	var r := Regole.new(st)
	var passi := 0
	while int(st["anno"]) < 24 and passi < 5000:
		passi += 1
		var chi := r.corrente()
		var a: Dictionary
		if st["fase"] == "asta":
			chi = int(st["asta"]["turno"]); a = IA.offerta(r, chi)
		else:
			a = IA.scegli_azione(r, chi)
		if chi == 0: print(st["anno"], " aq", st["giocatori"][0]["aqua"], " mano", st["giocatori"][0]["mano"].size(), " ", a)
		if r.applica(a, chi) != "":
			r.applica({"t": "fine_turno"}, chi)
	for i in 3:
		var p := r.g(i)
		var raz = r.pila(i, "razzo")
		var mem: Dictionary = p.get("ia_mem", {})
		print(p["nome"], " aqua ", p["aqua"], " mano ", p["mano"], " bers ", mem.get("bersaglio"), " ", Dati.nome_nodo(int(mem.get("bersaglio", 0))) if int(mem.get("bersaglio", -1)) >= 0 else "")
		print("  leo ", r.pila(i,"leo")["carte"].map(func(c): return Dati.nome_carta(c)))
		if raz != null:
			print("  razzo @", Dati.nome_nodo(int(raz["pos"])), " ", raz["carte"].map(func(c): return Dati.nome_carta(c)), " carb ", r.carburante(i), " secca ", r.secca(raz), " bag ", raz["bagnata"])
			print("  serve ", IA.carburante_necessario(r, i, int(mem.get("bersaglio", 0))), " opz ", r.opzioni_razzo(i).map(func(o): return "%s n%d c%s" % [o["testo"], o["netta"], o["consumo"]]))
	quit()
