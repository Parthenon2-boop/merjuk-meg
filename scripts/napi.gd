class_name Napi
extends RefCounted
## „Napi becslés”: egyszemélyes mód, naponta ugyanaz az 5 kérdés mindenkinek (a mag a dátum).
## Pontozás a közelség szerint: a tipp és a helyes válasz arányának logaritmusa számít, így
## a kétszeres tévedés ugyanannyit ér, akár alá, akár fölé lőtt a játékos.
## Itt csak a tiszta logika van (tesztelhető); a mentés az Adat-ban, a képernyők a main.gd-ben.

const KERDES_DB := 5
const MAX_PONT := 100


## a nap sorszáma (1970-01-01 óta) egy „ÉÉÉÉ-HH-NN” dátumból
static func nap_sorszam(datum: String) -> int:
	return int(Time.get_unix_time_from_datetime_string(datum + "T12:00:00") / 86400)


## a mai (helyi) dátum
static func ma() -> String:
	return Time.get_date_string_from_system()


## a mag a dátumból: minden gépen és platformon ugyanaz (nem a String.hash-re támaszkodik)
static func mag(datum: String) -> int:
	var r := 0
	for ch in datum:
		r = (r * 131 + ch.unicode_at(0)) % 2147483647
	return r + 1


## a nap 5 kérdése: [[kártya, lehetőség], …] – különböző kártyákról
static func kerdesek(datum: String) -> Array:
	var db := Szabaly.kartya_db()
	if db == 0:
		return []
	var a := {"rng": mag(datum)}
	# néhány üres lépés, hogy a közeli dátumok magjai jobban szétszóródjanak
	for i in 7:
		Szabaly._rnd(a)
	var r: Array = []
	var volt: Array = []
	while r.size() < mini(KERDES_DB, db):
		var k := Szabaly._rnd_int(a, db)
		if k in volt:
			continue
		volt.append(k)
		var c: Dictionary = Szabaly.adat()["kartyak"][k]
		r.append([k, Szabaly._rnd_int(a, c["a"].size())])
	return r


## pontszám egy kérdésre (0–100): telitalálat 100, tízszeres tévedés (vagy rosszabb) 0
static func pont(tipp: float, valasz: float) -> int:
	if tipp <= 0.0 or valasz <= 0.0:
		return 0
	if absf(Szabaly.kerekit(tipp) - valasz) < 1e-6:
		return MAX_PONT
	var t := absf(log(tipp / valasz)) / log(10.0)
	return clampi(int(roundf(MAX_PONT * (1.0 - t))), 0, MAX_PONT - 1)


## a megosztható jel (a válasz elárulása nélkül)
static func jel(tipp: float, valasz: float) -> String:
	if tipp <= 0.0 or valasz <= 0.0:
		return "⬛"
	if absf(Szabaly.kerekit(tipp) - valasz) < 1e-6:
		return "🎯"
	var arany := maxf(tipp / valasz, valasz / tipp)
	if arany <= 1.1:
		return "🟩"
	if arany <= 1.5:
		return "🟨"
	if arany <= 2.0:
		return "🟧"
	return "🟥"


## ugyanez színnel a képernyőre (az emojit a betűtípus nem biztos, hogy tudja)
static func jel_szin(j: String) -> Color:
	match j:
		"🎯": return Color("ffd23f")
		"🟩": return Color("3ccf6e")
		"🟨": return Color("f2d13a")
		"🟧": return Color("f28c28")
		"🟥": return Color("e0413a")
	return Color("404040")


## a megosztandó szöveg: dátum, jelek, pontszám, sorozat – a helyes válaszok nélkül
static func megosztas(datum: String, tippek: Array, valaszok: Array, sorozat: int, nyelv: String) -> String:
	var jelek := ""
	var ossz := 0
	for i in tippek.size():
		jelek += jel(float(tippek[i]), float(valaszok[i]))
		ossz += pont(float(tippek[i]), float(valaszok[i]))
	var cim := "Mérjük Meg! – Napi becslés" if nyelv == "hu" else "Mérjük Meg! – Daily estimate"
	var s := "%s %s\n%s %d/%d" % [cim, datum, jelek, ossz, KERDES_DB * MAX_PONT]
	if sorozat > 1:
		s += "\n🔥 %d" % sorozat
	return s


## a nap lezárása: sorozat (egymást követő napok) és legjobb eredmény frissítése
## all: {"utolso_nap": int, "sorozat": int, "legjobb": int} – az új állapotot adja vissza
static func lezar(all: Dictionary, nap: int, ossz: int) -> Dictionary:
	var r := all.duplicate()
	var utolso := int(all.get("utolso_nap", -10))
	if utolso == nap:
		return r   # ma már lezárta
	r["sorozat"] = int(all.get("sorozat", 0)) + 1 if utolso == nap - 1 else 1
	r["legjobb"] = maxi(int(all.get("legjobb", 0)), ossz)
	r["utolso_nap"] = nap
	return r
