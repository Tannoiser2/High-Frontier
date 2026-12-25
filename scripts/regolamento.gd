class_name Regolamento
extends RefCounted
## Regolamento completo in italiano (gioco base «Core» di High Frontier 4 All) e consigli contestuali.
## Ogni capitolo: [titolo, testo BBCode]. I termini inglesi originali sono tra parentesi la prima volta.

const CAPITOLI := [
["Il gioco in breve", """[b]High Frontier 4 All[/b] è la corsa allo sfruttamento del sistema solare nel prossimo secolo. Ogni giocatore guida una fazione (ESA, NASA, Cina, Russia, Giappone, un'organizzazione privata...) con un [b]equipaggio[/b] (Crew) in orbita bassa terrestre.

Per vincere bisogna: comprare i [b]brevetti[/b] (Patent) delle tecnologie spaziali all'asta, lanciarli in orbita, montarli in un [b]razzo[/b], volare fino a un asteroide, una luna o un pianeta, [b]prospettare[/b] il sito per piantarvi un [b]claim[/b], e infine [b]industrializzarlo[/b] con una [b]fabbrica[/b]. Le fabbriche producono nello spazio tecnologie nuove (il lato nero delle carte) e possono diventare [b]colonie[/b] permanenti. Chi porta per primo esseri umani in una zona del sistema solare conquista la [b]Gloria[/b] di quella zona.

La partita dura [b]4 cicli solari[/b] di 12 anni (48 turni di gioco): ogni anno tutti giocano un turno, poi avanza il ciclo delle macchie solari. Alla fine vince chi ha più [b]punti vittoria[/b] (PV); a parità, chi ha più Aqua.

Il programma fa tutti i calcoli (masse, carburante, spinta, percorsi, pericoli, dadi) e fa rispettare ogni regola: scegli tu cosa fare, lui ti dice cosa è possibile e quanto costa. Questo regolamento spiega comunque tutto, perché capire le regole è il modo migliore per decidere bene."""],

["Il turno del giocatore", """Nel tuo turno puoi fare, [b]nell'ordine che preferisci[/b]:

– [b]un movimento[/b] con il razzo (se ne hai uno): una sola accensione di un solo propulsore;
– [b]una operazione[/b] (Operation) a scelta tra Reddito, Asta, Mercato libero, Lancio, Rifornimento, Prospezione, Industrializzazione, Produzione e Consegna;
– [b]quante azioni gratuite vuoi[/b] (Free Action): trasferire carte e serbatoi tra pile nello stesso posto, convertire serbatoi in carburante, fondare colonie, caricare Glorie, riparare guasti, scartare carte, saltare un claim altrui.

Puoi muoverti, fare l'operazione e poi muoverti ancora? No: il razzo si muove una volta sola per turno. Ma puoi per esempio fare un'operazione sul posto di partenza e poi partire, oppure arrivare e fare l'operazione sul posto d'arrivo.

Quando hai finito premi [b]Fine turno[/b]. Dopo l'ultimo giocatore dell'anno avanza il [b]ciclo solare[/b] (vedi «Il ciclo delle macchie solari»): possono capitare eventi e, ogni 12 anni, si toglie un disco di anzianità.

[b]Primo giocatore[/b]: chi ha il clout migliore sulla carta equipaggio (A è il migliore). È anche il «segretario generale di Sol» e decide chi può atterrare sulla Luna."""],

["Le carte brevetto", """Ci sono sei mazzi di brevetti: [b]Propulsori[/b] (thruster), [b]Robonauti[/b] (robonaut), [b]Raffinerie[/b] (refinery), [b]Generatori[/b] (generator), [b]Reattori[/b] (reactor) e [b]Radiatori[/b] (radiator).

Ogni carta ha due lati. Il [b]lato bianco[/b] è la tecnologia costruita sulla Terra: la compri all'asta e la lanci pagando la sua massa in Aqua. Il [b]lato nero[/b] è la versione prodotta nello spazio in una tua fabbrica: di solito più leggera e migliore. Il lato nero ha un [b]tipo spettrale[/b] (C carbonio, S pietra, M metallo, V vestoide, D oscuro, H elio-3): si può produrre solo in una fabbrica su un sito dello stesso tipo.

Valori stampati: [b]massa[/b] (in alto a sinistra, conta per il peso del razzo e per il costo del lancio), [b]resistenza alle radiazioni[/b] (rad-hard, il numero nello scudo: più è alto meglio resiste a guasti, brillamenti e fasce di radiazione).

I [b]propulsori[/b] (e gli equipaggi) hanno il triangolo di spinta: [b]spinta base[/b] (in basso a sinistra, accensioni massime per turno), [b]consumo[/b] (in basso a destra, passi di carburante per accensione) e simboli: postcombustione, solare, spingibile dal Powersat, carburante sporcizia, piroette gratuite (ballerine).

I [b]robonauti[/b] hanno un numero [b]ISRU[/b]: più è basso, più siti «asciutti» possono prospettare. Le [b]raffinerie[/b] servono per industrializzare. Generatori, reattori e radiatori sono i [b]supporti[/b]: molti brevetti li richiedono per funzionare."""],

["Requisiti e supporti", """Molte carte hanno requisiti nella striscia in alto: simboli di [b]reattore[/b] (fissione X, fusione P, antimateria B), di [b]generatore[/b] (elettrico e, push p) e di [b]therm[/b] (calore da smaltire con i radiatori).

Una carta è [b]operativa[/b] solo se nella stessa pila ci sono carte che forniscono ciò che richiede (catena di supporto). Esempio: un propulsore che richiede un generatore elettrico e 1 therm funziona solo se nella pila c'è un generatore e un radiatore che smaltisce almeno 1 therm, oltre ai therm richiesti dal generatore stesso.

I [b]radiatori[/b] si orientano al momento del lancio o della produzione: lato [b]leggero[/b] (meno therm, meno massa, più resistenti) o [b]pesante[/b] (più therm, più massa). I radiatori stessi non richiedono nulla.

Alcuni supporti modificano il propulsore che sostengono: aggiungono il simbolo solare, cambiano la spinta o moltiplicano il consumo. Questi effetti valgono solo per la catena effettivamente usata dal propulsore acceso; i supporti usati per alimentare radiatori o reattori non modificano il movimento.

Il programma calcola da solo tutte le catene possibili e ti propone, per ogni propulsore, le combinazioni valide con spinta netta e consumo già calcolati.

[b]Supporti in omaggio[/b]: quando vinci un'asta, ricevi gratis la prima carta del mazzo di ciascun tipo di supporto richiesto dal brevetto (al massimo uno per tipo: reattore, generatore, radiatore)."""],

["Pile: LEO, razzo, avamposti", """Le tue carte nello spazio stanno in [b]pile[/b] (Stack):

– la [b]pila LEO[/b], in orbita bassa terrestre: qui arrivano le carte lanciate e qui parte l'equipaggio;
– al massimo un [b]razzo[/b]: una pila con almeno un propulsore che si muove sulla mappa;
– al massimo [b]due avamposti[/b] (Outpost): pile ferme su un sito, per esempio per tenere una raffineria o dei serbatoi.

Le carte passano da una pila all'altra con il [b]trasferimento[/b] (azione gratuita) solo se le pile sono nello stesso posto. In LEO si [b]assembla[/b] il razzo: si trasferiscono propulsore, robonauta, raffineria, supporti ed eventualmente l'equipaggio dalla pila LEO alla nuova pila razzo.

Un razzo senza propulsore operativo resta fermo; se non ti serve più puoi trasformarlo in avamposto (se è su un sito). Una pila rimasta vuota scompare.

[b]Umani[/b]: l'equipaggio è l'unico elemento umano. Serve per i reati, per riparare i guasti, per raccogliere le Glorie, per fondare le colonie e per difendere i tuoi siti dai reati altrui. L'equipaggio ha un proprio motore (una propulsione chimica modesta) e piattaforme ISRU: può fare da razzo da solo."""],

["Massa e carburante", """Il razzo ha una [b]massa secca[/b] (somma delle masse delle carte, minimo 1) e una [b]massa bagnata[/b] (secca più il carburante). Il carburante si misura in [b]passi[/b] lungo la striscia della massa bagnata della plancia.

La striscia non è lineare: con razzi leggeri ogni unità di massa vale molti passi (da 2 a 1 ci sono 9 passi), con razzi pesanti pochi (sopra 11, un passo per unità; sopra 23 un passo vale 2 masse). È la vera equazione del razzo: [b]più il razzo è pesante, più carburante serve per ogni accensione[/b]. Il programma mostra sempre i passi disponibili.

[b]Serbatoi[/b] (FT, Fuel Tank): l'acqua raccolta e trasportata. Ogni serbatoio aggiunto come carburante sposta la massa bagnata di 1 verso l'alto (poi si scende al punto più vicino della striscia). Con l'azione gratuita [b]Serbatoi[/b] converti carburante in serbatoi e viceversa.

[b]Classe di peso[/b] (dalla massa bagnata): wisp sotto 2 (+2 alla spinta), sonda fino a 4⅓ (+1), scout fino a 8 (0), trasporto fino a 16 (−1), rimorchiatore da 17 in su (−2). Massa secca massima 23, bagnata massima 32.

[b]Grado del carburante[/b]: acqua (blu) o sporcizia (grigio). I propulsori a sporcizia bruciano qualsiasi cosa; quelli ad acqua non possono usare carburante sporco (possono solo veleggiare)."""],

["Spinta netta e accensioni", """Per muoverti scegli un propulsore operativo del razzo (o l'equipaggio) e calcoli la [b]spinta netta[/b]:

1. parti dalla spinta base;
2. [b]postcombustione[/b]: se il propulsore la ha, puoi spendere i passi indicati per +1 (una volta per turno; fornisce anche 1 therm di raffreddamento);
3. aggiungi il modificatore della [b]classe di peso[/b];
4. se il propulsore o un suo supporto è [b]solare[/b], aggiungi il modificatore della zona eliocentrica (Mercurio +2, Venere +1, Terra 0, Marte −1, Cerere −2, Giove −3, Saturno −4, Urano −5; in Nettuno il solare non funziona senza Powersat);
5. [b]+1[/b] se il propulsore è spingibile e hai il Powersat;
6. applica i modificatori dei supporti della catena.

La spinta netta è il numero massimo di [b]accensioni[/b] (burn) nel turno; ogni accensione consuma tanti passi quanto il [b]consumo[/b] (eventualmente frazionario: 1/2, 1/3...). Il carburante speso si arrotonda per eccesso alla fine del movimento.

La spinta netta resta quella calcolata alla partenza anche se durante il volo il razzo perde carte. Se però perdi il propulsore acceso, il razzo si ferma.

Il programma mostra per ogni propulsore la spinta netta, il consumo e la classe di peso, e calcola i percorsi migliori."""],

["La mappa del sistema solare", """La mappa è una rete di traiettorie. Gli elementi:

– [b]incroci di Hohmann[/b] (punti senza cerchio): si passa dritti gratis; per cambiare direzione serve una [b]piroetta[/b] (pivot) che costa 2 accensioni. Se inizi il turno su un incrocio puoi partire in qualunque direzione.
– [b]punti di Lagrange[/b] (cerchietti): si passa, ci si ferma e si cambia direzione gratis.
– [b]caselle di accensione[/b] (burn, i cerchi pieni): entrarci costa 1 accensione. Le caselle [b]lander[/b] servono per atterrare e decollare; le [b]mezze lander[/b] costano mezza accensione di carburante. Ci si può fermare sulle caselle di accensione normali, mai sulle lander e mezze lander.
– [b]siti[/b] (esagoni con dimensione e tipo): asteroidi, lune, pianeti dove atterrare e prospettare.
– [b]pericoli[/b] (caselle con il teschio): di aerofrenata o di schianto, richiedono un tiro di pericolo.
– [b]fasce di radiazione[/b] (fasce arancioni attorno ai pianeti e le fasce Sol): chi le attraversa tira per i danni da radiazione.
– [b]sorvoli[/b] (flyby, numeri accanto ai pianeti): danno accensioni bonus senza carburante.

[b]Linee di aerofrenata[/b]: percorsi a senso unico che entrano nell'atmosfera di un pianeta frenando gratis; costano un tiro di pericolo. Le vele bruciano se entrano in un'aerofrenata.

[b]Comete sinodiche[/b]: si possono raggiungere o lasciare solo nella stagione del colore indicato.

Tocca un punto della mappa per vederne nome, zona e dati del sito; con il dito o il mouse sposti, ingrandisci e ruoti la mappa."""],

["Movimento: la procedura", """1. Scegli il propulsore e la catena di supporto (il programma te le elenca).
2. Il programma evidenzia tutte le destinazioni raggiungibili in questo turno con il carburante che hai: in oro i siti.
3. Tocca la destinazione: vedi percorso, accensioni, carburante e pericoli. Il percorso proposto è quello che consuma meno carburante (a parità, meno pericoli e meno accensioni).
4. Scegli se pagare [b]FINAO[/b] per i pericoli e premi [b]Vola![/b].

[b]Regole del volo[/b]: niente inversioni a U; le accensioni (comprese quelle delle piroette) non possono superare la spinta netta e vanno pagate in carburante; le accensioni bonus dei sorvoli e delle ballerine non consumano carburante. Esaurite le accensioni il razzo può ancora [b]veleggiare per inerzia[/b] (coast) lungo la traiettoria finché incontra una casella di accensione, una piroetta o decide di fermarsi.

[b]Sorvoli[/b]: passando sulla casella di sorvolo di un pianeta ottieni le accensioni bonus indicate (Venere solo nella stagione blu). Se il razzo è guasto, ogni sorvolo provoca un [b]tiro di guasto[/b]. Il sorvolo «solare» (Oberth) dà tante accensioni bonus quanta è la spinta base.

[b]Fermarsi[/b]: puoi fermarti su incroci, punti di Lagrange, caselle di accensione e siti; mai sulle caselle lander e mezze lander.

[b]Più turni[/b]: per destinazioni lontane si vola per più anni, sostando negli incroci (dove al turno dopo si riparte in qualsiasi direzione). Il calcolatore di missione dice quante accensioni e quanti anni servono."""],

["Atterraggio e decollo", """Per atterrare o decollare da un sito serve una spinta netta [b]maggiore della dimensione[/b] del sito (atterraggio e decollo «a motore»). Esempio: su Marte (dimensione 10) servono almeno 11 di spinta netta; su un asteroide di dimensione 3 basta 4.

Alternative:
– [b]aerofrenata[/b]: alcuni siti atmosferici si raggiungono con una linea di aerofrenata (tiro di pericolo) senza bisogno di spinta;
– [b]assistenza della fabbrica[/b] (factory-assist): se sul sito c'è una tua fabbrica puoi atterrare o decollare con qualsiasi spinta, facendo un tiro di pericolo (non se hai il Powersat o una colonia). Usare la fabbrica di un avversario è un reato (dirottamento). L'assistenza della fabbrica [b]non[/b] permette di attraversare le caselle lander;
– [b]razzoplano ad acetilene[/b]: unica eccezione, dai siti [b]con atmosfera[/b] (Marte, Venere, Titano) dove hai una fabbrica puoi decollare attraverso le caselle lander anche con poca spinta. Costa, in serbatoi d'acqua fermi sul sito (in un tuo avamposto, messi lì con il rifornimento), [b]il doppio della massa bagnata[/b] del razzo; questi serbatoi non pesano sul razzo. Le caselle lander si pagano comunque con accensioni e carburante, e la spinta netta deve bastare per attraversarle tutte nello stesso turno. Si fa il tiro di pericolo come per ogni decollo assistito.

Le caselle lander davanti ai siti grandi si pagano con le accensioni come le altre caselle di accensione.

[b]Errore classico[/b]: arrivare con un razzo pesante su un sito grande e non riuscire più a ripartire. Prima di andare, controlla di avere spinta sufficiente per decollare (o un piano B: avamposto, rifornimento, fabbrica)."""],

["Pericoli, guasti e radiazioni", """[b]Tiro di pericolo[/b] (hazard): nelle caselle di pericolo, nelle aerofrenate e negli atterraggi/decolli assistiti. Si tira un dado: con 1 la pila viene dismessa (distrutta). Prima del tiro puoi pagare [b]FINAO[/b] («Failure Is Not An Option»): 4 Aqua (3 con il privilegio di P2P) e il pericolo è ignorato.

[b]Guasti[/b] (Glitch): l'evento «Guasto» mette un gettone rosso sulla pila di ogni giocatore con più carte (escluse LEO e le pile con umani). Una pila guasta, prima di sorvolare un pianeta, trasferire carte, rifornirsi, prospettare, industrializzare o consegnare, fa un [b]tiro di guasto[/b]: si tira un dado e tutte le carte della pila con resistenza alle radiazioni [b]esattamente uguale[/b] al risultato vengono dismesse (un radiatore pesante passa invece al lato leggero). Il gettone resta finché un umano presente non lo toglie con la [b]Riparazione[/b] (azione gratuita).

[b]Fasce di radiazione[/b]: entrando in una fascia si tira un dado, si sottrae la spinta netta e si aggiunge 2 nella stagione rossa; le carte con resistenza inferiore al risultato vengono dismesse. Le vele sono immuni.

[b]Brillamenti solari[/b] (CME): nella stagione rossa un evento può colpire tutte le pile nello spazio (non in LEO, né sui siti): dado più il modificatore di zona contro la resistenza delle carte.

[b]Dismissione[/b] (decommission): la carta torna nella tua mano (potrai rilanciarla); l'equipaggio dismesso torna nella pila LEO. Se un equipaggio muore portando una Gloria, la Gloria torna sul suo sito."""],

["Operazioni: Reddito, Asta, Mercato", """Una sola operazione per turno.

[b]Reddito[/b] (Income): prendi 1 Aqua.

[b]Asta di ricerca[/b] (Research Auction): metti all'asta la prima carta di un mazzo a tua scelta, con un'offerta iniziale (anche 0). Gli altri, a turno, rilanciano o passano; chi passa è fuori. [b]Chi apre vince le parità[/b]. Il vincitore paga a chi ha aperto l'asta (alla riserva se vince chi ha aperto) e prende la carta in mano, più i supporti in omaggio. [b]Limite accademico[/b]: con 4 o più carte in mano non puoi aprire né offrire. Il Marketeer vince sempre le parità.

[b]Mercato libero[/b] (Free Market): vendi una carta dalla mano per 3 Aqua, oppure una carta [b]lato nero[/b] dalla pila LEO al prezzo dello sfruttamento del suo tipo spettrale (10, 8, 5 o 4 Aqua: più fabbriche di quel tipo esistono, meno vale). L'equipaggio non si vende.

[b]Consiglio[/b]: le aste sono il cuore dell'economia. Aprire un'asta su una carta che serve a un avversario lo costringe a pagarti; vincere le parità a costo basso è un vantaggio di chi apre."""],

["Operazioni: Lancio e Rifornimento", """[b]Lancio[/b] (Boost): porti in LEO carte lato bianco dalla mano pagando la loro massa in Aqua (puoi lanciarne quante vuoi nella stessa operazione). I radiatori si orientano adesso (lato leggero o pesante). Con il privilegio di tassa di lancio della NASA, gli altri pagano 1 Aqua in più a te.

[b]Rifornimento sul sito[/b] (Site Refuel): aggiungi carburante al razzo o serbatoi a una pila su un sito.
– [b]ISRU[/b]: con una piattaforma (robonauta o equipaggio) il cui ISRU è al massimo l'idratazione del sito ottieni (idratazione − ISRU + 1) serbatoi d'acqua.
– [b]Fabbrica[/b]: su un sito con una tua fabbrica ottieni 7 serbatoi. Su quella di un avversario è un reato (dirottamento), possibile solo se nessun suo umano è presente.
– [b]Mangia-aria[/b] (air-eater): con una carta Pac-Man durante un'aerofrenata raccogli (5 − consumo) serbatoi.

In LEO l'acqua si ottiene trasferendo Aqua: con l'azione gratuita Trasferisci puoi caricare carburante pagando Aqua (1 Aqua per serbatoio).

[b]Idratazione[/b]: è il numero di gocce del sito (0 = secco come Venere, 4 = ricco d'acqua come Cerere). Lo si vede toccando il sito."""],

["Operazioni: Prospezione", """[b]Prospezione[/b] (Prospect): con un robonauta (o l'equipaggio) sul sito puoi piantare un claim.

1. Serve una piattaforma con [b]ISRU minore o uguale all'idratazione[/b] del sito. I siti di Marte e quelli molto idratati si prospettano con quasi tutto; Venere (idratazione 0) solo con ISRU 0.
2. Si tira un dado: se il risultato è [b]minore o uguale alla dimensione[/b] del sito, il claim è tuo (dimensione 6 o più: successo automatico). Altrimenti il sito diventa [b]sterile[/b] (busted) per sempre.

Tipi di piattaforma:
– [b]raygun[/b]: può prospettare anche tutti i siti non atmosferici adiacenti, senza atterrare su ognuno;
– [b]buggy[/b]: può ritirare una volta il dado della dimensione oppure prospettare tutti i siti collegati da strade per buggy;
– [b]missile[/b], [b]scoop[/b] e altre: solo il sito dove si trova.

Hai al massimo 9 dischi claim. La Luna richiede il permesso del primo giocatore (altrimenti è un reato). Alcuni privilegi aiutano (Blink, Lorentz).

[b]Consiglio[/b]: i siti piccoli sono rischiosi (dimensione 1: una possibilità su sei). Un buggy o un raygun su un gruppo di siti vicini riduce il rischio."""],

["Operazioni: Industria, Produzione, Consegna", """[b]Industrializzazione[/b] (Industrialize): su un sito con un tuo claim, con un [b]robonauta e una raffineria operativi[/b] nella stessa pila, costruisci una [b]fabbrica[/b]: le due carte vengono dismesse (i radiatori di supporto non servono e non si perdono). La fabbrica vale 1 PV come gettone più il bonus di sfruttamento a fine partita.

[b]Produzione ET[/b] (ET Production): metti nella pila del sito (un avamposto) una carta dalla mano sul suo [b]lato nero[/b], se il suo tipo spettrale coincide con quello del sito della fabbrica. Nessun costo di lancio!

[b]Consegna[/b] (Delivery): porti in LEO una carta lato nero da una tua fabbrica pagando serbatoi: 2 per ogni zona di distanza dalla Terra (+1 se il sito ha dimensione 7 o più). In LEO la puoi vendere al mercato libero o montarla su un razzo.

[b]Sfruttamento[/b]: ogni nuova fabbrica di un tipo spettrale fa scendere il prezzo di vendita dei prodotti di quel tipo (10, 8, 5, 4)."""],

["Azioni gratuite", """[b]Trasferimento[/b] (Cargo Transfer): sposta carte e serbatoi tra tue pile nello stesso posto, anche creando un razzo o un avamposto nuovo. Se la pila di partenza è guasta, il trasferimento provoca un tiro di guasto. In LEO puoi caricare acqua pagando Aqua.

[b]Serbatoi interni[/b] (Internal Tankage): converti carburante in serbatoi e viceversa, nella stessa pila. Puoi anche dismettere carte per ricavarne carburante sporco.

[b]Fonda colonia[/b] (Build Colony): su una tua fabbrica, dismettendo l'equipaggio presente, crei una colonia permanente (1 PV, +1 su siti di astrobiologia, +2 su oceani sotterranei). Le colonie rendono sicuri atterraggi e decolli assistiti.

[b]Salto di claim[/b] (Claim Jump): con un tuo umano presente sostituisci il claim di un avversario (senza sua fabbrica e senza suoi umani presenti). È un reato.

[b]Carica una Gloria[/b]: un tuo equipaggio su un sito mai visitato prima da umani raccoglie la Gloria della zona (se ancora disponibile). Riportandola in LEO ottiene la [b]parata trionfale[/b] e i suoi PV.

[b]Scarta[/b]: rimetti carte in fondo ai mazzi (dalla mano o dalle pile). [b]Ripara[/b]: un umano presente toglie un guasto. [b]Marziano[/b]: l'equipaggio si sposta lungo una strada per buggy con un buggy operativo."""],

["Il ciclo delle macchie solari", """Il ciclo ha 12 caselle; il cubo avanza di una casella dopo che tutti hanno giocato il turno dell'anno. Le stagioni:
– [b]blu[/b] (caselle 0, 1, 10, 11): il Sole è calmo. Si può sorvolare Venere. Evento stagionale: [b]Anarchia[/b], tutti i privilegi sono sospesi e tutti diventano «felonious» fino alla fine della stagione blu.
– [b]gialla[/b] (caselle 2-5): evento stagionale: [b]Tagli al bilancio[/b], ognuno scarta una carta dalla mano.
– [b]rossa[/b] (caselle 6-9): il Sole è attivo, le fasce di radiazione fanno più male (+2). Evento stagionale: [b]Brillamento[/b] (CME) globale.

Entrando nelle caselle evento (1, 2, 4, 6, 8, 10) si tira un dado per l'evento:
– 1-2 [b]Ispirazione[/b]: la prima carta di ogni mazzo va in fondo;
– 3 [b]Guasto[/b]: ogni giocatore mette un gettone guasto sulla sua pila fuori LEO con più carte;
– 4 [b]Esplosione sulla rampa / detriti[/b]: ognuno dismette la carta più pesante in LEO (equipaggio e carte nere immuni);
– 5-6 [b]evento della stagione[/b] (vedi sopra).

Passando dalla casella 11 alla 0 si toglie un [b]disco di anzianità[/b]: quando finiscono, la partita finisce."""],

["Fazioni, equipaggi e privilegi", """Ogni carta equipaggio ha due lati (due fazioni dello stesso colore). Ogni lato ha: clout (ordine di gioco), ideologia, massa, resistenza, un proprio propulsore chimico, le piattaforme ISRU e un [b]privilegio[/b]:

– [b]Powersat[/b] (ESA): +1 di spinta ai propulsori spingibili, decolli assistiti sicuri, il solare funziona anche a Nettuno.
– [b]FINAO a 3[/b]: il FINAO costa 3 Aqua invece di 4.
– [b]Tassa di lancio[/b] (NASA): chi lancia paga 1 Aqua in più a te.
– [b]Dharma[/b]: raddoppia i rifornimenti ISRU in certe condizioni.
– [b]Felonious[/b]: puoi commettere reati anche senza umani presenti.
– [b]Tasse[/b]: incassi quando altri piantano claim.
– [b]Skunkworks[/b], [b]Mooncable[/b], [b]Segretario[/b] (+2 Aqua iniziali), [b]Blink[/b], [b]Marketeer[/b] (vince sempre le parità alle aste), [b]Scrum[/b].

Il testo completo del tuo privilegio è sempre visibile nella plancia. Con l'Anarchia (stagione blu) i privilegi sono sospesi."""],

["Reati", """Alcune azioni sono [b]reati[/b] (Felony). Per commetterne uno devi avere un [b]tuo umano presente[/b] (salvo il privilegio Felonious o l'Anarchia), e nessun umano dell'avversario deve essere presente a difendere:

– [b]salto di claim[/b]: sostituire il claim di un altro, o piantare un claim sulla Luna senza il permesso del primo giocatore;
– [b]dirottamento di fabbrica[/b]: rifornirsi, produrre o atterrare/decollare con l'assistenza della fabbrica di un avversario;
– [b]omicidio/suicidio[/b]: dismettere un proprio umano (una volta per turno).

La difesa migliore dei tuoi siti più preziosi è tenerci un umano o fondarci una colonia."""],

["Glorie ed Eroismi", """Ogni zona del sistema solare ha un segnalino [b]Gloria[/b]. Il primo equipaggio umano che visita un sito mai visitato da umani in quella zona può caricare la Gloria (azione gratuita). Ogni equipaggio porta una sola Gloria alla volta.

Quando l'equipaggio torna in LEO con la Gloria, ottiene la [b]parata trionfale[/b]: la Gloria va sulla tua plancia e vale i PV del lato alto (Mercurio 3, Venere 2, Terra 2, Marte 2, Cerere 2, Giove 3, Saturno 4, Urano 5, Nettuno 6). Se l'equipaggio viene dismesso (morte o colonia) mentre la porta, è una [b]tragedia[/b]: la Gloria va comunque sulla tua plancia, ma sul lato basso (1 PV). Una Gloria ancora a bordo a fine partita vale anch'essa 1 PV.

Con 3 o più giocatori si usano anche i quattro segnalini [b]Eroismo[/b] (2 PV ciascuno), assegnati per imprese particolari (sopravvivere a un evento, salvare vite, aiutare altri, il primo novellino).

[b]Consiglio[/b]: una missione con equipaggio verso una zona lontana vale molti punti ma è rischiosa: senza equipaggio perdi la capacità di riparare guasti e difendere i siti."""],

["Fine della partita e punteggio", """La partita finisce quando si toglie l'ultimo disco di anzianità. Si contano i PV:

– [b]1 PV per ogni gettone[/b] sulla mappa: claim, fabbrica, colonia, razzo;
– [b]bonus delle fabbriche[/b]: per ogni fabbrica, il valore attuale della traccia di sfruttamento del suo tipo spettrale (8 se è ancora la prima, poi 5, poi 4);
– [b]bonus delle colonie[/b]: +1 su un sito di astrobiologia, +2 su un sito con oceano sotterraneo;
– [b]Glorie[/b]: lato alto se portate in parata, 1 PV se ancora a bordo o dopo una tragedia;
– [b]Eroismi[/b]: 2 PV ciascuno.

A parità vince chi ha più Aqua.

Durante la partita il pannello dei giocatori mostra il punteggio attuale di tutti."""],

["Strategia per cominciare", """[b]La prima missione[/b] è la più importante. Una buona sequenza:

1. Compra all'asta un [b]propulsore efficiente[/b] (consumo basso) e un [b]robonauta[/b] adatto alla destinazione, poi una [b]raffineria[/b] compatibile.
2. Lancia tutto in LEO e assembla il razzo; carica acqua quanto basta (il calcolatore di missione e il pilotaggio dicono quanto).
3. Vola verso un sito [b]vicino, abbastanza grande e idratato[/b]: Marte polo nord, Cerere, Vesta, Flora, Hertha, Fobos e Deimos sono classici.
4. Prospetta, poi industrializza: la fabbrica è il primo vero punto e apre la produzione nello spazio.

[b]Errori da evitare[/b]: andare su un sito grande senza spinta per ripartire; inseguire siti di dimensione 1 sperando nel dado; andare su Venere senza ISRU 0; partire senza carburante per un piano B; andare su Mercurio senza un propulsore molto efficiente (è più lontano di quanto sembri).

[b]Economia[/b]: l'Aqua è scarsa. Apri aste che interessano agli altri (ti pagano loro), vendi le carte inutili (3 Aqua), usa il Reddito quando non hai nulla di meglio. Le fabbriche producono carte nere: vendute in LEO valgono fino a 10 Aqua.

[b]Lungo periodo[/b]: una fabbrica su un sito ricco d'acqua diventa una stazione di rifornimento (7 serbatoi per operazione) da cui partire verso il sistema solare esterno, dove le Glorie valgono di più."""],

["Strategia avanzata", """[b]Leggerezza[/b]: ogni unità di massa in meno vale più passi di carburante. Lascia in LEO o in un avamposto ciò che non serve per la tratta.

[b]Le carte nere[/b] prodotte nello spazio sono spesso molto migliori: un propulsore nero prodotto in una fabbrica e consegnato in LEO può rendere possibili missioni impossibili con la tecnologia terrestre.

[b]Sorvoli e stagioni[/b]: Venere dà accensioni bonus solo nella stagione blu; la stagione rossa rende pericolose le fasce di radiazione. Pianifica i viaggi lunghi con il ciclo solare.

[b]Aerofrenate[/b]: Marte, Venere e i giganti gassosi si raggiungono frenando nell'atmosfera, risparmiando carburante a prezzo di un tiro di pericolo (o del FINAO).

[b]Colonie[/b]: rendono permanente il sito, danno punti e rendono sicuri gli atterraggi assistiti dalla fabbrica.

[b]Interazione[/b]: le aste sono il campo di battaglia principale; chi controlla l'asta controlla il ritmo. Proteggi con un umano i siti con fabbrica degli avversari che potresti dirottare, e viceversa.

[b]Fine partita[/b]: negli ultimi anni conviene trasformare tutto in gettoni (claim, razzo ancora in volo) e in Glorie."""],

["Uso del programma", """[b]Tavolo[/b]: al centro la mappa originale (trascina per spostarla, rotella o pizzico per lo zoom, tasto destro o due dita per ruotarla). A sinistra i giocatori e i brevetti in cima ai mazzi; a destra la tua plancia con le pile e i comandi; in basso la mano e il diario.

[b]Le carte sono i comandi[/b]: tocca una carta (in mano, in una pila o in cima a un mazzo) per ingrandirla, leggerne la traduzione e le azioni possibili con quella carta (vendere, lanciare, mettere all'asta, trasferire...).

[b]Pilota il razzo[/b]: scegli il propulsore, poi tocca una destinazione evidenziata; il programma mostra percorso, carburante e pericoli.

[b]Calcolatore di missione[/b]: elenca i siti liberi in ordine di accensioni necessarie e anni di viaggio, indicando se il tuo robonauta ha ISRU sufficiente.

[b]Online[/b]: crea una stanza dalla Nuova partita scegliendo posti «Smartphone» o «Online da casa». Gli smartphone inquadrano il QR code e ricevono le proprie scelte (la mappa resta sullo schermo comune); chi gioca da casa vede tutto il tavolo. Le partite si salvano da sole (anche su Firebase): riprendile dal menu.

[b]Computer[/b]: i posti del computer seguono la guida strategica ufficiale (appendice W) e i consigli dei giocatori esperti: il primo robonauta decide la missione; razzo più leggero possibile; propulsore efficiente in crociera ed equipaggio per atterrare; niente partenze in stagione rossa; un solo lancio per missione; aste aperte a 0 e carte rivendute per fare Aqua; dopo la prima fabbrica, robonauti e raffinerie prodotti sul posto per la seconda missione."""],
]

