// Outils : maths, hasard, son synthétisé (aucun fichier audio)
const TAU = Math.PI * 2;
const { sin, cos, atan2, hypot, min, max, abs, floor, sqrt, PI } = Math;
const clamp = (v, a, b) => v < a ? a : v > b ? b : v;
const lerp = (a, b, t) => a + (b - a) * t;
const rnd = (a = 1, b) => b === undefined ? Math.random() * a : a + Math.random() * (b - a);
const pickOf = a => a[floor(Math.random() * a.length)];
const angDiff = (a, b) => { let d = (b - a) % TAU; if (d > PI) d -= TAU; if (d < -PI) d += TAU; return d; };
const turnTo = (a, b, m) => a + clamp(angDiff(a, b), -m, m);
const dist = (a, b) => hypot(a.x - b.x, a.y - b.y);
function seeded(s) { return () => { s = (s + 0x6D2B79F5) | 0; let t = Math.imul(s ^ s >>> 15, 1 | s); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; }; }
const hash2 = (x, y) => (Math.imul(x, 374761393) ^ Math.imul(y, 668265263)) | 0;
const fmtTime = t => floor(t / 60) + ':' + String(floor(t % 60)).padStart(2, '0');
const calme = matchMedia('(prefers-reduced-motion: reduce)').matches;

