// Rendu WebGL2. Tout est un rectangle texturé (tranche de véhicule, poussière, balle, lettre...)
// rangé dans un seul tableau, puis envoyé à la carte graphique en un seul appel par image.
const cv = document.getElementById('cv');
const gl = cv.getContext('webgl2', { alpha: false, antialias: false, powerPreference: 'high-performance' });
if (!gl) document.body.insertAdjacentHTML('beforeend', '<p style="position:fixed;inset:auto 0 0;z-index:20;padding:20px;background:#b2371c">Ton navigateur n’a pas WebGL2 : active l’accélération matérielle dans ses réglages pour jouer.</p>');
let DPR = 1;
function taille() { DPR = min(window.devicePixelRatio || 1, 1.5) * VUE.Q; VUE.W = innerWidth; VUE.H = innerHeight; cv.width = VUE.W * DPR | 0; cv.height = VUE.H * DPR | 0; }
addEventListener('resize', taille); taille();
const toile = (w, h = w) => { const c = document.createElement('canvas'); c.width = w; c.height = h; return c; };

// --- textures procédurales ---
function bruitP(n, cell, r) { // bruit de valeur qui se répète sans couture
  const m = n / cell, g = Array.from({ length: m * m }, () => r()), f = t => t * t * (3 - 2 * t);
  return (x, y) => { const X = x / cell, Y = y / cell, i = floor(X), j = floor(Y), u = f(X - i), v = f(Y - j), q = (a, b) => g[((b % m + m) % m) * m + ((a % m + m) % m)]; return lerp(lerp(q(i, j), q(i + 1, j), u), lerp(q(i, j + 1), q(i + 1, j + 1), u), v); };
}
const SOL = (() => {
  const n = 512, c = toile(n), g = c.getContext('2d'), im = g.createImageData(n, n), r = seeded(42), b1 = bruitP(n, 128, r), b2 = bruitP(n, 32, r), b3 = bruitP(n, 4, r), H = new Float32Array(n * n);
  for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) { const w = b1(x, y) * 9 + b2(x, y) * 1.6; H[y * n + x] = (sin((x * 5 + y * 22) / n * TAU + w) * .5 + .5) ** 1.5 * (.35 + b1(y, x) * .9) * 2.2 + b2(x, y) * 2.6 + b3(x, y) * .55; }
  for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) {
    const h = H[y * n + x], l = clamp(.5 + (h - H[((y + 1) % n) * n + (x + 1) % n]) * .62, 0, 1), k = (y * n + x) * 4, gr = (r() - .5) * 11;
    im.data[k] = lerp(188, 233, l) + gr; im.data[k + 1] = lerp(112, 161, l) + gr; im.data[k + 2] = lerp(58, 96, l) + gr; im.data[k + 3] = 255;
  } g.putImageData(im, 0, 0); return c;
})();
const DUNE = (() => { const n = 256, c = toile(n), g = c.getContext('2d'), im = g.createImageData(n, n), r = seeded(7), a = bruitP(n, 64, r), b = bruitP(n, 32, r); for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) { const q = (a(x, y) * .7 + b(x, y) * .3), d = q - (a(x + 5, y + 4) * .7 + b(x + 5, y + 4) * .3), k = (y * n + x) * 4, v = clamp(d * 5 + (q - .5) * .9, -1, 1); im.data[k] = v > 0 ? 255 : 110; im.data[k + 1] = v > 0 ? 214 : 44; im.data[k + 2] = v > 0 ? 150 : 14; im.data[k + 3] = abs(v) * 105; } g.putImageData(im, 0, 0); return c; })();

// volutes : amas de boules éclairées en haut à gauche
function volute(clair, sombre, seed, doux) {
  const c = toile(96), g = c.getContext('2d'), r = seeded(seed);
  for (let i = 0; i < 16; i++) { const a = r() * TAU, d = sqrt(r()) * 24, R = 12 + r() * 11, x = 48 + cos(a) * d, y = 48 + sin(a) * d, f = g.createRadialGradient(x - R * .3, y - R * .35, 0, x, y, R); f.addColorStop(0, clair + 'cc'); f.addColorStop(.5, (y > 50 ? sombre : clair) + (doux ? '66' : 'aa')); f.addColorStop(1, sombre + '00'); g.fillStyle = f; g.beginPath(); g.arc(x, y, R, 0, TAU); g.fill(); }
  return c;
}
const jeu4 = (a, b, d) => [1, 2, 3, 4].map(i => volute(a, b, i * 31, d));
const SPR = { sab: jeu4('#f7d3a0', '#cf8c4f', 1), fum: jeu4('#5b473c', '#1f1511'), feu: jeu4('#ffe27a', '#ff7a1c'), feu2: jeu4('#ff8a2a', '#c4300f'), tox: jeu4('#e2dc6a', '#93902c', 1), gaz: jeu4('#b9e08a', '#4f8a3c', 1), orage: jeu4('#7f8f86', '#2f3a44', 1), givre: jeu4('#ffffff', '#9fdcf5', 1), acide: jeu4('#dcff6a', '#7fae1c'), sang: jeu4('#8f2a1a', '#3d0d08'), huile: jeu4('#4a372c', '#120b08') };
const lueur = (r, g, b) => { const c = toile(128), q = c.getContext('2d'), f = q.createRadialGradient(64, 64, 0, 64, 64, 64); f.addColorStop(0, `rgba(${r},${g},${b},1)`); f.addColorStop(.35, `rgba(${r},${g},${b},.4)`); f.addColorStop(1, `rgba(${r},${g},${b},0)`); q.fillStyle = f; q.fillRect(0, 0, 128, 128); return c; };
const LUM = lueur(255, 170, 70), LUB = lueur(120, 240, 230);
const CONE = (() => { const c = toile(256, 160), g = c.getContext('2d'), f = g.createRadialGradient(0, 80, 6, 0, 80, 250); f.addColorStop(0, 'rgba(255,226,160,.75)'); f.addColorStop(1, 'rgba(255,200,120,0)'); g.fillStyle = f; g.beginPath(); g.moveTo(0, 72); g.lineTo(256, 4); g.lineTo(256, 156); g.lineTo(0, 88); g.fill(); return c; })();
const vents = Array.from({ length: 46 }, () => ({ x: Math.random(), y: Math.random(), l: rnd(40, 130), v: rnd(.5, 1.2) }));
const nuees = Array.from({ length: 30 }, () => ({ x: Math.random(), y: Math.random(), r: rnd(130, 330), v: rnd(.6, 1.4), s: floor(rnd(4)) }));


