extends SceneTree
## prova del pianificatore: il razzo del tutorial verso Marte e verso Cerere
func _init() -> void:
	var r := Regole.new(Tutorial.prepara())
	Tutorial.dai_razzo(r, 0)
	r.g(0)["ia_mem"] = {"bersaglio": -1}
	for nome in ["Mars: north pole", "Ceres", "Vesta", "Hertha"]:
		var n := -1
		for k in Dati.siti:
			if Dati.nodi[k]["sito"]["en"] == nome:
				n = k
		var t := Time.get_ticks_msec()
		var sim := IA.simula_viaggio(r, 0, n, 0)
		var q := IA.serbatoi_minimi(r, 0, n)
		print("%s: con il carburante a bordo %s (turni %d, usati %d); serbatoi minimi da aggiungere %d; %d ms" % [nome, sim["ok"], sim["turni"], sim["carb_usato"], q, Time.get_ticks_msec() - t])
	quit()
