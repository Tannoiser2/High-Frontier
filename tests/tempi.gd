extends SceneTree
func _init() -> void:
	var t := Time.get_ticks_msec()
	Dati.carica()
	print("carica ", Time.get_ticks_msec() - t); t = Time.get_ticks_msec()
	var d := Navigazione.distanze_missione(Dati.leo, "rosso")
	print("distanze_missione ", Time.get_ticks_msec() - t, " nodi ", d.size()); t = Time.get_ticks_msec()
	var st := Regole.nuova_partita({"giocatori": [{"nome":"A","ia":true},{"nome":"B","ia":true}], "seme": 5})
	print("nuova ", Time.get_ticks_msec() - t); t = Time.get_ticks_msec()
	var r := Regole.new(st)
	var a := IA.scegli_azione(r, r.corrente())
	print("scegli ", Time.get_ticks_msec() - t, " ", a)
	quit()