// --- petits dessins fixes ---
const dessin = (w, h, f) => { const c = toile(w, h); f(c.getContext('2d'), w, h); return c; };
const rond = (g, x, y, r, c) => { g.fillStyle = c; g.beginPath(); g.arc(x, y, r, 0, TAU); g.fill(); };
const hexa = (g, r, c) => { g.fillStyle = c; g.beginPath(); for (let i = 0; i < 6; i++) g.lineTo(cos(i * PI / 3) * r, sin(i * PI / 3) * r); g.closePath(); g.fill(); };
const ecrou = (r, c) => dessin(48, 48, g => { g.translate(24, 24); hexa(g, r, '#0c5f5b'); hexa(g, r * .8, c); rond(g, 0, 0, r * .3, '#0c5f5b'); });
// flaques : contour rond et souple, dessiné en trois couches (bord mouillé, corps, reflets) pour que les flaques voisines fusionnent
const contour = (g, s, k) => { const q = seeded(s), p = [q() * 6, q() * 6, q() * 6]; g.beginPath(); for (let i = 0; i <= 60; i++) { const a = i / 60 * TAU, R = 74 * k * (1 + .11 * sin(2 * a + p[0]) + .07 * sin(3 * a + p[1]) + .035 * sin(5 * a + p[2])); g.lineTo(96 + cos(a) * R, 96 + sin(a) * R); } g.closePath(); };
const gouttes = (g, s, k) => { const q = seeded(s * 7); for (let i = 0; i < 4; i++) { const a = q() * TAU, R = 80 + q() * 8; g.beginPath(); g.arc(96 + cos(a) * R, 96 + sin(a) * R, (2 + q() * 4) * k, 0, TAU); g.fill(); } };
const flaque = (s, bord, corps, teintes, eclat) => [
  dessin(192, 192, g => { for (const [k, a] of [[1.12, .16], [1.08, .28], [1.04, .5]]) { g.globalAlpha = a; g.fillStyle = bord; contour(g, s, k); g.fill(); } g.globalAlpha = .7; gouttes(g, s, 1.4); }),
  dessin(192, 192, g => { g.fillStyle = corps; contour(g, s, 1); g.fill(); gouttes(g, s, 1); }),
  dessin(192, 192, g => { contour(g, s, .9); g.clip(); g.lineCap = 'round'; const q = seeded(s * 3), cx = 70 + q() * 40, cy = 80 + q() * 30, a0 = q() * 6; teintes.forEach((c, i) => { g.strokeStyle = c; g.globalAlpha = .3; g.lineWidth = 6.5; for (const [d, w] of [[0, 1.9], [3.4, 1.2]]) { g.beginPath(); for (let t = 0; t <= 14; t++) { const a = a0 + d + t / 14 * w, R = 26 + i * 6 + sin(a * 2.3) * 7; g.lineTo(cx + cos(a) * R * 1.25, cy + sin(a) * R); } g.stroke(); } }); g.globalAlpha = .5; g.strokeStyle = eclat; g.lineWidth = 5; g.beginPath(); g.arc(96, 98, 58, PI * 1.08, PI * 1.42); g.stroke(); g.lineWidth = 4; g.beginPath(); g.arc(96, 98, 58, PI * 1.5, PI * 1.56); g.stroke(); })];
const FLAQ = {}; for (const [k, b, c, t, e] of [['p', '#5a2f16', '#14100f', ['#7a4bd0', '#3f7fd8', '#35b89a', '#c9b545', '#d0597a'], '#d9e2ea'], ['a', '#5d7a1a', '#9fcb2f', ['#c6ec5a', '#e4ff9a', '#b4e044'], '#fbffe4'], ['g', '#7fb9d2', '#c3e8f5', ['#e9fbff', '#ffffff', '#a4d8ec'], '#ffffff']]) [3, 8, 21].forEach((s, i) => flaque(s, b, c, t, e).forEach((im, n) => FLAQ[k + i + 'bcr'[n]] = im));
const IMG = {
  ...FLAQ,
  glacon: dessin(48, 24, g => { g.fillStyle = '#2f7fa8'; g.beginPath(); g.moveTo(1, 12); g.lineTo(18, 1); g.lineTo(47, 12); g.lineTo(18, 23); g.fill(); g.fillStyle = '#e6faff'; g.beginPath(); g.moveTo(7, 12); g.lineTo(19, 5); g.lineTo(40, 12); g.lineTo(19, 19); g.fill(); }),
  plein: dessin(8, 8, g => { g.fillStyle = '#fff'; g.fillRect(0, 0, 8, 8); }),
  ligne: dessin(16, 16, g => { g.fillStyle = '#fff'; g.fillRect(0, 2, 16, 12); }),
  disque: dessin(128, 128, g => rond(g, 64, 64, 62, '#fff')),
  anneau: dessin(256, 256, g => { g.strokeStyle = '#fff'; g.lineWidth = 7; g.beginPath(); g.arc(128, 128, 120, 0, TAU); g.stroke(); }),
  xp1: ecrou(20, '#4fe0d4'), xp5: ecrou(22, '#c5fff8'),
  balle: dessin(64, 20, g => { g.lineCap = 'round'; for (const [w, c] of [[16, '#7a1d08'], [8, '#fff']]) { g.strokeStyle = c; g.lineWidth = w; g.beginPath(); g.moveTo(10, 10); g.lineTo(54, 10); g.stroke(); } }),
  roq: dessin(64, 24, g => { g.lineCap = 'round'; for (const [w, c] of [[20, '#1d0f09'], [10, '#f6e4c4']]) { g.strokeStyle = c; g.lineWidth = w; g.beginPath(); g.moveTo(12, 12); g.lineTo(52, 12); g.stroke(); } }),
  tirE: dessin(48, 48, g => { rond(g, 24, 24, 22, '#5c0716'); rond(g, 24, 24, 16, '#ff2f55'); rond(g, 24, 24, 8, '#ffe3e6'); }),
  obus: dessin(48, 48, g => { rond(g, 24, 24, 21, '#1d0f09'); rond(g, 19, 19, 9, '#ffd36a'); }),
  fleche: dessin(64, 64, g => { g.translate(26, 32); g.beginPath(); g.moveTo(30, 0); g.lineTo(-18, -22); g.lineTo(-8, 0); g.lineTo(-18, 22); g.closePath(); g.lineJoin = 'round'; g.strokeStyle = '#1d0f09'; g.lineWidth = 9; g.stroke(); g.fillStyle = '#fff'; g.fill(); }),
  lum: LUM, lub: LUB, cone: CONE
};

