"""Mérjük Meg! – a hangok és a zene előállítása programból (saját szerzemény, nincs külső minta).

    python tools/hangok.py      ->  audio/*.wav
"""
import os
import wave

import numpy as np

SR = 22050
KI = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "audio")
rng = np.random.default_rng(7)


def t_(mp):
    return np.arange(int(SR * mp)) / SR


def burok(n, fel=0.01, le=0.3, hossz=None):
    """attack + exponenciális lecsengés"""
    t = np.arange(n) / SR
    a = np.minimum(t / max(fel, 1e-4), 1.0)
    return a * np.exp(-t / max(le, 1e-4))


def alul(x, hatar):
    """aluláteresztő szűrő FFT-vel"""
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    X *= 1 / (1 + (f / hatar) ** 4)
    return np.fft.irfft(X, len(x))


def zengetes(x, ido=1.6, keveres=0.3):
    n = int(SR * ido)
    imp = rng.standard_normal(n) * np.exp(-np.arange(n) / SR * 4.5 / ido)
    imp = alul(imp, 3500)
    imp /= np.sqrt(np.sum(imp ** 2)) + 1e-9
    L = len(x) + n
    y = np.fft.irfft(np.fft.rfft(x, L) * np.fft.rfft(imp, L), L)
    return np.concatenate([x, np.zeros(n)]) * (1 - keveres) + y * keveres


def fureszfog(f, t, reszek=12):
    y = np.zeros_like(t)
    for k in range(1, reszek + 1):
        if f * k > SR / 2:
            break
        y += np.sin(2 * np.pi * f * k * t) / k
    return y


def hangszer_kurt(f, mp):
    t = t_(mp)
    vib = 1 + 0.004 * np.sin(2 * np.pi * 5.2 * t) * np.minimum(t / 0.4, 1)
    y = fureszfog(f, t * vib, 10)
    y = alul(y, 1400 + 400 * np.sin(1))
    e = np.minimum(t / 0.08, 1) * np.minimum((mp - t) / 0.25, 1)
    return y * e


def ment(nev, x, cel=0.85):
    x = np.asarray(x, dtype=np.float64)
    m = np.max(np.abs(x)) + 1e-9
    x = x / m * cel
    d = (np.clip(x, -1, 1) * 32767).astype("<i2")
    os.makedirs(KI, exist_ok=True)
    with wave.open(os.path.join(KI, nev + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(d.tobytes())


def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


# ── Hanghatások (kvízműsor) ────────────────────────────────

def harang(f, mp, le=0.6, fenyes=1.0):
    """csengő/vibrafon-szerű: alaphang + nem harmonikus felhangok"""
    t = t_(mp)
    y = np.sin(2 * np.pi * f * t) + 0.35 * fenyes * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t / (le * 0.4))         + 0.2 * fenyes * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t / (le * 0.2))
    return y * burok(len(t), 0.003, le)


def szinti(f, mp, fenyes=2500, le=None):
    t = t_(mp)
    y = 0.6 * fureszfog(f, t, 14) + 0.4 * np.sign(np.sin(2 * np.pi * f * t))
    y = alul(y, fenyes)
    e = np.minimum(t / 0.01, 1) * np.minimum((mp - t) / 0.06, 1)
    if le:
        e *= np.exp(-t / le)
    return y * e


def sorba(reszek, szunet=0.0):
    out = []
    for r in reszek:
        out.append(r)
        if szunet:
            out.append(np.zeros(int(SR * szunet)))
    return np.concatenate(out)


def keverd(*xs):
    n = max(len(x) for x in xs)
    y = np.zeros(n)
    for x in xs:
        y[:len(x)] += x
    return y


def kattint():
    n = int(SR * 0.05)
    return rng.standard_normal(n) * burok(n, 0.0005, 0.006) * 0.6 + harang(2400, 0.05, 0.01) * 0.4


def tipp():   # filc nyikordul a táblán
    t = t_(0.22)
    f = 900 + 500 * t / 0.22
    zaj = alul(rng.standard_normal(len(t)), 5000) * (0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(f) / SR))
    return zaj * np.minimum(t / 0.02, 1) * np.minimum((0.22 - t) / 0.05, 1)


def jelolo():  # korong koppan
    n = int(SR * 0.12)
    t = np.arange(n) / SR
    return (np.sin(2 * np.pi * 620 * t) + 0.5 * np.sin(2 * np.pi * 1380 * t)) * burok(n, 0.001, 0.03)         + alul(rng.standard_normal(n), 3000) * burok(n, 0.0005, 0.008) * 0.6


def fordit():  # suhanás
    t = t_(0.35)
    x = rng.standard_normal(len(t))
    X = np.fft.rfft(x)
    fr = np.fft.rfftfreq(len(x), 1 / SR)
    X *= np.exp(-((fr - 2500) / 2000) ** 2)
    y = np.fft.irfft(X, len(x))
    return y * np.sin(np.pi * t / 0.35) ** 2


