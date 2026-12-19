extends SceneTree
func _init() -> void:
	Dati.carica()
	var t := Time.get_ticks_msec()
	var opz := {"netta": 6, "consumo": 1.0, "ballerine": 0, "base": 6, "post": false}
	var d := Navigazione.destinazioni({}, 0, Dati.leo, opz, 20.0, {"stagione":"rosso","fabbriche":{}})
	print("destinazioni ", Time.get_ticks_msec() - t, " ", d.size())
	t = Time.get_ticks_msec()
	var dm := Navigazione.distanze_missione(Dati.leo, "rosso")
	print("missione ", Time.get_ticks_msec() - t, " ", dm.size())
	quit()