// --- atlas : une pile de pages 2048 px remplies au fur et à mesure ---
const COTE = 2048, PAGES = 9, MAXI = 20000, NF = 16, buf = new Float32Array(MAXI * NF);
let N = 0, gen = 0, etag, ptex, prog, psol, U, Us, vbo, texSol, texDune, reg, lettres;
function place(w, h) { // rangement par étagères
  w += 2; h += 2; let b = null;
  for (const e of etag) if (e.h >= h && e.h <= h * 1.12 && e.x + w <= COTE && (!b || e.h < b.h)) b = e;
  if (!b) { let p = 0; while (p < PAGES && ptex[p] + h > COTE) p++; if (p === PAGES) { console.warn('atlas plein'); return null; } b = { p, y: ptex[p], h, x: 0 }; ptex[p] += h; etag.push(b); }
  const r = { p: b.p, x: b.x + 1, y: b.y + 1 }; b.x += w; return r;
}
function envoie(c) { // image -> coordonnées dans l'atlas
  const r = place(c.width, c.height); if (!r) return reg.plein;
  gl.activeTexture(gl.TEXTURE0); gl.texSubImage3D(gl.TEXTURE_2D_ARRAY, 0, r.x, r.y, r.p, c.width, c.height, 1, gl.RGBA, gl.UNSIGNED_BYTE, c);
  return { p: r.p, u: r.x / COTE, v: r.y / COTE, U: (r.x + c.width) / COTE, V: (r.y + c.height) / COTE };
}
function pageDe(m) { // une entrée d'atlas par tranche
  if (m.gen === gen) return m; m.gen = gen; const sl = m.sl = new Float32Array((m.n + 1) * 5), g = m.cv.getContext('2d');
  for (let i = 0; i <= m.n; i++) { const r = envoie(g.getImageData((i % m.cols) * m.W, floor(i / m.cols) * m.HH, m.W, m.HH)); sl.set([r.u, r.v, r.U, r.V, r.p], i * 5); } return m;
}
const POLICE = '900 56px "Saira Condensed","Arial Narrow",sans-serif', mesure = toile(8).getContext('2d');
function lettre(ch) {
  if (lettres[ch]) return lettres[ch]; mesure.font = POLICE; const a = mesure.measureText(ch).width, w = Math.ceil(a) + 16;
  const r = envoie(dessin(w, 80, g => { g.font = POLICE; g.textBaseline = 'middle'; g.lineJoin = 'round'; g.strokeStyle = '#1d0f09'; g.lineWidth = 12; g.strokeText(ch, 8, 42); g.fillStyle = '#fff'; g.fillText(ch, 8, 42); })); return lettres[ch] = { r, a, w };
}

const VS = `#version 300 es
layout(location=0) in vec4 a; layout(location=1) in vec4 b; layout(location=2) in vec4 uv; layout(location=3) in vec4 co;
uniform vec2 res; out vec2 t; flat out vec4 c; flat out vec2 m;
void main(){ vec2 k=vec2(gl_VertexID&1,gl_VertexID>>1); vec2 p=a.xy+(k.x-.5)*a.zw+(k.y-.5)*b.xy; t=mix(uv.xy,uv.zw,k); c=co; m=b.zw; gl_Position=vec4(p.x/res.x*2.-1.,1.-p.y/res.y*2.,0,1); }`;
// lumière du jour, vignette et alerte rouge : calculées ici au lieu de repeindre tout l'écran
const FIN = `uniform vec2 res; uniform vec3 jour; uniform float rouge;
float vig(){ return clamp((length(gl_FragCoord.xy/res*256.-128.)-70.)/112.,0.,1.)*.62; }
float dang(){ return rouge*clamp((length(gl_FragCoord.xy-res*.5)-res.y*.3)/(res.x*.62-res.y*.3),0.,1.); }
vec3 voile(vec3 c,float a){ c=mix(c,vec3(.196,.055,.016)*a,vig()); return rouge>0.?mix(c,vec3(.784,.04,0.)*a,dang()):c; }`;
// modes : 0 normal, .25 rongé par l'acide, .5 gelé, .75 couvert de pétrole, 1 éclair blanc (touché), 2 lumière additive, 3 sans teinte du jour, 4 interface
const FS = `#version 300 es
precision highp float; precision highp sampler2DArray; uniform sampler2DArray at; in vec2 t; flat in vec4 c; flat in vec2 m; out vec4 o; ${FIN}
void main(){ vec4 x=texture(at,vec3(t,m.x)); if(x.a<.004) discard; x=vec4(x.rgb*c.rgb,x.a)*c.a;
 if(m.y==.5) x.rgb=mix(x.rgb,vec3(.68,.92,1.)*x.a,.62); if(m.y==.25) x.rgb=mix(x.rgb,vec3(.62,.86,.16)*x.a,.34); if(m.y==.75) x.rgb*=vec3(.5,.42,.4);
 if(m.y==1.) x.rgb=mix(x.rgb,vec3(1.,.98,.92)*x.a,.85); if(m.y<1.5) x.rgb*=jour; if(m.y<3.5) x.rgb=voile(x.rgb,x.a); if(m.y==2.) x.a=0.; o=x; }`;
const VSOL = `#version 300 es
void main(){ gl_Position=vec4(gl_VertexID==1?3.:-1.,gl_VertexID==2?3.:-1.,0,1); }`;
const FSOL = `#version 300 es
precision highp float; uniform sampler2D sol,dune; uniform vec3 vue; uniform float route; out vec4 o; ${FIN}
void main(){ vec2 w=(vec2(gl_FragCoord.x,res.y-gl_FragCoord.y)-vue.xy)/vue.z; vec3 c=texture(sol,w/512.).rgb; vec4 d=texture(dune,w/1868.8); c=c*(1.-d.a)+d.rgb;
 float s=420./1300.*cos(w.x/1300.)+160./470.*cos(w.x/470.); float q=abs(w.y-420.*sin(w.x/1300.)-160.*sin(w.x/470.))/sqrt(1.+s*s), e=1.5/vue.z;
 c=mix(c,vec3(.47,.26,.15),route*.28*(1.-smoothstep(74.-e,74.+e,q))); c=mix(c,vec3(.345,.227,.18),route*.62*(1.-smoothstep(59.-e,59.+e,q)));
 float k=mod(w.x,70.); c=mix(c,vec3(.965,.863,.667),route*.4*(1.-smoothstep(2.,2.+e,q))*step(k,32.)); o=vec4(voile(c*jour,1.),1); }`;