const Son = {
  ac: null, muet: false, last: {}, step: 0, next: 0, mode: 0,
  init() {
    if (this.ac) { this.ac.resume(); return; }
    const AC = window.AudioContext || window.webkitAudioContext;
    if (!AC) return;
    const ac = this.ac = new AC();
    this.out = ac.createGain(); this.out.gain.value = this.muet ? 0 : .5;
    const comp = ac.createDynamicsCompressor(); this.out.connect(comp); comp.connect(ac.destination);
    const n = ac.sampleRate; this.noise = ac.createBuffer(1, n, n);
    const d = this.noise.getChannelData(0); for (let i = 0; i < n; i++) d[i] = Math.random() * 2 - 1;
    // distorsion pour la basse
    this.dist = ac.createWaveShaper(); const c = new Float32Array(257);
    for (let i = 0; i < 257; i++) c[i] = Math.tanh((i / 128 - 1) * 6);
    this.dist.curve = c; const lp = ac.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.value = 900;
    this.mus = ac.createGain(); this.mus.gain.value = .13; this.dist.connect(lp); lp.connect(this.mus); this.mus.connect(this.out);
    // moteur du camion
    this.eng = ac.createOscillator(); this.eng.type = 'sawtooth'; this.eng.frequency.value = 38;
    this.eng2 = ac.createOscillator(); this.eng2.type = 'square'; this.eng2.frequency.value = 19;
    const f = this.engF = ac.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = 180;
    this.engG = ac.createGain(); this.engG.gain.value = 0;
    this.eng.connect(f); this.eng2.connect(f); f.connect(this.engG); this.engG.connect(this.out);
    this.eng.start(); this.eng2.start(); this.next = ac.currentTime + .1;
  },
  couper(m) { this.muet = m; if (this.ac) this.out.gain.value = m ? 0 : .5; },
  bruit(t, dur, freq, vol, type = 'lowpass', f2) {
    const a = this.ac, s = a.createBufferSource(), f = a.createBiquadFilter(), g = a.createGain();
    s.buffer = this.noise; s.loop = true; f.type = type; f.frequency.setValueAtTime(freq, t);
    if (f2) f.frequency.exponentialRampToValueAtTime(f2, t + dur);
    g.gain.setValueAtTime(vol, t); g.gain.exponentialRampToValueAtTime(.001, t + dur);
    s.connect(f); f.connect(g); g.connect(this.out); s.start(t, Math.random()); s.stop(t + dur);
  },
  ton(t, dur, f1, f2, vol, type = 'sine', dest) {
    const a = this.ac, o = a.createOscillator(), g = a.createGain(); o.type = type;
    o.frequency.setValueAtTime(f1, t); o.frequency.exponentialRampToValueAtTime(max(1, f2), t + dur);
    g.gain.setValueAtTime(vol, t); g.gain.exponentialRampToValueAtTime(.001, t + dur);
    o.connect(g); g.connect(dest || this.out); o.start(t); o.stop(t + dur);
  },
  joue(nom, vol = 1) {
    if (!this.ac || this.muet || S.mode === 'menu' || S.demo) return;
    const t = this.ac.currentTime, gap = { tir: .05, touche: .05, xp: .035, boum: .06, tesla: .08, gel: .12, brise: .12, plouf: .12, splat: .045, choc: .07 }[nom] || .1;
    if (t - (this.last[nom] || 0) < gap) return; this.last[nom] = t;
    switch (nom) {
      case 'tir': this.bruit(t, .07, 2600, .16 * vol, 'bandpass'); this.ton(t, .05, 260, 90, .1 * vol, 'square'); break;
      case 'canon': this.bruit(t, .3, 900, .5, 'lowpass', 90); this.ton(t, .25, 130, 34, .5); break;
      case 'roquette': this.bruit(t, .4, 500, .2, 'bandpass', 2600); break;
      case 'tesla': this.bruit(t, .13, 4200, .16, 'highpass'); this.ton(t, .1, 1500, 240, .06, 'sawtooth'); break;
      case 'touche': this.bruit(t, .04, 3400, .07 * vol, 'bandpass'); break;
      case 'boum': this.bruit(t, .55, 1100, .5 * vol, 'lowpass', 60); this.ton(t, .4, 95, 26, .5 * vol); break;
      case 'aie': this.bruit(t, .16, 700, .4, 'bandpass'); this.ton(t, .15, 190, 70, .25, 'square'); break;
      case 'xp': this.ton(t, .07, 900 + rnd(300), 1500, .05, 'triangle'); break;
      case 'niveau': [330, 440, 660].forEach((f, i) => this.ton(t + i * .08, .3, f, f, .14, 'sawtooth')); break;
      case 'choix': this.bruit(t, .12, 1800, .25, 'bandpass'); this.ton(t, .2, 220, 440, .14, 'square'); break;
      case 'boucle': this.bruit(t, .7, 300, .5, 'bandpass', 2200); this.ton(t, .5, 60, 180, .3, 'sawtooth'); break;
      case 'klaxon': [98, 123, 147].forEach(f => this.ton(t, 1.1, f, f * .97, .16, 'sawtooth')); break;
      case 'choc': this.bruit(t, .14, 1500, .35 * vol, 'bandpass', 300); this.ton(t, .16, 170, 60, .3 * vol, 'square'); break;
      case 'cri': this.ton(t, .9, 620, 210, .12, 'sawtooth'); this.ton(t, .9, 655, 190, .1, 'sawtooth'); this.bruit(t, .8, 1200, .12, 'bandpass', 500); break;
      case 'splat': this.bruit(t, .09, 620, .22 * vol, 'lowpass', 160); break;
      case 'lance': this.bruit(t, .16, 420, .2, 'bandpass', 1300); this.ton(t, .12, 150, 60, .14, 'square'); break;
      case 'plouf': this.bruit(t, .22, 900, .2, 'lowpass', 180); break;
      case 'gaz': this.bruit(t, .7, 2400, .1, 'bandpass', 700); break;
      case 'gel': this.bruit(t, .25, 5200, .1, 'highpass'); this.ton(t, .25, 1900, 900, .05, 'triangle'); break;
      case 'brise': this.bruit(t, .18, 6000, .22, 'highpass'); [2300, 3100, 1700].forEach((f, i) => this.ton(t + i * .025, .14, f, f * .7, .05, 'triangle')); break;
      case 'panne': this.ton(t, .5, 300, 60, .18, 'square'); break;
    }
  },
  // tambours de guerre + basse saturée : le motif s'épaissit avec le danger
  tic() {
    if (!this.ac || this.ac.state !== 'running') return;
    const enJeu = S.mode === 'jeu', a = this.ac;
    this.engG.gain.setTargetAtTime(enJeu ? .1 : 0, a.currentTime, .1);
    if (enJeu) { const v = S.cab.v; this.eng.frequency.setTargetAtTime(26 + v * .15, a.currentTime, .08); this.eng2.frequency.setTargetAtTime(13 + v * .075, a.currentTime, .08); this.engF.frequency.setTargetAtTime(120 + v * 1.1, a.currentTime, .1); }
    if (this.next < a.currentTime - .5) this.next = a.currentTime + .05;
    const boss = S.boss || S.zb, sp = 60 / (boss ? 148 : 128) / 4;
    while (this.next < a.currentTime + .15) {
      const i = this.step % 16, t = this.next, chaud = enJeu && S.t > 45;
      if (enJeu) {
        if ('x..x..x.x.x..xx.'[i] === 'x') { this.ton(t, .22, 120, 44, .3); this.bruit(t, .05, 500, .12); }
        if (chaud && '....x.......x..x'[i] === 'x') { this.ton(t, .16, 210, 90, .2); this.bruit(t, .13, 1500, .12, 'bandpass'); }
        if ((chaud || boss) && 'x.xxx.x.x.xxx.xx'[i] === 'x') {
          const n = [41.2, 41.2, 43.65, 36.7][floor(this.step / 16) % 4];
          this.ton(t, sp * 1.7, n, n, .5, 'sawtooth', this.dist); if (boss) this.ton(t, sp * 1.7, n * 3, n * 3, .3, 'sawtooth', this.dist);
        }
      }
      this.step++; this.next += sp;
    }
  }
};
