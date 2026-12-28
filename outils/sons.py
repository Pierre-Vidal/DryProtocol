"""Fabrique tous les sons du jeu (mêmes recettes que js/moteur.js) dans godot/son/.   python outils/sons.py"""
import pathlib, wave
import numpy as np

F = 44100
DOS = pathlib.Path(__file__).resolve().parent.parent / 'godot' / 'son'
rng = np.random.default_rng(7)


def temps(d):
    return np.arange(int(d * F)) / F


def glisse(a, b, d):
    """valeur qui passe de a à b en exponentielle"""
    return a * (max(b, 1e-3) / a) ** (temps(d) / d)


def ton(d, f1, f2, vol, forme='sine'):
    ph = np.cumsum(glisse(f1, max(1, f2), d)) / F
    x = {'sine': lambda: np.sin(ph * 2 * np.pi), 'square': lambda: np.sign(np.sin(ph * 2 * np.pi)) * .8,
         'sawtooth': lambda: 2 * (ph % 1) - 1, 'triangle': lambda: 4 * np.abs(ph % 1 - .5) - 1}[forme]()
    return x * glisse(vol, .001, d)


def filtre(x, genre, f):
    """filtre du second ordre à fréquence variable, comme celui du navigateur (Q = 1)"""
    f = np.broadcast_to(np.asarray(f, float), x.shape)
    w = 2 * np.pi * np.minimum(f, F * .45) / F
    al, c = np.sin(w) / 2, np.cos(w)
    if genre == 'lowpass': b0, b1, b2 = (1 - c) / 2, 1 - c, (1 - c) / 2
    elif genre == 'highpass': b0, b1, b2 = (1 + c) / 2, -(1 + c), (1 + c) / 2
    else: b0, b1, b2 = al, al * 0, -al
    a0 = 1 + al
    B0, B1, B2, A1, A2 = (v.tolist() for v in (b0 / a0, b1 / a0, b2 / a0, -2 * c / a0, (1 - al) / a0))
    x1 = x2 = y1 = y2 = 0.
    out = []
    for i, v in enumerate(x.tolist()):
        y = B0[i] * v + B1[i] * x1 + B2[i] * x2 - A1[i] * y1 - A2[i] * y2
        x2, x1, y2, y1 = x1, v, y1, y
        out.append(y)
    return np.array(out)


def bruit(d, f, vol, genre='lowpass', f2=None):
    n = rng.uniform(-1, 1, int(d * F))
    return filtre(n, genre, glisse(f, f2, d) if f2 else f) * glisse(vol, .001, d)


def mixe(*l):
    """l : sons, ou (retard, son)"""
    l = [q if isinstance(q, tuple) else (0, q) for q in l]
    out = np.zeros(max(int(t * F) + len(s) for t, s in l))
    for t, s in l:
        i = int(t * F)
        out[i:i + len(s)] += s
    return out


