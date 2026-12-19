extends SceneTree
func _init() -> void:
	var r := Regole.new(Tutorial.prepara())
	Tutorial.dai_razzo(r, 0)
	for ft in [0, 5, 10, 15]:
		var c := Regole.new(r.s.duplicate(true))
		c.g(0)["aqua"] = 99
		if ft > 0:
			c.applica({"t": "trasferisci", "da": "leo", "a": "razzo", "carte": [], "ft": ft, "carburante": true}, 0)
		var opz := c.opzioni_razzo(0)
		var t := Time.get_ticks_msec()
		var tot := 0
		for oi in opz.size():
			tot += c.destinazioni(0, oi).size()
		print("serbatoi +", ft, " carb ", c.carburante(0), " ", Time.get_ticks_msec() - t, " ms per ", opz.size(), " opzioni, nodi ", tot)
	quit()