def kerdes():  # két hangú „kérdés jön” jingle
    return zengetes(sorba([harang(hz(76), 0.18, 0.4), harang(hz(83), 0.5, 0.6)]), 1.0, 0.25)


def csengo():
    return zengetes(keverd(harang(hz(84), 0.9, 0.5), harang(hz(91), 0.9, 0.4) * 0.5), 1.0, 0.2)


def dob():  # pergő dob, erősödik
    mp = 1.0
    n = int(SR * mp)
    y = np.zeros(n)
    k = 0.0
    while k < mp - 0.05:
        i = int(k * SR)
        m = int(SR * 0.06)
        utes = alul(rng.standard_normal(m), 6000) * burok(m, 0.0005, 0.018) + np.sin(2 * np.pi * 190 * np.arange(m) / SR) * burok(m, 0.001, 0.02) * 0.6
        y[i:i + m] += utes[:max(0, min(m, n - i))] * (0.35 + 0.65 * k / mp)
        k += 0.042
    return y


def helyes():  # ta-dam!
    a = szinti(hz(72), 0.12, 3000) * 0.7
    b = keverd(szinti(hz(72), 0.7, 3200, 0.35), szinti(hz(76), 0.7, 3200, 0.35), szinti(hz(79), 0.7, 3200, 0.35),
               harang(hz(84), 0.9, 0.5) * 0.6)
    return zengetes(sorba([a, np.zeros(int(SR * 0.04)), b]), 1.2, 0.25)


def pont():  # érme-csilingelés
    return zengetes(sorba([harang(hz(88), 0.08, 0.08), harang(hz(95), 0.5, 0.25)]), 0.6, 0.15)


def gyozelem():  # fanfár
    hangok = [(67, 0.14), (72, 0.14), (76, 0.14), (79, 0.3), (76, 0.14), (79, 0.9)]
    dall = sorba([szinti(hz(m), d, 3000, d * 1.5) for m, d in hangok], 0.02)
    alap = keverd(szinti(hz(48), len(dall) / SR, 900) * 0.5)
    return zengetes(keverd(dall, alap), 1.4, 0.3)


def vereseg():  # szomorú „vá-vá-vá-váá”
    hangok = [(67, 0.3), (66, 0.3), (65, 0.3), (64, 1.0)]
    out = []
    for m, d in hangok:
        t = t_(d)
        f = hz(m) * (1 - 0.03 * t / d if d > 0.5 else 1)
        fas = np.cumsum(f * np.ones(len(t))) / SR
        y = alul(sum(np.sin(2 * np.pi * k * fas) / k for k in range(1, 12)), 1300) * (0.8 + 0.2 * np.sin(2 * np.pi * 5 * t))
        out.append(y * np.minimum(t / 0.02, 1) * np.minimum((d - t) / 0.05, 1))
    return zengetes(sorba(out, 0.03), 1.0, 0.2)


def zene():  # könnyed, lüktető kvízműsor-alap (8 ütem, ismétlődik)
    bpm = 112
    u = 60 / bpm
    akkordok = [(60, 64, 67), (57, 60, 64), (53, 57, 60), (55, 59, 62)] * 2
    out = np.zeros(int(SR * u * 4 * len(akkordok)))
    for k, ak in enumerate(akkordok):
        ut0 = k * 4 * u
        for b in range(8):  # nyolcadok: pengetett akkord
            i = int(SR * (ut0 + b * u / 2))
            for m in ak:
                h = harang(hz(m + 12), u * 0.45, 0.12, 0.5) * 0.18
                out[i:i + len(h)] += h[:len(out) - i]
        for b in range(4):  # basszus
            i = int(SR * (ut0 + b * u))
            h = szinti(hz(ak[0] - 24), u * 0.8, 500, 0.25) * 0.5
            out[i:i + len(h)] += h[:len(out) - i]
            # lábdob és cin
            m = int(SR * 0.15)
            tt = np.arange(m) / SR
            kick = np.sin(2 * np.pi * (50 + 80 * np.exp(-tt * 30)) * tt) * np.exp(-tt * 18) * 0.7
            out[i:i + m] += kick[:len(out) - i]
            j = int(SR * (ut0 + b * u + u / 2))
            m2 = int(SR * 0.05)
            hh = alul(rng.standard_normal(m2), 9000) * burok(m2, 0.0005, 0.01) * 0.15
            out[j:j + m2] += hh[:max(0, len(out) - j)]
    return out


if __name__ == "__main__":
    for nev in ["kattint", "tipp", "jelolo", "fordit", "kerdes", "csengo", "dob", "helyes", "pont", "gyozelem", "vereseg"]:
        ment(nev, globals()[nev]())
    ment("zene", zene(), 0.5)
    print("kész")
