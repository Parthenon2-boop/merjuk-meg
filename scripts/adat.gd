extends Node
## Beállítások, statisztika és mentés (user://).

var mappa := "user://"
var beall := {"nev": "", "nyelv": "", "zene": 0.45, "hang": 0.8, "teljes": false,
	"azon": "", "tempo": 1.0}
var stat := {}
const STAT_ALAP := {"jatszott": 0, "nyert": 0, "pont": 0, "legjobb": 0, "gyoztes": 0, "telitalalat": 0,
	"jelolo": 0, "ido": 0.0}


func _ready() -> void:
	betolt()


func betolt() -> void:
	var b := _olvas("beallitas.json")
	for k in beall:
		if b.has(k) and (typeof(b[k]) == typeof(beall[k]) or (typeof(beall[k]) != TYPE_STRING and typeof(b[k]) == TYPE_FLOAT)):
			beall[k] = type_convert(b[k], typeof(beall[k]))
	if beall["nyelv"] == "":
		var n := OS.get_locale_language()
		beall["nyelv"] = n if n in Nyelv.NYELVEK else "en"
	if beall["azon"] == "":
		beall["azon"] = "%08x%08x" % [randi(), randi()]
		ment_beall()
	Nyelv.aktualis = beall["nyelv"]
	stat = STAT_ALAP.duplicate()
	var s := _olvas("statisztika.json")
	for k in stat:
		if s.has(k):
			stat[k] = float(s[k])


## a játékos neve: amit beírt (átírható a Beállításokban és az Új játék menüben); ha nem írt semmit,
## a fiókja neve (a launcher vagy a honlap belépése adja); végső esetben „Játékos”
func nev() -> String:
	var n: String = str(beall["nev"]).strip_edges()
	if n != "":
		return n
	if Fiok.nev.strip_edges() != "":
		return Fiok.nev.strip_edges().left(16)
	return Nyelv.t("jatekos")


func _olvas(f: String) -> Dictionary:
	var p := mappa + f
	if not FileAccess.file_exists(p):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
	return d if d is Dictionary else {}


func _ir(f: String, d: Dictionary) -> void:
	var fa := FileAccess.open(mappa + f, FileAccess.WRITE)
	if fa:
		fa.store_string(JSON.stringify(d))


func ment_beall() -> void:
	_ir("beallitas.json", beall)


## a meccs végén, az „én” szemszögéből
func meccs_vege(a: Dictionary, en: int) -> void:
	if en < 0 or en >= a["jatekosok"].size():
		return
	var p := int(a["jatekosok"][en]["pont"])
	stat["jatszott"] += 1
	if en in a.get("nyertesek", []).map(func(x): return int(x)):
		stat["nyert"] += 1
	stat["pont"] += p
	stat["legjobb"] = maxf(float(stat["legjobb"]), p)
	for e in a["naplo"]:
		if str(e.get("t", "")) != "eredmeny":
			continue
		var gy: Array = e["gyoztes"].map(func(x): return int(x))
		if en in gy:
			stat["gyoztes"] += 1
			if absf(float(e["tippek"].get(str(en), -1.0)) - float(e["valasz"])) < 1e-6:
				stat["telitalalat"] += 1
		if int(e["jelolok"].get(str(en), -1)) in gy:
			stat["jelolo"] += 1
	stat["ido"] += float(a.get("ido", 0.0))
	_ir("statisztika.json", stat)


func stat_torol() -> void:
	stat = STAT_ALAP.duplicate()
	_ir("statisztika.json", stat)


func ment_jatek(mentes: Dictionary) -> void:
	_ir("mentes.json", mentes)


func mentett_jatek() -> Dictionary:
	var d := _olvas("mentes.json")
	if not d.has("a") or str(d["a"].get("nyertes", "x")) != "":
		return {}
	return d


func torol_mentes() -> void:
	if FileAccess.file_exists(mappa + "mentes.json"):
		DirAccess.remove_absolute(mappa + "mentes.json")
