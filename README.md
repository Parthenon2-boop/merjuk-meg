# Mérjük Meg!

Becslős kvízműsor 3–8 versenyzőnek, a világ legfurcsább mértékegységeivel. Hány teniszlabda magas egy zsiráf? Hány tégla nehéz egy víziló?

- **688 kérdés** (86 kártya × 8), saját összeállítás: ~55 furcsa mértékegység és ~100 alany kerekített, jellemző adataiból számolva. A játék a felfedéskor a két alapadatot is megmutatja.
- **Játékmódok:** gép ellen (a gépek tippelnek és jelölnek), többen egy gépen (titkos tippek átadással), online szoba szobakóddal (Parthenon-fiókkal), valamint **Napi becslés**: naponta ugyanaz az 5 kérdés mindenkinek, sorozattal és megosztható eredménnyel.
- **Platformok:** Windows, macOS, böngésző, Android – a [ParthLauncherből](https://parthlauncher.hu) is indítható.

## Szabályok röviden

1. A felolvasó a kártyán lévő nyolc kérdés közül választ egyet.
2. Mindenki más titokban felírja a tippjét; a táblák egyszerre fordulnak fel.
3. Mindenki a legjobbnak hitt táblára teszi a jelölőjét (a sajátjára is teheti).
4. Pontok: 1 a legközelebbi tippért, 1 a jó helyre tett jelölőért, +1 bónusz, ha a saját nyertes tábládra tetted.

Kerekítés: 10 alatt egy tizedesre (4,3), fölötte egészre.

## Fejlesztés

- Godot 4.7, GDScript. A szabálymotor: `scripts/szabaly.gd`, tesztek: `godot --headless --audio-driver Dummy -s res://tests/teszt.gd` és `res://tests/ui_proba.gd` (felület: szünet, tippmező, napi mód).
- Kérdések: `python tools/kerdesek.py` → `adat/kerdesek.json`; hangok: `python tools/hangok.py` → `audio/`.
- Kiadás: egy `vX.Y.Z` címke elindítja a `.github/workflows/kiadas.yml`-t.

A Nunito betűtípus SIL Open Font License alatt (`fonts/OFL-Nunito.txt`).