def ecrit(nom, x, force=1.):
    x = np.tanh(x * 1.6 * force)
    with wave.open(str(DOS / f'{nom}.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(F)
        w.writeframes((np.clip(x, -1, 1) * 32000).astype('<i2').tobytes())


def musique(bpm, boss):
    """quatre mesures qui bouclent : tambours, caisse et basse saturée"""
    sp = 60 / bpm / 4
    n = int(round(sp * 64 * F))
    tambour, chaud = np.zeros(n), np.zeros(n)

    def pose(piste, t, s):
        i = (int(t * F) + np.arange(len(s))) % n      # la fin déborde sur le début : boucle sans trou
        np.add.at(piste, i, s)
    basse = np.zeros(n)
    kick, caisse = mixe(ton(.22, 120, 44, .3), bruit(.05, 500, .12)), mixe(ton(.16, 210, 90, .2), bruit(.13, 1500, .12, 'bandpass'))
    for p in range(64):
        i, t = p % 16, p * sp
        if 'x..x..x.x.x..xx.'[i] == 'x': pose(tambour, t, kick)
        if '....x.......x..x'[i] == 'x': pose(chaud, t, caisse)
        if 'x.xxx.x.x.xxx.xx'[i] == 'x':
            f = [41.2, 41.2, 43.65, 36.7][p // 16]
            pose(basse, t, ton(sp * 1.7, f, f, .5, 'sawtooth'))
            if boss: pose(basse, t, ton(sp * 1.7, f * 3, f * 3, .3, 'sawtooth'))
    b = np.tanh(basse * 6)
    b = filtre(np.concatenate([b, b]), 'lowpass', 900)[n:] * .13
    return tambour, chaud + b


def main():
    DOS.mkdir(parents=True, exist_ok=True)
    ecrit('tir', mixe(bruit(.07, 2600, .16, 'bandpass'), ton(.05, 260, 90, .1, 'square')))
    ecrit('canon', mixe(bruit(.3, 900, .5, 'lowpass', 90), ton(.25, 130, 34, .5)))
    ecrit('roquette', bruit(.4, 500, .3, 'bandpass', 2600))
    ecrit('tesla', mixe(bruit(.13, 4200, .16, 'highpass'), ton(.1, 1500, 240, .06, 'sawtooth')))
    ecrit('touche', bruit(.04, 3400, .07, 'bandpass'))
    ecrit('boum', mixe(bruit(.55, 1100, .5, 'lowpass', 60), ton(.4, 95, 26, .5)))
    ecrit('aie', mixe(bruit(.16, 700, .4, 'bandpass'), ton(.15, 190, 70, .25, 'square')))
    ecrit('xp', ton(.07, 1050, 1500, .05, 'triangle'))
    ecrit('niveau', mixe(*[(i * .08, ton(.3, f, f, .14, 'sawtooth')) for i, f in enumerate((330, 440, 660))]))
    ecrit('choix', mixe(bruit(.12, 1800, .25, 'bandpass'), ton(.2, 220, 440, .14, 'square')))
    ecrit('boucle', mixe(bruit(.7, 300, .5, 'bandpass', 2200), ton(.5, 60, 180, .3, 'sawtooth')))
    ecrit('klaxon', mixe(*[ton(1.1, f, f * .97, .16, 'sawtooth') for f in (98, 123, 147)]))
    ecrit('choc', mixe(bruit(.14, 1500, .35, 'bandpass', 300), ton(.16, 170, 60, .3, 'square')))
    ecrit('lance', mixe(bruit(.16, 420, .2, 'bandpass', 1300), ton(.12, 150, 60, .14, 'square')))
    ecrit('plouf', bruit(.22, 900, .3, 'lowpass', 180))
    ecrit('gaz', bruit(.7, 2400, .12, 'bandpass', 700))
    ecrit('gel', mixe(bruit(.25, 5200, .1, 'highpass'), ton(.25, 1900, 900, .05, 'triangle')))
    ecrit('brise', mixe(bruit(.18, 6000, .22, 'highpass'), *[(i * .025, ton(.14, f, f * .7, .05, 'triangle')) for i, f in enumerate((2300, 3100, 1700))]))
    ecrit('panne', ton(.5, 300, 60, .18, 'square'))
    # moteur : une seconde qui boucle, la hauteur suit la vitesse du camion
    t = temps(1)
    m = np.concatenate([(2 * ((t * 52) % 1) - 1) + np.sign(np.sin(2 * np.pi * 26 * t)) * .8] * 2)
    ecrit('moteur', filtre(m, 'lowpass', 310)[F:] * .5)
    for nom, bpm, boss in (('route', 128, False), ('boss', 148, True)):
        a, b = musique(bpm, boss)
        ecrit(f'{nom}_tambours', a)
        ecrit(f'{nom}_basse', b)
    print(len(list(DOS.glob('*.wav'))), 'sons dans', DOS)


main()
