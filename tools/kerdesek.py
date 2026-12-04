# -*- coding: utf-8 -*-
"""A Mérjük Meg! kérdései: mértékegységek és alanyok valós méretei -> kártyák (adat/kerdesek.json).

Minden kérdés: „Hány <egység> <magas|hosszú|nehéz> <alany>?”  A választ a játék számolja:
alany értéke / egység értéke.  Az értékek közismert, kerekített átlagadatok (lexikonok, gyártói
és szabványadatok); ahol az adat szóródik (állatok, tárgyak), a jellemző értéket vettük, és a
felfedéskor a játék kiírja mindkét alapadatot, így a kérdés mindig ellenőrizhető.

Futtatás: python tools/kerdesek.py  ->  adat/kerdesek.json + statisztika
"""
import json, math, random, os, sys

M, H, S = "m", "h", "s"   # magasság (méter), hossz (méter), tömeg (kg)

# ── Mértékegységek ──────────────────────────────────────────────────────
# id: (magyar név a kérdésben, angol többes szám, {dimenzió: érték}, magyar megjegyzés, angol megjegyzés)
EGYSEG = {
    "a4":        ("A4-es lap", "A4 sheets", {H: 0.297, M: 0.297, S: 0.005}, "80 g/m²-es papír", "80 gsm paper"),
    "ceruza":    ("ceruza", "pencils", {H: 0.18}, "új grafitceruza", "new pencil"),
    "gyufa":     ("gyufaszál", "matchsticks", {H: 0.047}, "", ""),
    "banan":     ("banán", "bananas", {H: 0.19, S: 0.12}, "közepes", "medium"),
    "pizza":     ("pizza", "pizzas", {H: 0.32}, "32 cm-es", "32 cm"),
    "bakelit":   ("bakelitlemez", "vinyl records", {H: 0.305}, "nagylemez", "LP"),
    "lego":      ("LEGO-kocka", "LEGO bricks", {H: 0.032, M: 0.0096, S: 0.0023}, "2×4-es", "2×4"),
    "rizs":      ("rizsszem", "grains of rice", {H: 0.006, S: 0.000025}, "hosszú szemű", "long grain"),
    "szazas":    ("százforintos", "100-forint coins", {H: 0.0238, S: 0.008}, "", ""),
    "telefon":   ("okostelefon", "smartphones", {H: 0.15, S: 0.19}, "", ""),
    "teniszuto": ("teniszütő", "tennis rackets", {H: 0.685}, "", ""),
    "bicikli":   ("bicikli", "bicycles", {H: 1.75, S: 13}, "felnőtt", "adult"),
    "agy":       ("franciaágy", "double beds", {H: 2.0}, "", ""),
    "auto":      ("személyautó", "cars", {H: 4.5, M: 1.5, S: 1300}, "középkategóriás", "mid-size"),
    "busz":      ("városi busz", "city buses", {H: 12.0, M: 3.0, S: 11000}, "12 méteres, üresen", "12 m, empty"),
    "emeletes":  ("emeletes busz", "double-decker buses", {M: 4.4}, "londoni", "London"),
    "villamos":  ("Combino villamos", "Combino trams", {H: 54.0}, "budapesti, 6 részes", "Budapest, 6 sections"),
    "kontener":  ("konténer", "shipping containers", {H: 12.19, M: 2.59, S: 3750}, "40 lábas, üres", "40 ft, empty"),
    "vagon":     ("vasúti kocsi", "railway coaches", {H: 26.4}, "személykocsi", "passenger coach"),
    "teniszpalya": ("teniszpálya", "tennis courts", {H: 23.77}, "hossza", "length"),
    "kosarpalya": ("kosárlabdapálya", "basketball courts", {H: 28.0}, "hossza", "length"),
    "medence":   ("olimpiai medence", "Olympic pools", {H: 50.0}, "hossza", "length"),
    "focipalya": ("focipálya", "football pitches", {H: 105.0}, "hossza", "length"),
    "focikapu":  ("focikapu", "football goals", {H: 7.32, M: 2.44}, "", ""),
    "lanchid":   ("Lánchíd", "Chain Bridges", {H: 375.0}, "Budapest", "Budapest"),
    "teniszlabda": ("teniszlabda", "tennis balls", {M: 0.067, S: 0.058}, "", ""),
    "focilabda": ("focilabda", "footballs", {M: 0.22, S: 0.43}, "5-ös méret", "size 5"),
    "kosarlabda": ("kosárlabda", "basketballs", {M: 0.24, S: 0.62}, "7-es méret", "size 7"),
    "golflabda": ("golflabda", "golf balls", {M: 0.0427, S: 0.0459}, "", ""),
    "pingpong":  ("pingponglabda", "ping-pong balls", {M: 0.04, S: 0.0027}, "", ""),
    "bowling":   ("bowlinggolyó", "bowling balls", {S: 7.26}, "a legnehezebb", "heaviest"),
    "tegla":     ("tégla", "bricks", {H: 0.25, M: 0.065, S: 3.3}, "kisméretű, fektetve", "standard, lying flat"),
    "rubik":     ("Rubik-kocka", "Rubik's Cubes", {M: 0.057, H: 0.057, S: 0.1}, "", ""),
    "palack":    ("másfél literes palack", "1.5-litre bottles", {M: 0.32, S: 1.53}, "vízzel tele", "full of water"),
    "huto":      ("hűtőszekrény", "fridges", {M: 1.85, S: 65}, "kombinált", "fridge-freezer"),
    "ajto":      ("szobaajtó", "doors", {M: 2.0}, "", ""),
    "emelet":    ("panelházi emelet", "storeys", {M: 2.8}, "", ""),
    "kosargyuru": ("kosárgyűrű", "basketball hoops", {M: 3.05}, "magassága", "height"),
    "ember":     ("felnőtt ember", "adults", {M: 1.7, S: 75}, "átlagos", "average"),
    "zsiraf":    ("zsiráf", "giraffes", {M: 5.0, S: 1200}, "kifejlett hím", "adult male"),
    "eiffel":    ("Eiffel-torony", "Eiffel Towers", {M: 330.0, S: 10100000}, "", ""),
    "kheopsz":   ("Kheopsz-piramis", "Great Pyramids", {M: 139.0}, "mai magassága", "present height"),
    "puli":      ("puli", "Puli dogs", {M: 0.42, S: 13}, "marmagasság", "at the shoulder"),
    "cukor":     ("kilós zacskó cukor", "1 kg bags of sugar", {S: 1.0}, "", ""),
    "vodor":     ("vödör víz", "buckets of water", {S: 10.0}, "10 literes", "10 litres"),
    "cement":    ("zsák cement", "sacks of cement", {S: 25.0}, "", ""),
    "tojas":     ("tyúktojás", "hen's eggs", {S: 0.058, H: 0.057}, "M-es", "medium"),
    "dinnye":    ("görögdinnye", "watermelons", {S: 6.0}, "átlagos", "average"),
    "tyuk":      ("tyúk", "hens", {S: 2.0}, "", ""),
    "macska":    ("házimacska", "house cats", {S: 4.5, H: 0.46}, "farok nélkül", "without tail"),
    "tehen":     ("tehén", "cows", {S: 650}, "tejelő", "dairy cow"),
    "elefant":   ("afrikai elefánt", "African elephants", {S: 6000, M: 3.2}, "bika", "bull"),
    "mosogep":   ("mosógép", "washing machines", {S: 65, M: 0.85}, "", ""),
    "turorudi":  ("Túró Rudi", "Túró Rudi bars", {S: 0.03}, "", ""),
}

