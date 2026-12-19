extends SceneTree
## Percorre il tutorial con le azioni che il giocatore troverà nei menu, controllando che ogni passo funzioni.
var r: Regole
func voce(testo: String) -> Dictionary:
	for v in Comandi.elenco(r, 0):
		if testo in v["t"]:
			return v
	print("MANCA LA VOCE: ", testo)
	for v in Comandi.elenco(r, 0):
		print("   ", v["t"])
	return {}
func fai(a: Dictionary, chi := 0) -> void:
	var e := r.applica(a, chi)
	print(("OK  " if e == "" else "NO  ") + str(a.get("t")) + ("" if e == "" else " -> " + e))
func giro() -> void:
	# gli avversari passano e finiscono il turno
	while r.s["fase"] == "asta" and int(r.s["asta"]["turno"]) != 0:
		fai({"t": "passa"}, int(r.s["asta"]["turno"]))
	while r.corrente() != 0 and not r.s["fine"]:
		fai({"t": "fine_turno"}, r.corrente())
func _init() -> void:
	r = Regole.new(Tutorial.prepara())
	var v := voce("Asta: Ugello a spina monoatomico")
	var a: Dictionary = v["a"].duplicate(); a["offerta"] = 0
	fai(a)
	giro()
	print("mano: ", r.g(0)["mano"], " fase ", r.s["fase"])
	fai({"t": "fine_turno"})
	giro()
	print("anno ", r.s["anno"], " sole ", r.s["sole"], " stagione ", r.stagione())
	fai(voce("Lancia tutta la mano")["a"])
	fai(voce("Sposta tutte le carte: pila LEO")["a"])
	v = voce("Carica serbatoi come carburante nel razzo")
	a = v["a"].duplicate(); a["ft"] = 5
	fai(a)
	var pl = r.pila(0, "razzo")
	print("secca ", r.secca(pl), " bagnata ", pl["bagnata"], " carburante ", r.carburante(0))
	var opz := r.opzioni_razzo(0)
	var oi := -1
	for i in opz.size():
		print("  opz ", i, " ", opz[i]["testo"], " netta ", opz[i]["netta"], " post ", opz[i]["post"])
		if "Ugello" in opz[i]["testo"] and not opz[i]["post"] and oi < 0:
			oi = i
	var marte := Tutorial.nodo_marte()
	var d := r.destinazioni(0, oi)
	print("Marte raggiungibile: ", d.has(marte), " ", d.get(marte, {}))
	fai({"t": "muovi", "opz": oi, "dest": marte, "finao": true})
	print("posizione ", Dati.nome_nodo(int(r.pila(0, "razzo")["pos"])), " Aqua ", r.g(0)["aqua"])
	fai({"t": "fine_turno"})
	giro()
	fai(voce("Prospezione")["a"])
	fai({"t": "fine_turno"})
	giro()
	fai(voce("Industrializza")["a"])
	print("punteggio ", r.punteggio(0)["totale"])
	quit()
