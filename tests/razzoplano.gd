extends SceneTree
## Prova del decollo con razzoplano ad acetilene da una fabbrica su Marte
func _init() -> void:
	var gioc := []
	for k in 3:
		gioc.append({"nome": "IA %d" % (k + 1), "ia": true})
	var st := Regole.nuova_partita({"giocatori": gioc, "seme": 1002, "cicli": 4})
	var r := Regole.new(st)
	var passi := 0
	var chi_b := -1
	while not st["fine"] and passi < 40000 and chi_b < 0:
		passi += 1
		for i in 3:
			var rz = r.pila(i, "razzo")
			if not r.fabbriche_di(i).is_empty() and rz != null and int(rz["pos"]) == int(r.fabbriche_di(i)[0]) and r.corrente() == i and st["fase"] != "asta" and not st["turno"]["mosso"]:
				chi_b = i
		if chi_b >= 0:
			break
		var chi := r.corrente()
		var a: Dictionary
		if st["fase"] == "asta":
			chi = int(st["asta"]["turno"]); a = IA.offerta(r, chi)
		else:
			a = IA.scegli_azione(r, chi)
		if r.applica(a, chi) != "":
			r.applica({"t": "fine_turno"}, chi)
	var OI := r.opzioni_razzo(chi_b).size() - 1
	var rz = r.pila(chi_b, "razzo")
	var n := int(rz["pos"])
	print("sito ", Dati.nome_nodo(n), " atm ", Dati.nodi[n]["sito"]["atm"], " sz ", Dati.nodi[n]["sito"]["sz"], " bagnata ", rz["bagnata"], " costo ", r.costo_razzoplano(chi_b))
	print("opz ", r.opzioni_razzo(chi_b).map(func(o): return "%s n%d" % [o["testo"], o["netta"]]))
	print("senza serbatoi: destinazioni ", r.destinazioni(chi_b, OI).size())
	rz["bagnata"] = Dati.aggiungi_massa(float(rz["bagnata"]), 6)
	r._metti_ft(chi_b, n, "av1", 2 * int(ceil(float(rz["bagnata"]))) + 3, false)
	var dd := r.destinazioni(chi_b, OI)
	print("con serbatoi (", r.ft_sul_sito(chi_b, n), "): destinazioni ", dd.size())
	var scelto := -1
	for d in dd:
		if scelto < 0 or int(dd[d]["carb"]) < int(dd[scelto]["carb"]):
			scelto = int(d)
	print("  verso ", Dati.nome_nodo(scelto), ": ", dd[scelto]["via"], " decollo=", dd[scelto]["decollo"], " carb ", dd[scelto]["carb"], " pericoli ", dd[scelto]["pericoli"])
	var e := r.applica({"t": "muovi", "opz": OI, "dest": scelto, "finao": true}, chi_b)
	print("esito: '", e, "' serbatoi rimasti sul sito ", r.ft_sul_sito(chi_b, n), " posizione ", Dati.nome_nodo(int(r.pila(chi_b, "razzo")["pos"])) if r.pila(chi_b, "razzo") != null else "distrutto")
	for l in st["log"].slice(-4):
		print("   ", l["t"])
	quit()