## consiglio per il giocatore in base alla situazione
static func consiglio(r: Regole, i: int) -> String:
	var g := r.g(i)
	var t := []
	var raz = r.pila(i, "razzo")
	var leo = r.pila(i, "leo")
	var mano: Array = g["mano"]
	var ha := {"thruster": false, "robonaut": false, "refinery": false}
	for id in mano:
		var m: String = Dati.carte[id]["mazzo"]
		if ha.has(m):
			ha[m] = true
	for c in leo["carte"]:
		if not c.get("crew", false):
			var m: String = Dati.carte[c["c"]]["mazzo"]
			if ha.has(m):
				ha[m] = true
	if raz == null:
		if not ha["thruster"]:
			t.append("[b]Ti manca un propulsore.[/b] L'equipaggio ha un motore chimico, ma per missioni vere serve un propulsore efficiente: guarda i brevetti in cima al mazzo dei propulsori e aprine l'asta.")
		if not ha["robonaut"]:
			t.append("[b]Ti manca un robonauta[/b] per prospettare. Scegline uno con ISRU adatto alla destinazione (Marte e Cerere sono molto idratati).")
		if not ha["refinery"]:
			t.append("[b]Ti manca una raffineria[/b] per costruire la fabbrica dopo il claim.")
		if not mano.is_empty():
			t.append("Hai carte in mano: lanciale in LEO (operazione Lancio) pagando la loro massa in Aqua, poi assembla il razzo con il Trasferimento.")
		if ha["thruster"] and ha["robonaut"]:
			t.append("Hai il necessario per partire: assembla il razzo in LEO trasferendo propulsore, robonauta, raffineria e supporti in una nuova pila razzo, poi carica acqua.")
	else:
		var pos := int(raz["pos"])
		if Dati.nodi[pos].has("sito"):
			var st := r.sito_info(pos)
			if int(st["claim"]) < 0 and not st["bust"]:
				t.append("Sei su un sito libero: fai l'operazione [b]Prospezione[/b] per piantare il claim.")
			elif int(st["claim"]) == i and not st["fab"]:
				t.append("Il sito è tuo: con robonauta e raffineria operativi fai [b]Industrializzazione[/b] per costruire la fabbrica.")
			elif st["fab"] and int(st["claim"]) == i:
				t.append("Hai una fabbrica qui: puoi rifornirti di 7 serbatoi, produrre carte nere, e con l'equipaggio fondare una colonia.")
		else:
			t.append("Il razzo è in volo: usa [b]Pilota il razzo[/b] e il calcolatore di missione per scegliere la destinazione. Ricorda che per atterrare serve una spinta netta maggiore della dimensione del sito.")
		if r.carburante(i) <= 2:
			t.append("Hai poco carburante: cerca un sito idratato dove rifornirti con l'ISRU, o una fabbrica.")
	if int(g["aqua"]) <= 2:
		t.append("Sei a corto di Aqua: il Reddito (+1) o la vendita di una carta (+3) rimettono in sesto le finanze. Aprire un'asta su una carta che serve a un altro ti fa pagare da lui.")
	if mano.size() >= 4:
		t.append("Hai 4 carte in mano: limite accademico, non puoi partecipare alle aste finché non ne lanci, vendi o scarti qualcuna.")
	var stg := r.stagione()
	if stg == "rosso":
		t.append("Stagione rossa: le fasce di radiazione sono più pericolose (+2) e un brillamento può colpire le pile nello spazio.")
	elif stg == "blu":
		t.append("Stagione blu: si può sorvolare Venere per accensioni bonus.")
	if t.is_empty():
		t.append("Continua a sviluppare la tua rete: nuovi claim, fabbriche, colonie e Glorie nelle zone lontane.")
	return "\n\n".join(t)
