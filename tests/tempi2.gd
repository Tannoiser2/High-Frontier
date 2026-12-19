extends SceneTree
func _init() -> void:
	var r := Regole.new(Tutorial.prepara())
	Tutorial.dai_razzo(r, 0)
	var t := Time.get_ticks_msec()
	var n := 0
	for oi in r.opzioni_razzo(0).size():
		var d := r.destinazioni(0, oi)
		n += d.size()
	print("destinazioni tutte le opzioni ", Time.get_ticks_msec() - t, " ms, nodi ", n, " opzioni ", r.opzioni_razzo(0).size())
	t = Time.get_ticks_msec()
	var c := Regole.new(r.s.duplicate(true))
	print("copia stato ", Time.get_ticks_msec() - t)
	quit()