function programme(v, f, noms) {
  const p = gl.createProgram(); for (const [t, s] of [[gl.VERTEX_SHADER, v], [gl.FRAGMENT_SHADER, f]]) { const h = gl.createShader(t); gl.shaderSource(h, s); gl.compileShader(h); if (!gl.getShaderParameter(h, gl.COMPILE_STATUS) && !gl.isContextLost()) throw Error(gl.getShaderInfoLog(h)); gl.attachShader(p, h); }
  gl.linkProgram(p); return [p, Object.fromEntries(noms.map(n => [n, gl.getUniformLocation(p, n)]))];
}
function motif(c, unite) { const t = gl.createTexture(); gl.activeTexture(gl.TEXTURE0 + unite); gl.bindTexture(gl.TEXTURE_2D, t); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, c); gl.generateMipmap(gl.TEXTURE_2D); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR); return t; }
function initGL() {
  gen++; etag = []; ptex = Array(PAGES).fill(0); lettres = {};
  [prog, U] = programme(VS, FS, ['res', 'jour', 'rouge', 'at']); [psol, Us] = programme(VSOL, FSOL, ['res', 'jour', 'rouge', 'vue', 'sol', 'dune', 'route']);
  gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, true); gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D_ARRAY, gl.createTexture()); gl.texStorage3D(gl.TEXTURE_2D_ARRAY, 1, gl.RGBA8, COTE, COTE, PAGES);
  for (const k of [gl.TEXTURE_MIN_FILTER, gl.TEXTURE_MAG_FILTER]) gl.texParameteri(gl.TEXTURE_2D_ARRAY, k, gl.LINEAR); for (const k of [gl.TEXTURE_WRAP_S, gl.TEXTURE_WRAP_T]) gl.texParameteri(gl.TEXTURE_2D_ARRAY, k, gl.CLAMP_TO_EDGE);
  motif(SOL, 1); motif(DUNE, 2);
  gl.useProgram(psol); gl.uniform1i(Us.sol, 1); gl.uniform1i(Us.dune, 2); gl.useProgram(prog); gl.uniform1i(U.at, 0);
  vbo = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, vbo); gl.bufferData(gl.ARRAY_BUFFER, buf.byteLength, gl.DYNAMIC_DRAW);
  for (let i = 0; i < 4; i++) { gl.enableVertexAttribArray(i); gl.vertexAttribPointer(i, 4, gl.FLOAT, false, NF * 4, i * 16); gl.vertexAttribDivisor(i, 1); }
  gl.enable(gl.BLEND); gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA);
  reg = {}; for (const k in IMG) reg[k] = envoie(IMG[k]); for (const k in SPR) reg[k] = SPR[k].map(envoie);
}
if (gl) {
  initGL(); cv.addEventListener('webglcontextlost', e => e.preventDefault()); cv.addEventListener('webglcontextrestored', initGL);
  document.fonts?.load(POLICE).then(() => { lettres = {}; }).catch(() => { });
}
// prépare les modèles pendant les menus, pour ne pas saccader en jeu
const TOURS = Object.values(REM).map(r => r.tour).filter(Boolean);
const aCuire = [...Object.keys(FAB).filter(k => k !== 'roc' && k !== 'bossw' && k !== 'marcheur' && k !== 'coureur' && k !== 'maison' && k[1] !== '_' && !REM[k] && !TOURS.includes(k)).map(k => [k]), ...Array.from({ length: 9 }, (_, v) => ['roc', v]), ...[...'gmfn'].map(k => ['bossw', k]), ...[...'abc'].flatMap(k => [['marcheur', k], ['coureur', k]]), ['maison', 'a'], ['maison', 'b'], ...[1, 3, 5].flatMap(l => [...Object.keys(REM), ...TOURS].map(k => [k, l]))];
function chauffe() { const m = aCuire.shift(); if (m && gl) pageDe(modele(...m)); }

// --- écriture des rectangles ---
const teintes = {}, RVB = h => teintes[h] || (teintes[h] = [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16) / 255)), BL = [1, 1, 1];
function rect(r, x, y, ax, ay, bx, by, c, al, mode) { // centre, axe largeur, axe hauteur (pixels écran)
  if (N >= MAXI) return; const i = N++ * NF; buf[i] = x; buf[i + 1] = y; buf[i + 2] = ax; buf[i + 3] = ay; buf[i + 4] = bx; buf[i + 5] = by; buf[i + 6] = r.p; buf[i + 7] = mode; buf[i + 8] = r.u; buf[i + 9] = r.v; buf[i + 10] = r.U; buf[i + 11] = r.V; buf[i + 12] = c[0]; buf[i + 13] = c[1]; buf[i + 14] = c[2]; buf[i + 15] = al;
}
function tranche(m, k, x, y, c, s, al, mode) {
  if (N >= MAXI) return; const i = N++ * NF, sl = m.sl; k *= 5; buf[i] = x; buf[i + 1] = y; buf[i + 2] = c * m.w; buf[i + 3] = s * m.w; buf[i + 4] = -s * m.h; buf[i + 5] = c * m.h; buf[i + 6] = sl[k + 4]; buf[i + 7] = mode; buf[i + 8] = sl[k]; buf[i + 9] = sl[k + 1]; buf[i + 10] = sl[k + 2]; buf[i + 11] = sl[k + 3]; buf[i + 12] = buf[i + 13] = buf[i + 14] = 1; buf[i + 15] = al;
}