# ── Alanyok ─────────────────────────────────────────────────────────────
# id: (magyar, névelővel; angol, névelővel; {dimenzió: érték}; megjegyzés hu; megjegyzés en)
ALANY = {
    # állatok
    "zsiraf":   ("egy zsiráf", "a giraffe", {M: 5.0, S: 1200}, "kifejlett hím", "adult male"),
    "elefant":  ("egy afrikai elefánt", "an African elephant", {M: 3.2, S: 6000}, "bika", "bull"),
    "balna":    ("egy kék bálna", "a blue whale", {H: 25.0, S: 110000}, "kifejlett, átlagos", "average adult"),
    "jegesmedve": ("egy jegesmedve", "a polar bear", {H: 2.4, S: 450}, "hím", "male"),
    "strucc":   ("egy strucc", "an ostrich", {M: 2.4, S: 110}, "hím", "male"),
    "vizilo":   ("egy víziló", "a hippo", {S: 1500}, "", ""),
    "orrszarvu": ("egy fehér orrszarvú", "a white rhino", {S: 2300}, "", ""),
    "gorilla":  ("egy gorilla", "a gorilla", {M: 1.7, S: 170}, "hím, felegyenesedve", "male, standing"),
    "panda":    ("egy óriáspanda", "a giant panda", {S: 100}, "", ""),
    "pingvin":  ("egy császárpingvin", "an emperor penguin", {M: 1.1, S: 30}, "", ""),
    "kolibri":  ("egy kolibri", "a hummingbird", {S: 0.003}, "rubintorkú", "ruby-throated"),
    "eger":     ("egy házi egér", "a house mouse", {H: 0.08, S: 0.02}, "farok nélkül", "without tail"),
    "trex":     ("egy Tyrannosaurus rex", "a Tyrannosaurus rex", {H: 12.0, S: 8000}, "becslés", "estimate"),
    "cetcapa":  ("egy cetcápa", "a whale shark", {H: 12.0}, "kifejlett", "adult"),
    "krokodil": ("egy bordás krokodil", "a saltwater crocodile", {H: 5.0, S: 500}, "hím", "male"),
    "anakonda": ("egy anakonda", "an anaconda", {H: 5.0}, "zöld anakonda", "green anaconda"),
    "lo":       ("egy ló", "a horse", {M: 1.6, S: 550}, "marmagasság", "at the withers"),
    "teve":     ("egy teve", "a camel", {M: 2.0, S: 500}, "egypúpú, púppal", "dromedary, with hump"),
    "kenguru":  ("egy vörös kenguru", "a red kangaroo", {M: 1.5, S: 85}, "hím", "male"),
    "koala":    ("egy koala", "a koala", {S: 9.0}, "", ""),
    "tehen":    ("egy tehén", "a cow", {M: 1.45, S: 650}, "tejelő", "dairy cow"),
    "macska":   ("egy házimacska", "a house cat", {S: 4.5}, "", ""),
    "puli":     ("egy puli", "a Puli dog", {M: 0.42, S: 13}, "marmagasság", "at the shoulder"),
    "szurkemarha": ("egy magyar szürke bika", "a Hungarian Grey bull", {S: 850}, "", ""),
    "mangalica": ("egy mangalica", "a Mangalica pig", {S: 250}, "kifejlett", "adult"),
    "tyuk":     ("egy tyúk", "a hen", {S: 2.0}, "", ""),
    # emberek
    "ferfi":    ("egy átlagos magyar férfi", "an average Hungarian man", {M: 1.76}, "", ""),
    "no":       ("egy átlagos magyar nő", "an average Hungarian woman", {M: 1.64}, "", ""),
    "wadlow":   ("a valaha élt legmagasabb ember", "the tallest man ever", {M: 2.72}, "Robert Wadlow", "Robert Wadlow"),
    "nba":      ("egy átlagos NBA-kosaras", "an average NBA player", {M: 1.98}, "", ""),
    "ember":    ("egy felnőtt ember", "an adult", {S: 75}, "átlagos", "average"),
    # épületek, emlékművek, természet
    "eiffel":   ("az Eiffel-torony", "the Eiffel Tower", {M: 330.0, S: 10100000}, "", ""),
    "szabadsag": ("a Szabadság-szobor", "the Statue of Liberty", {M: 93.0}, "talapzattal", "with pedestal"),
    "burdzs":   ("a Burdzs Kalifa", "the Burj Khalifa", {M: 828.0}, "", ""),
    "kheopsz":  ("a Kheopsz-piramis", "the Great Pyramid", {M: 139.0, S: 6.0e9}, "mai magassága; kb. 6 millió tonna", "present height; c. 6 million tonnes"),
    "pisa":     ("a pisai ferde torony", "the Leaning Tower of Pisa", {M: 56.0}, "", ""),
    "bigben":   ("a Big Ben tornya", "Big Ben's tower", {M: 96.0}, "", ""),
    "parlament": ("az Országház", "the Hungarian Parliament", {M: 96.0}, "a kupola", "the dome"),
    "bazilika": ("a Szent István-bazilika", "St Stephen's Basilica", {M: 96.0}, "", ""),
    "everest":  ("a Mount Everest", "Mount Everest", {M: 8849.0}, "tengerszint felett", "above sea level"),
    "kekes":    ("a Kékes", "Kékes (Hungary's highest peak)", {M: 1014.0}, "tengerszint felett", "above sea level"),
    "montblanc": ("a Mont Blanc", "Mont Blanc", {M: 4806.0}, "tengerszint felett", "above sea level"),
    "gellert":  ("a Gellért-hegy", "Gellért Hill", {M: 235.0}, "tengerszint felett", "above sea level"),
    "niagara":  ("a Niagara Patkó-vízesése", "Niagara's Horseshoe Falls", {M: 51.0}, "", ""),
    "angel":    ("az Angel-vízesés", "Angel Falls", {M: 979.0}, "", ""),
    "krisztus": ("a riói Megváltó Krisztus-szobor", "Christ the Redeemer", {M: 38.0}, "talapzattal", "with pedestal"),
    "empire":   ("az Empire State Building", "the Empire State Building", {M: 381.0}, "a tetejéig", "to the roof"),
    "skytree":  ("a Tokyo Skytree", "the Tokyo Skytree", {M: 634.0}, "", ""),
    "londoneye": ("a London Eye", "the London Eye", {M: 135.0}, "", ""),
    "hyperion": ("a világ legmagasabb fája", "the world's tallest tree", {M: 116.0}, "Hyperion, mamutfenyő", "Hyperion, redwood"),
    "sherman":  ("a General Sherman óriás mamutfenyő", "the General Sherman tree", {M: 84.0}, "", ""),
    "saturn":   ("a Saturn V holdrakéta", "the Saturn V rocket", {M: 110.6, S: 2970000}, "üzemanyaggal", "fuelled"),
    "monalisa": ("a Mona Lisa", "the Mona Lisa", {M: 0.77}, "a festmény", "the painting"),
    # járművek
    "titanic":  ("a Titanic", "the Titanic", {H: 269.0}, "", ""),
    "a380":     ("egy Airbus A380", "an Airbus A380", {H: 72.7, S: 277000}, "üresen", "empty"),
    "b737":     ("egy Boeing 737", "a Boeing 737", {H: 39.5, S: 41400}, "-800, üresen", "-800, empty"),
    "iss":      ("a Nemzetközi Űrállomás", "the International Space Station", {H: 109.0, S: 420000}, "a napelemszárnyakkal", "with solar arrays"),
    "kamion":   ("egy megrakott kamion", "a loaded lorry", {S: 40000}, "EU-s legnagyobb össztömeg", "EU maximum"),
    "tank":     ("egy Leopard 2 harckocsi", "a Leopard 2 tank", {S: 62000}, "", ""),
    "f1":       ("egy Forma–1-es autó", "a Formula 1 car", {S: 798}, "minimális tömeg, pilótával", "minimum, with driver"),
    "auto":     ("egy személyautó", "a car", {H: 4.5, S: 1300}, "", ""),
    "busz":     ("egy városi busz", "a city bus", {H: 12.0, S: 11000}, "üresen", "empty"),
    "emeletes": ("egy londoni emeletes busz", "a London double-decker", {M: 4.4}, "", ""),
    "villamos": ("egy budapesti Combino villamos", "a Budapest Combino tram", {H: 54.0}, "", ""),
    "bicikli":  ("egy bicikli", "a bicycle", {S: 13}, "", ""),
    "vagon":    ("egy vasúti személykocsi", "a railway coach", {H: 26.4}, "", ""),
    # utak, hidak, távolságok
    "lanchid":  ("a Lánchíd", "the Chain Bridge", {H: 375.0}, "Budapest", "Budapest"),
    "goldengate": ("a Golden Gate híd", "the Golden Gate Bridge", {H: 2737.0}, "teljes hossza", "total length"),
    "margit":   ("a Margit-sziget", "Margaret Island", {H: 2500.0}, "", ""),
    "andrassy": ("az Andrássy út", "Andrássy Avenue", {H: 2310.0}, "", ""),
    "balaton":  ("a Balaton", "Lake Balaton", {H: 77000.0}, "", ""),
    "duna":     ("a Duna", "the Danube", {H: 2850000.0}, "", ""),
    "magyarorszag": ("Magyarország nyugatról keletre", "Hungary from west to east", {H: 526000.0}, "", ""),
    "nagyfal":  ("a kínai nagy fal", "the Great Wall of China", {H: 21196000.0}, "minden szakasza együtt", "all sections"),
    "hold":     ("a Föld–Hold távolság", "the Earth–Moon distance", {H: 384400000.0}, "átlagos", "average"),
    "egyenlito": ("az Egyenlítő", "the Equator", {H: 40075000.0}, "", ""),
    "maraton":  ("a maratoni táv", "a marathon", {H: 42195.0}, "", ""),
    "csatorna": ("a Csatorna-alagút", "the Channel Tunnel", {H: 50450.0}, "", ""),
    "focipalya": ("egy focipálya", "a football pitch", {H: 105.0}, "", ""),
    "teniszpalya": ("egy teniszpálya", "a tennis court", {H: 23.77}, "", ""),
    "kosarpalya": ("egy kosárlabdapálya", "a basketball court", {H: 28.0}, "", ""),
    "medence":  ("egy olimpiai medence", "an Olympic pool", {H: 50.0}, "", ""),
    # tárgyak
    "zongora":  ("egy hangversenyzongora", "a concert grand piano", {H: 2.74, S: 480}, "", ""),
    "gitar":    ("egy gitár", "a guitar", {H: 1.0}, "akusztikus", "acoustic"),
    "teniszuto": ("egy teniszütő", "a tennis racket", {H: 0.685}, "", ""),
    "agy":      ("egy franciaágy", "a double bed", {H: 2.0}, "", ""),
    "kad":      ("egy fürdőkád", "a bathtub", {H: 1.7}, "", ""),
    "rubik":    ("egy Rubik-kocka", "a Rubik's Cube", {M: 0.057, S: 0.1}, "", ""),
    "turorudi": ("egy Túró Rudi", "a Túró Rudi bar", {S: 0.03}, "", ""),
    "huto":     ("egy hűtőszekrény", "a fridge", {M: 1.85, S: 65}, "", ""),
    "mosogep":  ("egy mosógép", "a washing machine", {S: 65}, "", ""),
    "tegla":    ("egy tégla", "a brick", {S: 3.3}, "", ""),
    "dinnye":   ("egy görögdinnye", "a watermelon", {S: 6.0}, "", ""),
    "bowling":  ("egy bowlinggolyó", "a bowling ball", {S: 7.26}, "", ""),
    "focilabda": ("egy focilabda", "a football", {S: 0.43}, "", ""),
    "telefon":  ("egy okostelefon", "a smartphone", {H: 0.15, S: 0.19}, "", ""),
    "kontener": ("egy konténer", "a shipping container", {H: 12.19, S: 3750}, "40 lábas, üres", "40 ft, empty"),
    "ajto":     ("egy szobaajtó", "a door", {M: 2.0}, "", ""),
    "kosargyuru": ("a kosárgyűrű", "a basketball hoop", {M: 3.05}, "magassága", "height"),
    "focikapu": ("egy focikapu", "a football goal", {H: 7.32, M: 2.44}, "szélessége / magassága", "width / height"),
}

