class_name Testi
extends RefCounted
## Nomi italiani delle carte, delle fazioni e testi brevi dell'interfaccia.

const NOMI := {
	# propulsori
	"Ablative Plate": "Piastra ablativa", "Ablative Nozzle": "Ugello ablativo", "De Laval Nozzle": "Ugello di de Laval",
	"Magnetic Nozzle": "Ugello magnetico", "Dumbo": "Dumbo", "Timberwind": "Timberwind", "Hall Effect": "Effetto Hall",
	"Ion Drive": "Propulsore ionico", "Mass Driver": "Acceleratore di massa", "MPD T-wave": "MPD a onda T",
	"Metastable Helium": "Elio metastabile", "n-6Li Microfission": "Microfissione n-Li6", "Monatomic Plug Nozzle": "Ugello a spina monoatomico",
	"Vortex Confined Nozzle": "Ugello a vortice confinato", "Photon Heliogyro": "Eliogiro fotonico", "Electric Sail": "Vela elettrica",
	"Photon Kite Sail": "Vela-aquilone fotonica", "Mag Sail": "Vela magnetica", "Ponderomotive VASIMR": "VASIMR ponderomotivo",
	"Pulsed Plasmoid": "Plasmoide pulsato", "Pulsed Inductive": "Induttivo pulsato", "Dual-Stage 4-Grid": "4 griglie a doppio stadio",
	"Re Solar Moth": "Falena solare al renio", "Colliding Beam H-B Fusion": "Fusione H-B a fasci collidenti",
	# robonauti
	"Blackbody-pumped Laser": "Laser a corpo nero", "Fissile Aerosol Laser": "Laser ad aerosol fissile",
	"Cat Fusion Z-pinch Torch": "Torcia a fusione catalizzata Z-pinch", "H-B Cat Inertial": "Fusione inerziale catalizzata H-B",
	"Flywheel Tractor": "Trattore a volano", "Electrophoretic Sandworm": "Verme delle sabbie elettroforetico",
	"Free Electron Laser": "Laser a elettroni liberi", "Wakefield e-beam": "Fascio di elettroni a scia",
	"Kuck Mosquito": "Zanzara di Kuck", "Ablative Laser": "Laser ablativo", "MET Steamer": "Vaporiera MET", "Nanobot": "Nanobot",
	"Neutral Beam": "Fascio neutro", "D-D Inertial Fusion": "Fusione inerziale D-D", "Nuclear Drill": "Trivella nucleare",
	"Helical Railgun": "Cannone elicoidale", "Phase-Locked Diode Laser": "Laser a diodi agganciati in fase",
	"Lorentz-propelled Microprobe": "Microsonda a forza di Lorentz", "Rock Splitter": "Spaccaroccia", "MagBeam": "MagBeam",
	"Solar-pumped MHD Exciplex Laser": "Laser a eccimeri MHD solare", "Quantum Cascade Laser": "Laser a cascata quantica",
	"Tungsten Resistojet": "Resistogetto al tungsteno", "MITEE Arcjet": "Arcogetto MITEE",
	# raffinerie
	"Atomic Layer Deposition": "Deposizione di strati atomici", "Ilmenite Semi-conductor film": "Film semiconduttore di ilmenite",
	"Basalt Fiber Spinning": "Filatura di fibra di basalto", "Von Neumann Santa Claus Machine": "Macchina di Babbo Natale di von Neumann",
	"Carbo-Chlorination": "Carboclorurazione", "Solar Carbotherm": "Carboterma solare", "CVD Molding": "Stampaggio CVD",
	"Carbonyl Volatilization": "Volatilizzazione dei carbonili", "Electroforming": "Elettroformatura", "Impact Mold Sinter": "Sinterizzazione a impatto",
	"Fluidized Bed": "Letto fluido", "Atmospheric Scoop": "Raccoglitore atmosferico", "Foamglass Sintering": "Sinterizzazione di vetro espanso",
	"Laser-heated Pedestal Growth": "Crescita su piedistallo a laser", "Froth Flotation": "Flottazione a schiuma", "Femtochemistry": "Femtochimica",
	"In-Situ Leaching": "Lisciviazione in situ", "Termite Nest": "Termitaio", "ISRU Sabatier": "Sabatier ISRU",
	"Biophytolytic Algal Farm": "Coltura di alghe biofitolitiche", "Magma Electrolysis": "Elettrolisi del magma", "Ionosphere Lasing": "Laser ionosferico",
	"Supercritical Drying": "Essiccazione supercritica", "Solid Flame": "Fiamma solida",
	# generatori
	"AMTEC Thermoelectric": "Termoelettrico AMTEC", "JTEC H2 Thermoelectric": "Termoelettrico JTEC a H2", "Brayton Turbine": "Turbina Brayton",
	"O'Meara LSP Paralens": "Paralente LSP di O'Meara", "Cascade Photovoltaic": "Fotovoltaico a cascata", "Buckyball C60 Photovoltaic": "Fotovoltaico a fullerene C60",
	"Cascade Thermoacoustic": "Termoacustico a cascata", "Dusty Plasma MHD": "MHD a plasma polveroso",
	"Catalyzed Fission Scintillator": "Scintillatore a fissione catalizzata", "Diamonoid Electro-dynamic Tether": "Cavo elettrodinamico diamantoide",
	"Ericsson Engine": "Motore Ericsson", "Nanocomposite Thermoelectric": "Termoelettrico nanocomposito", "Flywheel Compulsator": "Compulsatore a volano",
	"Superconducting Adductor": "Adduttore superconduttore", "H2-O2 Fuel Cell": "Cella a combustibile H2-O2", "Microbial Fuel Cell": "Cella a combustibile microbica",
	"In-core Thermionic": "Termoionico nel nocciolo", "Z-pinch Microfission": "Microfissione Z-pinch", "Magnetoshell Plasma Parachute": "Paracadute al plasma magnetico",
	"Granular Rainbow Corral": "Recinto arcobaleno granulare", "Marx Capacitor Bank": "Banco di condensatori di Marx", "Casimir Battery": "Batteria di Casimir",
	"Optoelectric Nuclear Battery": "Batteria nucleare optoelettrica", "Nuclear-Pumped Excimer Flashlamp": "Lampada a eccimeri a pompaggio nucleare",
	"Photon Tether Rectenna": "Rectenna a cavo fotonico", "Palmer LSP Aerosol Lens": "Lente ad aerosol LSP di Palmer",
	"Radioisotope Stirling": "Stirling a radioisotopi", "Triggered Decay Nuclear Battery": "Batteria nucleare a decadimento indotto",
	"Rankine MHD": "MHD Rankine", "MHD Open-Cycle": "MHD a ciclo aperto", "Rankine Solar Dynamic": "Rankine solare dinamico",
	"Rankine Multiphase": "Rankine multifase", "Solar Stirling": "Stirling solare", "Thermo-Photovoltaic": "Termofotovoltaico",
	# reattori
	"Cermet NERVA Fission": "Fissione NERVA a cermet", "Pulsed NTR Fission": "Fissione NTR pulsata",
	"D-D Fusion Magneto-Inertial": "Fusione D-D magneto-inerziale", "H-B Fusion Reciprocating Plasmoid": "Fusione H-B a plasmoide alternato",
	"D-T Fusion Tokamak": "Tokamak a fusione D-T", "Antimatter GDM": "Antimateria GDM", "D-T Gun Fusion": "Fusione D-T a cannone",
	"Macron Blowpipe Fusion": "Fusione a cerbottana di macroni", "Lyman Alpha Trap": "Trappola Lyman alfa", "Free Radical Hydrogen Trap": "Trappola di idrogeno radicale",
	"Metallic Hydrogen": "Idrogeno metallico", "Fission-augmented D-T Inertial Fusion": "Fusione inerziale D-T potenziata a fissione",
	"Mini-Mag RF Paul Trap": "Trappola di Paul RF mini-mag", "Ultracold Neutrons": "Neutroni ultrafreddi", "Pebble Bed Fission": "Fissione a letto di sfere",
	"VCR Light Bulb Fission": "Fissione a lampadina VCR", "Penning Trap": "Trappola di Penning", "3He-D Fusion Mirror Cell": "Cella a specchio a fusione He3-D",
	"Project Orion": "Progetto Orion", "Project Valkyrie": "Progetto Valkyrie", "Rubbia Thin Film Fission Hohlraum": "Hohlraum a film sottile di Rubbia",
	"Positronium Bottle": "Bottiglia di positronio", "Supercritical Water Fission": "Fissione ad acqua supercritica", "H-6Li Fusor": "Fusore H-Li6",
	# radiatori
	"Bubble Membrane": "Membrana a bolla", "Electrostatic Membrane": "Membrana elettrostatica", "Dielectric X-Ray Window": "Finestra dielettrica a raggi X",
	"Graphene Crystal X-Ray Mirror": "Specchio X a cristallo di grafene", "ETHER Charged Dust": "Polvere carica ETHER", "Curie Point": "Punto di Curie",
	"Li Heatsink Fountain": "Fontana dissipatrice al litio", "Thermochemical Heatsink Fountain": "Fontana dissipatrice termochimica",
	"Magnetocaloric Refrigerator": "Frigorifero magnetocalorico", "Nuclear Fuel Spin Polarizer": "Polarizzatore di spin del combustibile",
	"Microtube Array": "Matrice di microtubi", "Marangoni Flow": "Flusso di Marangoni", "Mo/Li Heat Pipe": "Tubo di calore Mo/Li", "Tin Droplet": "Goccioline di stagno",
	"Qu Tube": "Tubo Qu", "ANDR/In Dream Pipe": "Tubo dei sogni ANDR/In", "Salt-cooled Reflux Tube": "Tubo a riflusso salino",
	"Buckytube Filament": "Filamento di nanotubi", "SS/NaK Pumped Loop": "Circuito pompato acciaio/NaK", "Hula-Hoop": "Hula-hoop",
	"Steel/Pb-Bi Pumped Loop": "Circuito pompato acciaio/Pb-Bi", "Pulsating Heat Pipe": "Tubo di calore pulsante",
	"Ti/K Heat Pipe": "Tubo di calore Ti/K", "Flux-pinned Superthermal": "Supertermico a flusso bloccato",
	# equipaggi
	"ESA Space Unionists": "Sindacalisti spaziali ESA", "Anonymous P2P": "Anonymous P2P", "NASA Astronauts": "Astronauti NASA",
	"ISRO Glavcosmonauts": "Glavcosmonauti ISRO", "Taikonauts": "Taikonauti", "Roscosmos": "Roscosmos",
	"Shimizu Corp Entrepreneurs": "Imprenditori Shimizu Corp", "NASRDA Astronauts": "Astronauti NASRDA",
	"United Nations Cosmonauts": "Cosmonauti delle Nazioni Unite", "B612 Foundation": "Fondazione B612", "SpaceX": "SpaceX",
	"Norse Astronauts": "Astronauti norreni",
}