function dessine(dt) {
  if (!gl || gl.isContextLost()) return;
  const W = cv.width, H = cv.height, c = S.cab, menu = S.mode === 'menu'; N = 0;
  const base = clamp(min(VUE.H / 760, VUE.W / 860), .5, 1.7), zc = base * (menu ? 1.35 : S.demo ? S.demo.z / base : S.boss || S.zomb ? .84 : 1 - S.rem.length * .016);
  VUE.Z += (zc - VUE.Z) * min(1, 1.6 * dt); VUE.R = hypot(VUE.W, VUE.H) / 2 / VUE.Z;
  const Z = VUE.Z * DPR, sh = S.shake, ox = W / 2 - cam.x * Z + rnd(-sh, sh) * DPR, oy = H / 2 - cam.y * Z + rnd(-sh, sh) * DPR, X = x => x * Z + ox, Y = y => y * Z + oy;
  const x0 = -ox / Z, y0 = -oy / Z, x1 = x0 + W / Z, y1 = y0 + H / Z, vu = (x, y, m = 60) => x > x0 - m && x < x1 + m && y > y0 - m && y < y1 + m;
  // raccourcis en unités du monde
  const im = (r, x, y, w, h, col = BL, al = 1, mode = 0) => rect(r, X(x), Y(y), w * Z, 0, 0, h * Z, col, al, mode);
  const imA = (r, x, y, w, h, a, col = BL, al = 1, mode = 0) => { const k = cos(a) * Z, s = sin(a) * Z; rect(r, X(x), Y(y), k * w, s * w, -s * h, k * h, col, al, mode); };
  const trait = (x, y, u, v, w, col, al = 1, mode = 0) => { const dx = u - x, dy = v - y, l = hypot(dx, dy); if (l < .01) return; const e = w * 1.33 / l; rect(reg.ligne, X((x + u) / 2), Y((y + v) / 2), dx * Z, dy * Z, -dy * e * Z, dx * e * Z, col, al, mode); };
  const cercle = (x, y, r, col, al, e = 1) => im(reg.anneau, x, y, r * 2.133, r * 2.133 * e, col, al), disque = (x, y, r, col, al) => im(reg.disque, x, y, r * 2.065, r * 2.065, col, al);
  const pile3 = (m, sx, sy, a, sc, mode) => { pageDe(m); const k = cos(a) * sc, s = sin(a) * sc, d = DZ * sc; for (let i = 0; i < m.n; i++) tranche(m, i, sx, sy - i * d, k, s, 1, mode); };

  const bleu = RVB('#8ff4ff');
  if (S.av) { // réseau de routes : bords, chaussée, puis lignes
    const segs = [], a = floor((x0 - 100) / 400), b = floor((x1 + 100) / 400); for (let k = a; k <= b; k++) for (const s of BANDES.get(k) || []) if (vu(s.p.x, s.p.y, 150)) segs.push(s);
    const places = Object.values(LIEUX).filter(l => vu(l.x, l.y, 300));
    for (const [w, col] of [[74, '#8d5630'], [60, '#6a4630']]) { const q = RVB(col); for (const l of places) disque(l.x, l.y, w + 56, q, 1); for (const s of segs) { trait(s.p.x, s.p.y, s.q.x, s.q.y, w * 2, q); disque(s.p.x, s.p.y, w, q, 1); } }
    segs.forEach(s => { const m = .23; if (places.some(l => hypot(l.x - s.p.x, l.y - s.p.y) < 150)) return; trait(lerp(s.p.x, s.q.x, m), lerp(s.p.y, s.q.y, m), lerp(s.p.x, s.q.x, 1 - m), lerp(s.p.y, s.q.y, 1 - m), 4, RVB('#c9a377'), .8); });
  }
  // --- au sol ---
  for (const s of S.scor) if (vu(s.x, s.y, 150)) im((s.sang ? reg.sang : reg.fum)[s.v], s.x, s.y, s.r * 2.8, s.r * 2, BL, .5 * clamp(1 - (S.t - s.t) / 40, 0, 1));
  const vie = menu ? .12 : 11, brun = RVB('#68300f'); let k0 = 0; while (k0 < S.trk.length && S.t - S.trk[k0].t > vie) k0++; if (k0) S.trk.splice(0, k0);
  for (const s of S.trk) if (vu(s.x, s.y)) { const al = .42 * (1 - (S.t - s.t) / vie); trait(s.u + s.c0, s.w + s.s0, s.x + s.c, s.y + s.s, 5, brun, al); trait(s.u - s.c0, s.w - s.s0, s.x - s.c, s.y - s.s, 5, brun, al); }
  if (!menu && !c.mort && S.bcd <= 0) { const n = S.path.length, a = floor(longueur() / PAS), m = portee(), cl = RVB('#fff0cd'); for (let k = a; k < m; k += 5) { const p = S.path[n - 1 - k]; disque(p.x, p.y, 3, cl, .55 * (1 - (k - a) / (m - a + 1))); } }
  for (const p of S.polys) { // surface encerclée : remplie par bandes horizontales
    const f = 1 - p.t / .7, o = p.pts, jaune = RVB('#ffbe46'), cr = RVB('#fff6d6'); let b0 = 1e9, b1 = -1e9; for (const q of o) { b0 = min(b0, q.y); b1 = max(b1, q.y); }
    for (let y = b0 + 2; y < b1; y += 4) { const xs = []; for (let i = 0, j = o.length - 1; i < o.length; j = i++) if ((o[i].y > y) !== (o[j].y > y)) xs.push(o[i].x + (y - o[i].y) / (o[j].y - o[i].y) * (o[j].x - o[i].x)); xs.sort((a, b) => a - b); for (let i = 0; i + 1 < xs.length; i += 2) im(reg.plein, (xs[i] + xs[i + 1]) / 2, y, xs[i + 1] - xs[i], 4, jaune, .5 * f); }
    for (let i = 1; i < o.length; i++) trait(o[i - 1].x, o[i - 1].y, o[i].x, o[i].y, 9 * f + 2, cr, f);
  }
  const noirH = RVB('#17110f'); for (const f of S.filets) if (vu(f.x, f.y)) { const x = -sin(f.a) * f.e, y = cos(f.a) * f.e, w = 5.5 * f.k * min(1, f.t * .5) + 1; for (const k of [-1, 1]) trait(f.u - sin(f.a0) * f.e * k, f.w + cos(f.a0) * f.e * k, f.x + x * k, f.y + y * k, w, noirH, .9); }
  const NP = S.nappes.filter(n => vu(n.x, n.y, n.r * 1.3)), genre = n => n.gl > 0 ? 'g' : n.k;
  for (const c3 of 'bcr') for (const n of NP) { const d = n.r * 2.45 * min(1, n.t * 1.3); if (c3 === 'r' && d < 92) continue; imA(reg[genre(n) + n.v + c3], n.x, n.y, d, d * .94, n.a, BL, c3 === 'b' ? .8 : 1); } // les couches une par une : les flaques voisines n'en font plus qu'une
  for (const n of NP) if (n.el > 0) { disque(n.x, n.y, n.r * .95, bleu, .16 + .1 * sin(S.rt * 40 + n.a)); for (let i = 0; i < 2; i++) { let a = rnd(TAU), q = n.r * rnd(.3, .9), x = n.x + cos(a) * q, y = n.y + sin(a) * q; for (let k = 0; k < 3; k++) { a = rnd(TAU); q = n.r * rnd(.2, .85); const u = lerp(x, n.x + cos(a) * q, .55), v = lerp(y, n.y + sin(a) * q, .55); trait(x, y, u, v, 2.6, k % 2 ? BL : bleu, .9); x = u; y = v; } } }
  for (const p of S.pools) im(reg.feu2[1], p.x, p.y, p.r * 2.6, p.r * 2.1, BL, min(1, p.t) * .75);
  const rg = RVB('#d61e0e'); for (const t of S.tele) { disque(t.x, t.y, t.r, rg, .22); disque(t.x, t.y, t.r * t.t / t.m, rg, .42); cercle(t.x, t.y, t.r, RVB('#c4160a'), 1); }
  const couloir = (x, y, a, de, l, w, al) => imA(reg.plein, x + cos(a) * (de + l / 2), y + sin(a) * (de + l / 2), l, w, a, rg, al);
  for (const e of S.ens) if (e.pre > 0) couloir(e.x, e.y, atan2(c.y - e.y, c.x - e.x), 0, 420, e.r * 2, .18 + .22 * (sin(S.rt * 30) * .5 + .5));
  if (S.boss && S.boss.et === 'vise') { const h = S.boss.head; couloir(h.x, h.y, h.a, 40, 760, 100, .2 + .25 * (sin(S.rt * 34) * .5 + .5)); }

  // --- liste triée par profondeur ---
  const L = [];
  for (const o of objets(cam.x, cam.y, VUE.R + 90)) if (vu(o.x, o.y, 120)) L.push({ y: o.y + (o.r || 0) * .3, x: o.x, yy: o.y, m: modele(o.id, o.v), a: o.a, o, fl: o.meche > 0 && sin(S.rt * 60) > 0, z: 0 });
  for (const q of S.mines) if (vu(q.x, q.y)) L.push({ y: q.y - 20, yy: q.y, x: q.x, m: modele('mine'), a: 0, z: 0 });
  for (const q of S.gems) if (q.k !== 'xp' && vu(q.x, q.y)) L.push({ y: q.y, yy: q.y, x: q.x, m: modele(q.k), a: q.t * 1.6, z: 5 + sin(q.t * 4) * 3, lum: 1 });
  for (const e of S.ens) if (vu(e.x, e.y, 130)) {
    const m = e.kd ? modele(e.id, FAB[e.id].length ? e.kd : undefined) : modele(e.id), pas = e.zo && !e.acc && e.v > 5 && !(e.glace > 0) ? e.ph * (e.id === 'coureur' ? 15 : e.lourd || e.masse > 3 ? 5 : 8) : 0, it = { y: e.y + (e.acc ? 14 : 0), yy: e.y, x: e.x, m, a: e.a + (e.zo ? sin(pas) * .16 : 0), fl: e.fl > 0, z: (e.h || 0) + abs(sin(pas)) * 2, e }; L.push(it);
    const T = ENN[e.id]?.tour; if (T) it.t = { m: modele(T), a: e.ta, z: ENN[e.id].tz, dx: ENN[e.id].tx }; else if (e.id === 'bossw' && (e.kd === 'g' || e.kd === 'f')) it.t = { m: modele('tboss'), a: e.ta, z: e.kd === 'g' ? 34 : 40, dx: 0 };
  }
  for (const b of S.lobs) if (vu(b.x, b.y, 120)) { if (b.k === 'aci') continue; L.push({ y: b.y, yy: b.y, x: b.x, m: modele('fut'), a: b.rot + b.t * 9, z: b.z }); }
  for (const s of S.rem) if (s.dr && !(s.ko > 0) && !s.boum) for (const d of s.dr) if (vu(d.x, d.y)) L.push({ y: d.y + 30, yy: d.y, x: d.x, m: modele('drone'), a: d.a, z: 34 + sin(S.rt * 5 + d.ph) * 3 });
  if (S.av?.cur?.balise) { const b = S.av.cur.balise; for (const k of [-1, 1]) L.push({ y: b.y + cos(b.a) * 110 * k, yy: b.y + cos(b.a) * 110 * k, x: b.x - sin(b.a) * 110 * k, m: modele('borne'), a: b.a, z: 0 }); }
  if (S.tuto) for (const b of S.tuto.bornes) L.push({ y: b.y, yy: b.y, x: b.x, m: modele('borne'), a: b.a, z: 0 });
  if (!c.mort) L.push({ y: c.y + (c.lift > 3 ? 40 : 0), yy: c.y, x: c.x, m: modele('cab'), a: c.a, fl: c.fl > 0, z: c.lift, t: menu ? null : { m: modele('tgun'), a: c.ta, z: 33 + c.lift, dx: -9 } });
  for (const s of S.rem) if (!s.boum && vu(s.x, s.y)) L.push({ y: s.y, yy: s.y, x: s.x, m: modele(s.id, s.lv), a: s.a, fl: s.fl > 0, z: 0, s, t: REM[s.id].tour ? { m: modele(REM[s.id].tour, s.lv), a: s.ta, z: 17, dx: 3 } : null });
  L.sort((a, b) => a.y - b.y);
  const at = RVB('#2a1a13'); let av = c.mort ? null : c; for (const s of S.rem) { if (av && !s.boum) trait(av.x - cos(av.a) * 24, av.y - sin(av.a) * 24 - 8, s.x + cos(s.a) * 28, s.y + sin(s.a) * 28 - 8, 4, at); av = s.boum ? null : s; }
  if (S.boss) { let p = S.boss.head; for (const s of S.boss.segs) if (!s.mort) { trait(p.x, p.y - 12, s.x, s.y - 12, 8, at); p = s; } }
  for (const o of L) { const m = pageDe(o.m), e = (m.H * .5 + o.z) * Z; tranche(m, m.n, X(o.x) + e, Y(o.yy) + e * .55, cos(o.a) * Z, sin(o.a) * Z, .34, 0); }
  for (const q of S.gems) if (q.k === 'xp' && vu(q.x, q.y, 10)) { if (q.t > 63 && sin(q.t * 20) > 0) continue; const g = q.v >= 5, r = g ? 8 : 5, b = sin(q.t * 5) * 1.5; im(reg.disque, q.x + 3, q.y + 4, r * 2, r * 1.2, RVB('#3c1408'), .35); imA(g ? reg.xp5 : reg.xp1, q.x, q.y - 5 + b, r * (g ? 2.2 : 2.4), r * (g ? 2.2 : 2.4), q.t); }
  const eti = [RVB('#fffbe6'), RVB('#ffb03a')], parts = hi => { for (const p of S.part) { if (p.hi !== hi || !vu(p.x, p.y - p.z, p.r)) continue; const f = p.life / p.max; if (p.s === 'eti') { disque(p.x, p.y - p.z, p.r, eti[f > .5 ? 0 : 1], 1); continue; } const s = p.s === 'feu' && f < .5 ? reg.feu2 : reg[p.s]; im(s[p.v], p.x, p.y - p.z, p.r * 2, p.r * 1.8, BL, p.a * (p.s === 'feu' ? min(1, f * 2.2) : min(1, f * 1.5) * min(1, (1 - f) * 9 + .25))); } };
  parts(0);
  // --- véhicules et décor ---
  const noir = RVB('#1d0f09'), jauge = (x, y, w, h, f, col) => { im(reg.plein, x, y, w + 2, h + 2, noir); f = clamp(f, 0, 1); im(reg.plein, x - w / 2 * (1 - f), y, w * f, h, RVB(col)); };
  for (const o of L) {
    const sx = X(o.x), sy = Y(o.yy - o.z), md = o.fl ? 1 : !o.e ? 0 : o.e.glace > 0 ? .5 : o.e.acide > 0 ? .25 : o.e.pet > 0 ? .75 : 0; if (o.lum) im(reg.lub, o.x, o.yy - o.z, 120, 120);
    if (o.s && REM[o.s.id].lames && !(o.s.ko > 0)) { const r = o.s.st.r / 44, w = 17 * r; for (const k of [-1, 1]) pile3(modele('lame'), X(o.x - sin(o.a) * w * k), Y(o.yy - 7 + cos(o.a) * w * k), o.s.rot * k, Z * r * 1.15, 0); }
    pile3(o.m, sx, sy, o.a, Z, md); if (o.t) pile3(o.t.m, sx + cos(o.a) * o.t.dx * Z, sy + (sin(o.a) * o.t.dx - o.t.z + o.z) * Z, o.t.a, Z, md);
    if (o.e && o.e.max > 90 && o.e.id !== 'bosst' && o.e.id !== 'fossoyeur' && o.e.hp < o.e.max) jauge(o.x, o.yy - o.m.H - 12, o.e.r * 2, 4, o.e.hp / o.e.max, '#e2321b');
    if (o.o?.id === 'bus' && S.av?.cur?.prot) { const P = S.av.cur.prot; jauge(o.x, o.yy - o.m.H - 14, 90, 7, P.hp / P.max, '#4fe0d4'); }
    if (o.s && !menu && (o.s.hp < o.s.max * .98 || o.s.ko > 0)) jauge(o.x, o.yy - o.m.H - 12, 32, 3, o.s.ko > 0 ? 1 - o.s.ko / 9 : o.s.hp / o.s.max, o.s.ko > 0 ? '#ffb45e' : '#4fe0d4');
  }
  for (const d of S.deb) if (vu(d.x, d.y)) imA(reg.plein, d.x, d.y - d.z, d.w, d.h, d.a, RVB(d.c));
  // --- projectiles ---
  const feuB = RVB('#ffb13a'), cre = RVB('#fff4c2');
  for (const b of S.bal) {
    if (!vu(b.x, b.y)) continue; const y = b.y - 15, a = atan2(b.vy, b.vx);
    if (b.k === 'b') imA(reg.balle, b.x - cos(a) * 7, y - sin(a) * 7, 23, 7, a, b.feu ? feuB : cre);
    else if (b.k === 'fla') { const f = 1 - b.life / b.max, r = 7 + 23 * f; im((f < .45 ? reg.feu : reg.feu2)[b.v], b.x, y, r * 2, r * 2, BL, min(1, (1 - f) * 1.9)); }
    else if (b.k === 'azo') { const f = 1 - b.life / b.max, r = 6 + 20 * f; im(reg.givre[b.v], b.x, y, r * 2, r * 2, BL, min(1, (1 - f) * 1.5) * .8); }
    else if (b.k === 'glacon') imA(reg.glacon, b.x, y, 26, 13, a);
    else if (b.k === 'obus') im(reg.obus, b.x, y, 16, 16); else if (b.k === 'lame') pile3(modele('lame'), X(b.x), Y(y + 6), S.rt * 25, Z, 0);
    else { im(reg.lum, b.x - cos(a) * 12, y - sin(a) * 12, 26, 26); imA(reg.roq, b.x - cos(a) * 2, y - sin(a) * 2, 20, 7.5, a); }
  }
  for (const b of S.lobs) if (b.k === 'aci' && vu(b.x, b.y, 120)) { im(reg.disque, b.x + 3, b.y, 16, 9, RVB('#3c1408'), .3); im(reg.acide[0], b.x, b.y - b.z, 26, 26); }
  const cable = (s, e) => { const x = e.x, y = e.y - 10, a = atan2(y - s.y + 18, x - s.x); trait(s.x + cos(s.ta) * 16, s.y - 20 + sin(s.ta) * 16, x, y, 3.6, noir); trait(s.x + cos(s.ta) * 16, s.y - 21 + sin(s.ta) * 16, x, y - 1, 1.5, RVB('#d8c7a5')); imA(reg.fleche, x, y, 17, 17, a, RVB('#f3e2c2')); };
  for (const e of S.ens) if (e.har && !e.mort) cable(e.har, e); for (const k of S.cables) cable(k.s, k.e);
  parts(1);
  // nuages de gaz : par-dessus tout le monde, avec un éclair de temps en temps s'ils sont électrisés
  for (const n of S.nuages) if (vu(n.x, n.y, n.r * 1.4)) { const t = n.or > 0 ? reg.orage : reg.gaz, al = min(1, n.t) * (n.or > 0 ? .5 : .36); for (let i = 0; i < 9; i++) { const a = n.a * (i % 2 ? 1 : -.8) + i * 2.4, q = n.r * .68 * sqrt(i / 8), d = n.r * (1.25 + .12 * sin(S.rt * 1.7 + i)); im(t[i % 4], n.x + cos(a) * q, n.y + sin(a) * q * .85 - (n.or > 0 ? 30 : 8), d, d * .86, BL, al); } if (n.or > 0 && n.ec < .06) im(reg.lub, n.x, n.y - 30, n.r * 3, n.r * 2.6, BL, .5, 2); }
  for (const b of S.eb) if (vu(b.x, b.y)) { const y = b.y - 13; if (b.feu) { const r = 14 + (.8 - b.life) * 24; im(reg.feu2[0], b.x, y, r * 2, r * 2, BL, min(1, b.life * 2.4)); continue; } disque(b.x + 3, b.y, b.r, RVB('#3c1408'), .35); const r = (b.r + 2.5) * 2.18; im(reg.tirE, b.x, y, r, r); }
  for (const s of S.rem) if (s.id === 'dro') for (const [a, b] of filetsDrones(s)) { let x = a.x, y = a.y - 34; const n = 6; for (let k = 1; k <= n; k++) { const u = lerp(a.x, b.x, k / n) + (k < n ? rnd(-9, 9) : 0), v = lerp(a.y, b.y, k / n) - 34 + (k < n ? rnd(-9, 9) : 0); trait(x, y, u, v, 8, RVB('#3cdcd2'), .45); trait(x, y, u, v, 2.6, RVB('#f2fffd'), 1); x = u; y = v; } }
  if (S.eff.volt) for (const n of S.mines) if (vu(n.x, n.y)) { const a = rnd(TAU), b = a + rnd(1, 2.4); trait(n.x + cos(a) * 13, n.y - 6 + sin(a) * 10, n.x + cos(b) * 13, n.y - 6 + sin(b) * 10, 2.4, bleu, .95); }
  for (const a of S.arcs) { const pts = []; a.pts.forEach((p, i) => { if (!i) { pts.push(p); return; } const q = a.pts[i - 1]; for (let k = 1; k <= 5; k++) pts.push({ x: lerp(q.x, p.x, k / 5) + (k < 5 ? rnd(-11, 11) : 0), y: lerp(q.y, p.y, k / 5) + (k < 5 ? rnd(-11, 11) : 0) }); }); for (const [w, col, al] of [[10, '#3cdcd2', .5], [3.4, '#f2fffd', 1]]) for (let i = 1; i < pts.length; i++) trait(pts[i - 1].x, pts[i - 1].y, pts[i].x, pts[i].y, w, RVB(col), al); }
  for (const r of S.ring) { const f = r.t / r.m; cercle(r.x, r.y - 8, max(0, lerp(r.r, r.R, sqrt(f))), RVB(r.c || '#fff0c8'), 1 - f); }
  if (S.sh > 0 && !c.mort && !menu) { const al = .25 + .45 * S.sh / S.shMax, b = RVB('#7ff3ea'); cercle(c.x, c.y - 14, 47, b, al, .87); im(reg.disque, c.x, c.y - 14, 97, 84, b, al * .22); }

  // --- lumières additives ; la teinte du jour est faite dans le shader ---
  const jour = menu ? .45 : S.av ? clamp(c.x / 21000, 0, 1) * .85 : clamp((S.t - S.cyc0) / TBOSS, 0, 1), A = [255, 250, 238], B_ = [255, 206, 150], C = [228, 142, 116], m1 = jour < .55 ? jour / .55 : 1, m2 = jour < .55 ? 0 : (jour - .55) / .45, tj = [0, 1, 2].map(i => lerp(lerp(A[i], B_[i], m1), C[i], m2) / 255);
  if (m2 > .15) { const ph = (o, l, w, d, al) => imA(reg.cone, o.x + cos(o.a) * (d + l / 2), o.y + sin(o.a) * (d + l / 2), l, w, o.a, BL, al, 2); if (!c.mort) ph(c, 350, 220, 30, m2 * .42); for (const e of S.ens) if (e.id !== 'bossw' && e.id !== 'cuve' && !e.zo && vu(e.x, e.y, 200)) { const k = e.id === 'bosst' ? 2 : .62; ph(e, 256 * k, 160 * k, e.r, m2 * .3); } }
  for (const r of S.ring) if (!r.c) im(reg.lum, r.x, r.y, r.R * 3.8, r.R * 3.8, BL, .5 * (1 - r.t / r.m), 2);
  // --- vent et tempête (pixels écran) ---
  const T = S.tempV, vt = RVB('#ffe4b8');
  for (const v of vents) { v.x += v.v * dt * (.35 + T * 1.1); if (v.x > 1.15) { v.x = -.15; v.y = Math.random(); } const l = v.l * (1 + T) * DPR; rect(reg.ligne, v.x * W + l / 2, v.y * H - v.l * .06 * DPR, l, -v.l * .12 * DPR, 0, 2.2 * DPR, vt, .17 + T * .28, 3); }
  if (T > .01) { rect(reg.plein, W / 2, H / 2, W, 0, 0, H, RVB('#d68e4e'), .3 * T, 3); for (const n of nuees) { n.x += n.v * dt * .5; if (n.x > 1.3) { n.x = -.3; n.y = Math.random(); } rect(reg.sab[n.s], n.x * W, n.y * H, n.r * 2 * DPR, 0, 0, n.r * 1.2 * DPR, BL, .55 * T, 3); } }
  if (S.tuto) reperes({ trait, cercle, disque, imA, vu });
  // --- textes et flèches ---
  for (const t of S.txt) { const k = t.t * (1 + max(0, t.life / t.max - .8) * 2) * clamp(VUE.Z, .85, 1.3) * DPR / 56, G = [...t.s].map(lettre), col = RVB(t.c), al = min(1, t.life / t.max * 2); let x = X(t.x) - G.reduce((s, q) => s + q.a, 0) * k / 2; const y = Y(t.y) - 18 * k; for (const q of G) { rect(q.r, x + q.a * k / 2, y, q.w * k, 0, 0, 80 * k, col, al, 4); x += q.a * k; } }
  if (!menu) for (const [q, col] of [...S.gems.filter(q => q.k !== 'xp').map(q => [q, '#4fe0d4']), ...S.ens.filter(e => e.id === 'elite' || e.id === 'bosst' || e.id === 'fossoyeur' || e.id === 'hurleur').map(e => [e, '#ff3a20']), ...(S.tuto ? S.tuto.buts.map(q => [q, '#ffd84a']) : []), ...(S.av ? ciblesAv().map(q => [q, '#ffd84a']) : [])]) { const sx = X(q.x) / DPR, sy = Y(q.y) / DPR; if (sx > 20 && sx < VUE.W - 20 && sy > 20 && sy < VUE.H - 20) continue; const a = atan2(sy - VUE.H / 2, sx - VUE.W / 2), k = cos(a) * 40 * DPR, s = sin(a) * 40 * DPR; rect(reg.fleche, clamp(sx, 40, VUE.W - 40) * DPR, clamp(sy, 80, VUE.H - 60) * DPR, k, s, -s, k, RVB(col), 1, 4); }

  // --- envoi : le sol, puis tout le reste d'un coup ---
  const dg = menu ? 0 : clamp(max((S.rouge || 0) * 1.1, c.hp < c.max * .3 && !c.mort ? .22 + sin(S.rt * 6) * .1 : 0), 0, 1);
  gl.viewport(0, 0, W, H);
  for (const [p, u] of [[psol, Us], [prog, U]]) { gl.useProgram(p); gl.uniform2f(u.res, W, H); gl.uniform3f(u.jour, ...tj); gl.uniform1f(u.rouge, dg); if (p === psol) { gl.uniform3f(u.vue, ox, oy, Z); gl.uniform1f(u.route, S.av ? 0 : 1); gl.disable(gl.BLEND); gl.drawArrays(gl.TRIANGLES, 0, 3); gl.enable(gl.BLEND); } }
  gl.bufferData(gl.ARRAY_BUFFER, buf.byteLength, gl.DYNAMIC_DRAW); gl.bufferSubData(gl.ARRAY_BUFFER, 0, buf, 0, N * NF); gl.drawArraysInstanced(gl.TRIANGLE_STRIP, 0, 4, N);
}