MIN_ARANY, MAX_ARANY = 1.8, 120000.0
KARTYA_DB_EGYSEGENKENT = 1


def kartyak(rnd: random.Random) -> list:
    hasznalt = set()
    hasznalat = {}
    ki = []
    for eid, (_, _, edim, _, _) in EGYSEG.items():
        for d, ev in edim.items():
            jelolt = []
            for aid, (_, _, adim, _, _) in ALANY.items():
                if d not in adim or aid == eid or (eid, d, aid) in hasznalt:
                    continue
                r = adim[d] / ev
                if MIN_ARANY <= r <= MAX_ARANY:
                    jelolt.append((math.log10(r), aid))
            jelolt.sort()
            # 8-as kártyák: a lehetőségek nagyságrendben szétszórva
            for _ in range(KARTYA_DB_EGYSEGENKENT):
                jelolt = [j for j in jelolt if (eid, d, j[1]) not in hasznalt]
                if len(jelolt) < 8:
                    break
                lepes = len(jelolt) / 8.0
                valasztott = []
                for i in range(8):
                    # a nagyságrendi sávból a legritkábban használt alany (hogy minden alany sorra kerüljön)
                    sav = [j[1] for j in jelolt[int(i * lepes):max(int((i + 1) * lepes), int(i * lepes) + 1)] if j[1] not in valasztott]
                    if sav:
                        rnd.shuffle(sav)
                        valasztott.append(min(sav, key=lambda x: hasznalat.get(x, 0)))
                for j in jelolt:
                    if len(valasztott) >= 8:
                        break
                    if j[1] not in valasztott:
                        valasztott.append(j[1])
                for aid in valasztott:
                    hasznalt.add((eid, d, aid))
                    hasznalat[aid] = hasznalat.get(aid, 0) + 1
                ki.append({"e": eid, "d": d, "a": valasztott})
    return ki