const IDEOLOGIE := {"Equality": "Uguaglianza", "Honor": "Onore", "Authority": "Autorità", "Freedom": "Libertà", "Unity": "Unità", "Individuality": "Individualità"}

## testo delle abilità delle carte (fascia colorata), in italiano
const ABILITA := {
	"reroll_raygun": "Un nuovo tiro di dimensione per operazione se fallisci con questo raygun.",
	"magbeam": "Se spinto dal Powersat: ISRU 2 e spinta base 6.",
	"ilmenite_powersat": "Industrializzando un sito non atmosferico di dimensione 8+ ottieni il Powersat.",
	"isru_meno1": "Equipaggi e robonauti colocati hanno ISRU -1.",
	"no_robonaut_interni": "Nelle zone di Mercurio, Venere e Terra industrializzi senza robonauta.",
	"size_S_meno3": "-3 ai tiri di dimensione colocati sui siti S.",
	"size_meno1": "-1 ai tiri di dimensione colocati.",
	"aerostati_idr2": "Mangia-aria; gli aerostati adiacenti o colocati valgono 2 gocce d'acqua.",
	"size_raygun_meno1": "-1 ai tiri di dimensione colocati con raygun.",
	"refuel_doppio": "Raddoppia i serbatoi dei rifornimenti al sito colocati.",
	"termite": "Come operazione, metti un claim su un sito sterile di dimensione 2+.",
	"size_D_meno2": "-2 ai tiri di dimensione colocati sui siti D.",
	"ionosfera_powersat": "Industrializzando un sito atmosferico ottieni il Powersat.",
	"industria_gratis": "L'industrializzazione colocata è un'azione gratuita.",
	"aerofreno_sicuro": "La pila entra in aerofrenata senza tiro di pericolo. Non sostiene Bernal né industrializzazione.",
	"isru_aerostati_meno2": "Mangia-aria; -2 all'ISRU colocata sugli aerostati.",
	"valkyrie": "Se attivato, dismette le carte della pila con resistenza alle radiazioni inferiore a 4.",
	"pesante_uso_singolo": "Lato pesante: un solo uso.",
	"raffredda_supporti": "Richiede un generatore elettrico. Può raffreddare i propri supporti.",
}

static func nome_carta(en: String) -> String:
	return NOMI.get(en, en)

static func nome_fazione(eq: Dictionary) -> String:
	return nome_carta(eq["nome"])

static func simbolo_req(sim: String) -> String:
	return {"B": "reattore a impulsi", "P": "reattore a plasma", "X": "reattore esotico", "e": "generatore elettrico",
		"p": "generatore a impulsi", "T": "therm"}.get(sim, sim)

## descrizione compatta dei requisiti di supporto
static func requisiti(req: Array) -> String:
	if req.is_empty():
		return "nessun supporto"
	var parti := []
	var therm := 0
	for gr in req:
		if gr.size() == 1 and gr[0] == "T":
			therm += 1
			continue
		var alt := []
		for s in gr:
			alt.append(simbolo_req(s))
		parti.append(" o ".join(alt))
	if therm > 0:
		parti.append("%d therm" % therm)
	return ", ".join(parti)
