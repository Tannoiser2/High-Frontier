extends SceneTree
## Partite automatiche fra giocatori del computer: godot --headless -s tests/sim.gd -- <giocatori> <partite> [anni]
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var ng := int(args[0]) if args.size() > 0 else 3
	var np := int(args[1]) if args.size() > 1 else 1
	var cicli := int(args[2]) if args.size() > 2 else 4
	Dati.carica()
	var t0 := Time.get_ticks_msec()
	for partita in np:
		var gioc := []
		for i in ng:
			gioc.append({"nome": "IA %d" % (i + 1), "ia": true})
		var st := Regole.nuova_partita({"giocatori": gioc, "seme": 1000 + partita + (int(OS.get_environment("S0")) if OS.get_environment("S0") != "" else 0), "cicli": cicli})
		var r := Regole.new(st)
		var passi := 0
		var rifiuti := 0
		var anno_v := 0
		while not st["fine"] and passi < 40000:
			if int(st["anno"]) != anno_v:
				anno_v = int(st["anno"])
				if anno_v % 4 == 0: print("   anno ", anno_v, " t=", Time.get_ticks_msec() - t0)
			passi += 1
			var a: Dictionary
			var chi := r.corrente()
			if st["fase"] == "asta":
				chi = int(st["asta"]["turno"])
				a = IA.offerta(r, chi)
			else:
				a = IA.scegli_azione(r, chi)
			var e := r.applica(a, chi)
			if e != "":
				rifiuti += 1
				if rifiuti < 30:
					print("  rifiutata ", a, " -> ", e)
				if st["fase"] == "asta":
					r.applica({"t": "passa"}, chi)
				else:
					r.applica({"t": "fine_turno"}, chi)
		if OS.get_environment("DIARIO") != "":
			for l in st["log"]: print("  [%d] %s" % [l["a"], l["t"]])
		var cl := r.classifica()
		print("Partita %d: anni %d, passi %d, rifiuti %d" % [partita + 1, st["anno"], passi, rifiuti])
		for x in cl:
			var pt := r.punteggio(x[0])
			print("  %s: %d PV (claim %d, fabbriche %d, colonie %d, glorie %d, aqua %d)" % [st["giocatori"][x[0]]["nome"], pt["totale"], pt["claim"], pt["fabbriche"], pt["colonie"], pt["glorie"], pt["aqua"]])
	print("Tempo: %d ms; simulazioni %d in %d ms" % [Time.get_ticks_msec() - t0, IA.conta_sim, IA.tempo_sim / 1000])
	for k in IA.prof_sim: print("  PROF ", k, " n=", IA.prof_sim[k][0], " ms=", IA.prof_sim[k][1] / 1000)
	quit()
