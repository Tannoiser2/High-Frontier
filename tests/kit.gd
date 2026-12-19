extends SceneTree
func _init():
	var r := Regole.new(Regole.nuova_partita({"giocatori": [{"nome":"A","ia":true},{"nome":"B","ia":true}], "seme": 3}))
	for m in Dati.MAZZI:
		print(m, " top ", r.s["mazzi"][m][0], " guadagno ", IA.guadagno_mazzo(r, 0, m))
	print("kit ", IA.prontezza(IA.kit(r, 0)))
	var k := [{"c":"PR07","l":"w","o":"l","u":-1},{"c":"RE01","l":"w","o":"l","u":-1},{"c":"RB08","l":"w","o":"l","u":-1},{"c":"RF04","l":"w","o":"l","u":-1}]
	print("kit marte ", IA.prontezza(k))
	for j in k.size(): print(k[j]["c"], " op ", Navigazione.operativa(k, j, 2, false))
	quit()