def main():
    rnd = random.Random(2026)
    k = kartyak(rnd)
    out = {
        "egysegek": {i: {"hu": v[0], "en": v[1], "dim": v[2], "mhu": v[3], "men": v[4]} for i, v in EGYSEG.items()},
        "alanyok": {i: {"hu": v[0], "en": v[1], "dim": v[2], "mhu": v[3], "men": v[4]} for i, v in ALANY.items()},
        "kartyak": k,
    }
    gyoker = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
    os.makedirs(os.path.join(gyoker, "adat"), exist_ok=True)
    with open(os.path.join(gyoker, "adat", "kerdesek.json"), "w", encoding="utf-8") as f:
        json.dump(out, f, ensure_ascii=False, indent=0)
    dims = {}
    for c in k:
        dims[c["d"]] = dims.get(c["d"], 0) + 1
    print("kártyák:", len(k), "kérdések:", sum(len(c["a"]) for c in k), "dimenziók:", dims)
    if "-v" in sys.argv:
        for c in k[:6]:
            e = EGYSEG[c["e"]]
            for aid in c["a"]:
                a = ALANY[aid]
                print(f"  Hány {e[0]} {'magas' if c['d']=='m' else 'hosszú' if c['d']=='h' else 'nehéz'} {a[0]}? = {a[2][c['d']]/e[2][c['d']]:.3g}")


if __name__ == "__main__":
    main()
