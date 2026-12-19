extends SceneTree
## Missione di prova su Marte, passo per passo, con il motore delle regole
func ok(r: Regole, a: Dictionary) -> void:
	var e := r.applica(a, 0)
	print(("OK   " if e == "" else "NO   ") + str(a) + ("" if e == "" else "  -> " + e))
func _init() -> void:
	Dati.carica()
	var st := Regole.nuova_partita({"giocatori": [{"nome":"Tu","ia":false,"eq":"EQ02","lato":"a"},{"nome":"IA","ia":true}], "seme": 7})
	var r := Regole.new(st)
	st["corrente"] = 0; st["primo"] = 0
	var carte := ["RB08", "RE01", "PR07", "RF04"]
	for id in carte:
		for m in st["mazzi"]:
			st["mazzi"][m].erase(id)
	st["giocatori"][0]["mano"] = carte.duplicate()
	st["giocatori"][0]["aqua"] = 20
	ok(r, {"t":"op_lancio","carte":[{"id":"RB08"},{"id":"RE01"},{"id":"PR07"},{"id":"RF04"}]})
	var leo: Dictionary = r.pila(0, "leo")
	var uids := []
	for c in leo["carte"]: uids.append(c["u"])
	ok(r, {"t":"trasferisci","da":"leo","a":"razzo","carte":uids,"ft":0})
	print("secca ", r.secca(r.pila(0,"razzo")), " bagnata ", r.pila(0,"razzo")["bagnata"])
	ok(r, {"t":"trasferisci","da":"leo","a":"razzo","carte":[],"ft":5,"carburante":true})
	print("secca ", r.secca(r.pila(0,"razzo")), " bagnata ", r.pila(0,"razzo")["bagnata"], " carburante ", r.carburante(0))
	var opz := r.opzioni_razzo(0)
	for i in opz.size(): print("  opz ", i, ": ", opz[i]["testo"], " netta ", opz[i]["netta"], " consumo ", opz[i]["consumo"], " classe ", opz[i]["classe"])
	var marte := 0
	for n in Dati.siti:
		if Dati.nodi[n]["sito"]["en"] == "Mars: north pole": marte = n
	for turno in 6:
		if int(r.pila(0, "razzo")["pos"]) == marte: break
		opz = r.opzioni_razzo(0)
		var oi := 0
		for i in opz.size():
			if "Ugello" in opz[i]["testo"] and not opz[i]["post"]: oi = i
		var d := r.destinazioni(0, oi)
		var verso := Navigazione.distanze_verso(marte)
		var best := -1; var bv := 999.0
		for n in d:
			var v: float = verso.get(int(n), 99.0) * 10 + d[n]["carb"]
			if int(n) == marte: v = -1
			if v < bv: bv = v; best = int(n)
		print("turno ", turno, ": ", d.size(), " destinazioni; vado a ", Dati.nome_nodo(best), " ", d[best])
		ok(r, {"t":"muovi","opz":oi,"dest":best,"finao":true})
		r.applica({"t":"fine_turno"}, 0)
		while r.corrente() != 0: r.applica({"t":"fine_turno"}, r.corrente())
	print("posizione ", Dati.nome_nodo(int(r.pila(0,"razzo")["pos"])), " carburante ", r.carburante(0))
	var raz = r.pila(0, "razzo")
	if raz == null: print("razzo perso"); quit(); return
	var pf := r.piattaforme(0, "razzo")
	print("piattaforme ", pf)
	ok(r, {"t":"op_prospezione","pila":"razzo","carta":pf[0]["u"],"tipo":pf[0]["tipo"],"siti":[marte]})
	r.applica({"t":"fine_turno"}, 0)
	while r.corrente() != 0: r.applica({"t":"fine_turno"}, r.corrente())
	ok(r, {"t":"op_industria","pila":"razzo"})
	print("punteggio ", r.punteggio(0))
	for l in st["log"]: print("  ", l["t"])
	quit()
