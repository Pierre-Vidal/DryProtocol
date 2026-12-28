// Modèles "sprite stacking" : chaque véhicule est une pile de tranches horizontales
// dessinées de bas en haut, ce qui donne du volume dans n'importe quelle rotation.
const DZ = 1.5;
function teinte(c, k) {
  const n = parseInt(c.slice(1), 16); let r = n >> 16, g = n >> 8 & 255, b = n & 255;
  if (k < 1) { r *= k; g *= k; b *= k; } else { const t = k - 1; r += (255 - r) * t; g += (255 - g) * t; b += (255 - b) * t; }
  return `rgb(${r | 0},${g | 0},${b | 0})`;
}
// Primitives (x vers l'avant, y à droite, z vers le haut)
const Bx = (x, y, w, h, z0, z1, c, o) => ({ k: 'b', x, y, w, h, z0, z1, c, ...o });
const Cy = (x, y, r, z0, z1, c, o) => ({ k: 'c', x, y, r, z0, z1, c, ...o });
const Po = (pts, z0, z1, c, o) => ({ k: 'p', x: 0, y: 0, pts, z0, z1, c, ...o });
const Tu = (x, y, len, r, zc, c, o) => ({ k: 't', x, y, len, r, zc, z0: zc - r, z1: zc + r, c, ...o }); // cylindre couché
const roue = (x, y, r = 7, l = 6) => Tu2(x, y, r, l);
const Tu2 = (x, y, r, l) => ({ k: 'w', x, y, r, l, z0: 0, z1: r * 2, c: '#241813' });

function cuire(parts) {
  let X = 0, Y = 0, H = 0;
  for (const p of parts) {
    if (p.k === 'p') for (const [a, b] of p.pts) { X = max(X, abs(a)); Y = max(Y, abs(b)); }
    else { const w = p.k === 'b' ? p.w / 2 : p.k === 't' ? p.len / 2 : p.r, h = p.k === 'b' ? p.h / 2 : p.k === 'w' ? p.l / 2 : p.r; X = max(X, abs(p.x) + w); Y = max(Y, abs(p.y) + h); }
    H = max(H, p.z1);
  }
  const w = Math.ceil(X + 2) * 2, h = Math.ceil(Y + 2) * 2, n = Math.ceil(H / DZ), RES = w * h > 4000 ? 1.5 : 2, W = w * RES, HH = h * RES;
  const cols = clamp(Math.ceil(sqrt((n + 1) * HH / W)), 1, floor(2040 / W)), rows = Math.ceil((n + 1) / cols), cx = i => (i % cols) * W, cy = i => floor(i / cols) * HH;
  const cv = document.createElement('canvas'); cv.width = W * cols; cv.height = HH * rows;
  const g = cv.getContext('2d', { willReadFrequently: true });
  for (let i = 0; i < n; i++) {
    const z = i * DZ;
    g.save(); g.beginPath(); g.rect(cx(i), cy(i), W, HH); g.clip();
    g.setTransform(RES, 0, 0, RES, cx(i) + W / 2, cy(i) + HH / 2);
    for (const p of parts) {
      if (z < p.z0 - .01 || z >= p.z1 - .01) continue;
      const haut = z + DZ >= p.z1 - .01, f = (z - p.z0) / max(1, p.z1 - p.z0);
      const s = p.fin === undefined ? 1 : lerp(1, p.fin, f ** 1.6);
      g.fillStyle = haut ? (p.top || teinte(p.c, 1.16)) : teinte(p.c, .5 + .38 * f);
      g.beginPath();
      if (p.k === 'b') { const a = p.w * s, b = p.h * s; g.roundRect(p.x - a / 2, p.y - b / 2, a, b, min(p.rr ?? 1.5, a / 2, b / 2)); }
      else if (p.k === 'c') g.arc(p.x, p.y, p.r * s, 0, TAU);
      else if (p.k === 'p') { p.pts.forEach(([a, b], j) => j ? g.lineTo(a * s, b * s) : g.moveTo(a * s, b * s)); g.closePath(); }
      else if (p.k === 't') { const dz = z + DZ / 2 - p.zc, hw = sqrt(max(.2, p.r * p.r - dz * dz)); g.fillStyle = teinte(p.c, .55 + .65 * (z - p.z0) / (2 * p.r)); g.roundRect(p.x - p.len / 2, p.y - hw, p.len, hw * 2, min(3, hw)); }
      else { const dz = z + DZ / 2 - p.r, hw = sqrt(max(1, p.r * p.r - dz * dz)); g.fillStyle = teinte(p.c, .7 + .8 * z / (2 * p.r)); g.rect(p.x - hw, p.y - p.l / 2, hw * 2, p.l); }
      g.fill();
      if (haut && p.k !== 't' && p.k !== 'w' && !p.plat) { g.strokeStyle = 'rgba(255,225,180,.28)'; g.lineWidth = .8; g.stroke(); }
      if (haut && p.d) { g.save(); p.d(g); g.restore(); }
    }
    g.restore();
  }
  // dernière case : silhouette pour l'ombre portée
  const om = document.createElement('canvas'); om.width = W; om.height = HH; const o = om.getContext('2d', { willReadFrequently: true });
  for (let i = 0; i < n; i++) o.drawImage(cv, cx(i), cy(i), W, HH, 0, 0, W, HH);
  o.globalCompositeOperation = 'source-in'; o.fillStyle = '#3a1408'; o.fillRect(0, 0, W, HH); g.drawImage(om, cx(n), cy(n));
  return { cv, w, h, n, H, W, HH, cols };
}
// Versions Canvas 2D, pour les petites vues des menus seulement (le jeu passe par rendu.js)
function pile(g, m, sx, sy, ang, sc) {
  const c = cos(ang) * sc, s = sin(ang) * sc;
  for (let i = 0; i < m.n; i++) { g.setTransform(c, s, -s, c, sx, sy - i * DZ * sc); g.drawImage(m.cv, (i % m.cols) * m.W, floor(i / m.cols) * m.HH, m.W, m.HH, -m.w / 2, -m.h / 2, m.w, m.h); }
}
function ombre(g, m, sx, sy, ang, sc) {
  const c = cos(ang) * sc, s = sin(ang) * sc, e = m.H * .5 * sc;
  g.setTransform(c, s, -s, c, sx + e, sy + e * .55); g.drawImage(m.cv, (m.n % m.cols) * m.W, floor(m.n / m.cols) * m.HH, m.W, m.HH, -m.w / 2, -m.h / 2, m.w, m.h);
}

const crane = (x, y, s) => g => { // crâne peint
  g.translate(x, y); g.rotate(PI / 2); g.scale(s, s); g.fillStyle = '#f3e2c2';
  g.beginPath(); g.arc(0, -1, 5, 0, TAU); g.fill(); g.fillRect(-3, 2, 6, 4);
  g.fillStyle = '#1d0f09'; g.beginPath(); g.arc(-2, -1, 1.5, 0, TAU); g.arc(2, -1, 1.5, 0, TAU); g.fill(); g.fillRect(-1.6, 4, .8, 2); g.fillRect(.8, 4, .8, 2);
};
const bandes = (x, y, w, h, c) => g => { g.beginPath(); g.rect(x - w / 2, y - h / 2, w, h); g.clip(); g.fillStyle = c; for (let i = -w; i < w; i += 7) { g.beginPath(); g.moveTo(x + i, y - h / 2); g.lineTo(x + i + 3.5, y - h / 2); g.lineTo(x + i + 3.5 + h / 2, y + h / 2); g.lineTo(x + i + h / 2, y + h / 2); g.fill(); } };
const pointes = (x, y, n, pas, l, z, c = '#d8c7a5') => Array.from({ length: n }, (_, i) => { const px = x + (i - (n - 1) / 2) * pas, s = y > 0 ? 1 : -1; return Po([[px - 2.5, y], [px + 2.5, y], [px, y + l * s]], z, z + 3, c); });

const ACIER = '#8b8680', ROUILLE = '#7d3b21', BOIS = '#8a5f38', NOIR = '#2a1d17';
const chassis = (c, c2) => [
  roue(-15, -13), roue(-15, 13), roue(1, -13), roue(1, 13),
  Bx(0, 0, 52, 24, 7, 10, '#3b2a21'), Bx(29, 0, 14, 4, 6, 9, '#4b4039'),
  Bx(0, 0, 50, 28, 10, 13, c, { top: c2 })
];
const blindes = lv => [
  ...(lv >= 3 ? [Bx(0, -14.5, 44, 2.5, 6, 18, '#6b625a'), Bx(0, 14.5, 44, 2.5, 6, 18, '#6b625a')] : []),
  ...(lv >= 5 ? [...pointes(0, -16, 5, 9, 6, 10, '#f3e2c2'), ...pointes(0, 16, 5, 9, 6, 10, '#f3e2c2')] : [])
];
const etage = (lv, base) => base.concat(blindes(lv));

const FAB = {
  cab: () => [
    roue(20, -14, 8), roue(20, 14, 8), roue(-15, -14, 8), roue(-15, 14, 8), roue(-27, -13, 7), roue(-27, 13, 7),
    Bx(-2, 0, 64, 18, 6, 11, '#3a2a22'),
    Bx(19, 0, 26, 21, 10, 20, '#a8321a', { top: '#c94426' }), Bx(20, 0, 14, 11, 20, 25, ACIER, { d: g => { g.fillStyle = '#3a3532'; for (let i = 0; i < 3; i++) g.fillRect(15 + i * 4, -4, 2, 8); } }),
    Bx(-4, 0, 21, 27, 10, 33, '#b2371c', { top: '#cf4a2a', d: crane(-4, 0, 1.25) }), Bx(-4, 0, 22, 25, 21, 28, '#17323a'),
    Bx(-22, 0, 15, 24, 10, 18, '#53372a', { d: bandes(-22, 0, 13, 22, '#c98b2e') }),
    Cy(-16, -14, 2.4, 9, 39, '#a59c90', { top: '#17100d' }), Cy(-16, 14, 2.4, 9, 39, '#a59c90', { top: '#17100d' }),
    Po([[31, -18], [36, -10], [40, 0], [36, 10], [31, 18], [28, 14], [30, 0], [28, -14]], 3, 13, '#6f665d'),
    ...pointes(33, 17, 1, 1, 6, 8), ...pointes(33, -17, 1, 1, 6, 8), Po([[38, -3], [38, 3], [47, 0]], 8, 11, '#f3e2c2'),
    Bx(32, -9, 3, 4, 13, 17, '#ffe9a8', { top: '#fff6d8' }), Bx(32, 9, 3, 4, 13, 17, '#ffe9a8', { top: '#fff6d8' })
  ],
  // --- remorques ---
  gat: lv => etage(lv, [...chassis('#8c6a2f', '#a88240'), Bx(-17, 0, 12, 20, 13, 21, '#5d5a3a', { d: bandes(-17, 0, 10, 18, '#e0b040') }), Cy(4, 0, 11, 13, 17, '#4a423b')]),
  can: lv => etage(lv, [...chassis('#5c4a3e', '#74604f'), Bx(-19, -6, 9, 10, 13, 19, BOIS), Bx(-19, 6, 9, 10, 13, 22, BOIS), Cy(3, 0, 13, 13, 18, '#3f3731')]),
  fla: lv => etage(lv, [...chassis('#8f2d17', '#a83a20'), Tu(-10, -6, 28, 6, 19, '#c8541f'), Tu(-10, 6, 28, 6, 19, '#c8541f'), Cy(13, 0, 8, 13, 18, '#3f3731')]),
  sci: lv => etage(lv, [...chassis('#6e6a64', '#857f77'), Bx(0, 0, 26, 18, 13, 22, '#9c9489', { d: g => { g.fillStyle = '#e2321b'; g.fillRect(-11, -2, 22, 4); } }), Cy(0, 0, 5, 22, 27, '#4a423b')]),
  roq: lv => etage(lv, [...chassis('#4d5a3a', '#617049'), Bx(-16, 0, 14, 22, 13, 20, '#3f4a30')]),
  tes: lv => etage(lv, [...chassis('#3d5559', '#4d6a6e'), Cy(0, 0, 10, 13, 18, '#3a332e'), Cy(0, 0, 4, 18, 33, '#b87333'), Cy(0, 0, 7, 21, 23, '#b87333'), Cy(0, 0, 6.5, 26, 28, '#b87333'), Cy(0, 0, 7, 33, 40, '#c9f7f2', { fin: .6, top: '#ffffff' }), Bx(-19, 0, 8, 20, 13, 20, '#2f4246')]),
  min: lv => etage(lv, [...chassis('#6a4a2c', '#80603c'), Bx(0, 0, 44, 24, 13, 17, '#4b3623', { d: g => { for (let i = 0; i < 3; i++) for (let j = 0; j < 2; j++) { g.fillStyle = '#2a1d17'; g.beginPath(); g.arc(-14 + i * 14, -6 + j * 12, 5, 0, TAU); g.fill(); g.fillStyle = '#e2321b'; g.beginPath(); g.arc(-14 + i * 14, -6 + j * 12, 1.8, 0, TAU); g.fill(); } } }), Bx(-24, 0, 5, 20, 8, 14, '#6b625a')]),
  rep: lv => etage(lv, [...chassis('#a48f6c', '#bba683'), Bx(-4, 0, 34, 24, 13, 27, '#d6c39c', { top: '#e9d8b4', d: g => { g.fillStyle = '#e2321b'; g.fillRect(-13, -3, 18, 6); g.fillRect(-7, -9, 6, 18); } }), Bx(17, -7, 6, 6, 13, 30, '#c98b2e')]),
  bou: lv => etage(lv, [...chassis('#2f6e6c', '#3a8582'), Cy(0, 0, 12, 13, 19, '#2b3f42'), Cy(0, 0, 10, 19, 29, '#58d8cd', { fin: .35, top: '#e2fffb' }), Cy(-17, -7, 3, 13, 26, '#b87333'), Cy(-17, 7, 3, 13, 26, '#b87333'), Cy(17, -7, 3, 13, 26, '#b87333'), Cy(17, 7, 3, 13, 26, '#b87333')]),
  aim: lv => etage(lv, [...chassis('#4c4340', '#625752'), Bx(-15, 0, 14, 22, 13, 20, '#6e4526'), Po([[-4, -11], [16, -11], [16, -4], [4, -4], [4, 4], [16, 4], [16, 11], [-4, 11]], 13, 24, '#c22c18', { d: g => { g.fillStyle = '#efe6d8'; g.fillRect(11, -11, 5, 7); g.fillRect(11, 4, 5, 7); } })]),
  bar: lv => etage(lv, [...chassis('#3d3428', '#52462f'), ...[-8, 8].flatMap(y => [Cy(-18, y, 6, 13, 27, '#231a15', { top: '#3a2c22' }), Cy(-18, y, 6.5, 18, 20, '#c98b2e')]), Cy(4, 0, 11, 13, 17, '#4a423b')]),
  azo: lv => etage(lv, [...chassis('#5f7f92', '#7699ad'), Tu(-10, -7, 28, 6.5, 19, '#dceef5'), Tu(-10, 7, 28, 6.5, 19, '#dceef5'), Bx(-10, 0, 4, 27, 13, 27, '#2f6fb0'), Cy(13, 0, 8, 13, 18, '#3b4a52')]),
  aci: lv => etage(lv, [...chassis('#4b5a24', '#60722f'), Cy(-14, 0, 11, 13, 29, '#8fbf2a', { top: '#d2f25a' }), Cy(-14, 0, 11.6, 17, 19, '#3a332e'), Cy(-14, 0, 11.6, 24, 26, '#3a332e'), Cy(9, 0, 8, 13, 18, '#3f3731')]),
  gaz: lv => etage(lv, [...chassis('#54405c', '#6b5375'), ...[[-20, -7], [-20, 7], [-9, -7], [-9, 7]].flatMap(([x, y]) => [Cy(x, y, 4.6, 13, 28, '#6fae58', { top: '#a6df86' }), Cy(x, y, 2, 28, 31, '#2a1d17')]), Cy(8, 0, 9, 13, 18, '#3f3731')]),
  har: lv => etage(lv, [...chassis('#5b4a44', '#766159'), Tu2(-16, 0, 9, 18), Bx(-16, -11, 14, 3, 10, 28, '#8b8680'), Bx(-16, 11, 14, 3, 10, 28, '#8b8680'), Cy(6, 0, 9, 13, 18, '#3f3731')]),
  dro: lv => etage(lv, [...chassis('#74602c', '#927a3a'), Bx(0, 0, 40, 24, 13, 24, '#d6a322', { top: '#edbc36', d: g => { for (let i = 0; i < 3; i++) for (let j = 0; j < 2; j++) { g.save(); g.translate(-12 + i * 12, -6 + j * 12); g.fillStyle = '#2a1d17'; g.beginPath(); for (let k = 0; k < 6; k++) g.lineTo(cos(k * PI / 3) * 5, sin(k * PI / 3) * 5); g.fill(); g.restore(); } } })]),
  // --- tourelles (tournent sur les remorques) ---
  tgun: () => [Cy(0, 0, 5, 0, 5, '#5d544c'), Tu(8, 0, 14, 1.8, 5, '#2a2522')],
  tgat: lv => [Bx(-2, 0, 13, 13, 0, 8, '#7a6a3a'), ...(lv >= 3 ? [Tu(13, -4, 20, 2.6, 6, '#2f2a27'), Tu(13, 4, 20, 2.6, 6, '#2f2a27')] : [Tu(13, 0, 20, 3.2, 6, '#2f2a27')]), Bx(4, 0, 2, 15, 3, 11, '#8b8680')],
  tcan: lv => [Cy(-2, 0, 10, 0, 9, '#6a5a4c', { d: crane(-2, 0, 1) }), Tu(18, 0, 28, lv >= 3 ? 5 : 4, 6, '#3a322d'), Tu(31, 0, 6, lv >= 3 ? 6.4 : 5.2, 6, '#231c18')],
  tfla: lv => [Cy(0, 0, 6, 0, 7, '#5d544c'), Tu(11, 0, 18, 2.4, 5, '#8b8680'), Tu(20, 0, 5, 3.6, 5, '#2a1d17'), ...(lv >= 3 ? [Tu(-11, 0, 18, 2.4, 5, '#8b8680'), Tu(-20, 0, 5, 3.6, 5, '#2a1d17')] : [])],
  troq: () => [Bx(0, 0, 24, 20, 3, 14, '#55633f', { top: '#6b7c50' }), Cy(-2, 0, 6, 0, 3, '#3a332e'), ...[-6, 0, 6].flatMap(y => [Tu(13, y, 5, 2.4, 6, '#c22c18'), Tu(13, y, 5, 2.4, 11, '#c22c18')])],
  tbar: lv => [Bx(-2, 0, 14, 12, 0, 5, '#6e4526'), Bx(4, -5, 24, 2.5, 5, 8, BOIS), Bx(4, 5, 24, 2.5, 5, 8, BOIS), Bx(15, 0, 4, 13, 4, 9, '#8b8680'), Cy(8, 0, lv >= 3 ? 6 : 5, 6, 17, '#231a15', { top: '#c98b2e' })],
  tazo: lv => [Cy(0, 0, 6, 0, 8, '#9fc4d6'), Tu(12, 0, 20, 2.8, 5, '#dceef5'), Tu(22, 0, 5, lv >= 3 ? 5 : 4, 5, '#2f6fb0')],
  taci: lv => [Cy(0, 0, 6, 0, 8, '#5d544c'), Tu(11, 0, 16, lv >= 3 ? 4 : 3, 6, '#8fbf2a'), Tu(20, 0, 4, 5, 6, '#3a332e')],
  tgaz: lv => [Cy(0, 0, 7, 0, 7, '#5d544c'), ...(lv >= 3 ? [-5, 5] : [0]).map(y => Tu(11, y, 20, 4, 7, '#6fae58')), Bx(2, 0, 4, 17, 2, 11, '#3a332e')],
  thar: lv => [Cy(0, 0, 6, 0, 8, '#5d544c'), Tu(9, 0, 22, 2.6, 6, '#8b8680'), Bx(8, 0, 3, lv >= 3 ? 26 : 20, 5, 8, BOIS), Po([[20, -5], [20, 5], [31, 0]], 5, 8, '#f3e2c2')],
  drone: () => [Bx(0, 0, 12, 8, 2, 7, '#d6a322', { top: '#edbc36' }), Bx(6, 0, 3, 4, 2, 6, '#e2321b'), ...[[-7, -8], [-7, 8], [7, -8], [7, 8]].flatMap(([x, y]) => [Bx(x * .6, y * .6, 6, 3, 4, 6, '#3a332e'), Cy(x, y, 5, 6, 8, '#8b8680', { top: '#d8d2c6' })])],
  fut: () => [Cy(0, 0, 7, 0, 17, '#231a15', { top: '#3a2c22' }), Cy(0, 0, 7.5, 5, 7, '#c98b2e'), Cy(0, 0, 7.5, 11, 13, '#c98b2e')],
  borne: () => [Cy(0, 0, 9, 0, 5, '#4b3a30'), Cy(0, 0, 3, 5, 52, '#8a5f38'), Bx(9, 0, 18, 2, 38, 50, '#2fb9b0'), Cy(0, 0, 5, 50, 56, '#f3e2c2')],
  lame: () => { const r = 13, pts = []; for (let i = 0; i < 24; i++) { const a = i / 24 * TAU, q = i % 2 ? r : r * .74; pts.push([cos(a) * q, sin(a) * q]); } return [Po(pts, 0, 3, '#d9d4ca', { top: '#efeae0', d: g => { g.fillStyle = '#7d3b21'; g.beginPath(); g.arc(0, 0, 4, 0, TAU); g.fill(); } })]; },
  mine: () => [Cy(0, 0, 8, 0, 5, '#3a332e'), Cy(0, 0, 3, 5, 8, '#e2321b')],
  // --- ennemis ---
  moto: () => [roue(10, 0, 5, 3.5), roue(-10, 0, 5, 4.5), Bx(0, 0, 18, 5, 5, 11, '#4a2f22'), Bx(8, 0, 2, 13, 11, 13, '#8b8680'), Bx(-3, 0, 8, 10, 11, 20, '#6b5846'), Cy(-1, 0, 4, 20, 27, '#efe0c0', { top: '#fff3da' })],
  jeep: () => [roue(14, -11, 6.5), roue(14, 11, 6.5), roue(-13, -11, 6.5), roue(-13, 11, 6.5), Bx(0, 0, 44, 20, 6, 12, '#5f5a34', { top: '#77713f' }), Bx(14, 0, 14, 18, 12, 15, '#6b6539', { d: bandes(14, 0, 12, 16, '#2a1d17') }), Bx(4, 0, 2, 18, 12, 21, '#17323a'), Bx(-4, 0, 14, 18, 12, 14, NOIR), Bx(-13, -8, 3, 3, 12, 24, '#6f665d'), Bx(-13, 8, 3, 3, 12, 24, '#6f665d'), Cy(-1, -4, 3.5, 13, 21, '#efe0c0'), Bx(24, 0, 4, 22, 6, 11, '#8b8680'), ...pointes(-2, 11, 3, 9, 4, 9), ...pointes(-2, -11, 3, 9, 4, 9)],
  // --- aventure ---
  bus: () => [roue(30, -17, 9, 7), roue(30, 17, 9, 7), roue(-28, -17, 9, 7), roue(-28, 17, 9, 7), Bx(0, 0, 92, 34, 8, 20, '#c98b2e', { top: '#e0a544' }), Bx(-2, 0, 84, 35, 20, 29, '#17323a'), Bx(-2, 0, 86, 33, 29, 34, '#c98b2e', { top: '#e6b45c', d: g => { g.fillStyle = '#8a5f38'; for (const [x, y, w, h] of [[-30, -8, 18, 12], [-4, 4, 22, 11], [22, -6, 14, 14]]) g.fillRect(x - w / 2, y - h / 2, w, h); } }), Bx(46, 0, 4, 30, 8, 14, '#8b8680')],
  cuve: () => [Cy(0, 0, 33, 0, 4, '#4b3a30'), Cy(0, 0, 30, 4, 46, '#8b8680', { top: '#a59c90', d: g => { g.fillStyle = '#e2321b'; g.beginPath(); g.moveTo(0, -12); g.quadraticCurveTo(11, 3, 0, 11); g.quadraticCurveTo(-11, 3, 0, -12); g.fill(); } }), Cy(0, 0, 30.8, 12, 16, '#7d3b21'), Cy(0, 0, 30.8, 32, 36, '#7d3b21'), Tu(34, 0, 14, 4, 10, '#6b625a')],
  maison: k => [Bx(0, 0, 74, 58, 0, 27, k === 'b' ? '#b98a5a' : '#c9a06c', { top: '#8a5f38' }), Bx(0, 0, 66, 50, 27, 30, k === 'b' ? '#7d5236' : '#94653f', { d: g => { g.fillStyle = '#6b625a'; g.fillRect(-20, -16, 26, 18); g.fillStyle = '#5a3a26'; g.fillRect(12, 4, 14, 12); } }), Bx(0, 29.5, 13, 2, 0, 17, '#3a2519'), Bx(-22, 29.5, 11, 2, 11, 20, '#17323a'), Bx(22, 29.5, 11, 2, 11, 20, '#17323a'), Cy(22, -14, 7, 30, 41, '#7f6a55', { top: '#4a3a2e' })],
  mur: () => [Bx(0, 0, 62, 20, 0, 40, '#7a6654', { top: '#947d67', d: g => { g.strokeStyle = '#5a4838'; g.lineWidth = 1.5; for (let i = -24; i <= 24; i += 12) { g.beginPath(); g.moveTo(i, -9); g.lineTo(i, 9); g.stroke(); } } }), Bx(0, 11, 58, 2, 6, 30, '#7d3b21'), ...pointes(0, 10, 4, 15, 9, 34, '#8b8680')],
  tour: () => [Bx(0, 0, 58, 58, 0, 62, '#6b5746', { top: '#7f6957' }), Bx(0, 0, 66, 66, 62, 70, '#8a5f38'), Bx(0, 0, 44, 44, 70, 84, '#7d3b21', { top: '#94482a', d: crane(0, 0, 2.2) })],
  porte: () => [Bx(0, 0, 60, 14, 0, 48, '#6e4526', { top: '#8a5f38' }), Bx(0, 7.5, 56, 2, 8, 13, '#8b8680'), Bx(0, 7.5, 56, 2, 32, 37, '#8b8680'), ...pointes(0, 7, 4, 14, 8, 22, '#d8c7a5')],
  tente: () => [Bx(0, 0, 46, 40, 0, 26, '#b2371c', { fin: .12, top: '#cf4a2a', plat: 1 }), Bx(21, 0, 3, 12, 0, 13, '#2a1712')],
  // --- zombies ---
  marcheur: k => { const h = { a: '#4a5560', b: '#6b3a2a', c: '#57486b' }[k] || '#4a5560', p = '#93a866'; return [Bx(-1, -3, 5, 4, 0, 7, '#3a2f2a'), Bx(2, 3, 5, 4, 0, 7, '#3a2f2a'), Bx(0, 0, 7, 12, 7, 15, h), Bx(6, -5, 9, 3, 11, 14, p), Bx(5, 5, 8, 3, 10, 13, p), Cy(1, 0, 4.3, 15, 21, p, { top: '#a9bd7a' })]; },
  coureur: k => { const h = { a: '#a8321a', b: '#c98b2e', c: '#2f6e6c' }[k] || '#a8321a', p = '#b5c27c'; return [Bx(-5, -3, 7, 3, 0, 6, '#3a2f2a'), Bx(4, 3, 7, 3, 0, 6, '#3a2f2a'), Bx(1, 0, 9, 9, 6, 12, h), Bx(9, -5, 8, 2.5, 9, 11, p), Bx(-4, 5, 8, 2.5, 9, 11, p), Cy(6, 0, 3.8, 11, 17, p, { top: '#cdd893' })]; },
  gonfle: () => [Bx(0, -6, 6, 5, 0, 6, '#3a2f2a'), Bx(0, 6, 6, 5, 0, 6, '#3a2f2a'), Cy(0, 0, 11, 6, 12, '#7f9c33'), Cy(0, 0, 14.5, 12, 22, '#a6c23a', { fin: .75, top: '#d2f25a' }), Cy(-6, 7, 3, 15, 20, '#e6ff8a'), Cy(5, -8, 3.4, 14, 20, '#e6ff8a'), Cy(9, 0, 4, 19, 26, '#93a866')],
  hurleur: () => [Bx(0, -3, 4, 3, 0, 9, '#2a1d17'), Bx(0, 3, 4, 3, 0, 9, '#2a1d17'), Bx(0, 0, 6, 10, 9, 21, '#e9d5ae'), Bx(3, -8, 10, 2.5, 17, 20, '#d9d0b8'), Bx(3, 8, 10, 2.5, 17, 20, '#d9d0b8'), Cy(1, 0, 4.6, 21, 30, '#efe6d0', { top: '#fff6e0' }), Cy(4, 0, 2.6, 23, 27, '#5c0716')],
  colosse: () => [Bx(-2, -11, 12, 10, 0, 12, '#3a2f2a'), Bx(4, 11, 12, 10, 0, 12, '#3a2f2a'), Bx(0, 0, 26, 40, 12, 32, '#6f8248', { top: '#87994f', rr: 7, d: g => { g.strokeStyle = '#5c1a12'; g.lineWidth = 3; g.beginPath(); g.moveTo(-9, -14); g.lineTo(3, -4); g.moveTo(-8, 8); g.lineTo(5, 14); g.stroke(); } }), Tu(17, -21, 32, 6, 22, '#7d9050'), Tu(17, 21, 32, 6, 22, '#7d9050'), Bx(33, -21, 9, 13, 14, 28, '#8b8680'), Bx(33, 21, 9, 13, 14, 28, '#8b8680'), Cy(12, 0, 8, 28, 40, '#93a866', { top: '#a9bd7a' })],
  fossoyeur: () => [Bx(-4, -20, 20, 16, 0, 20, '#2a211d'), Bx(8, 20, 20, 16, 0, 20, '#2a211d'), Bx(0, 0, 46, 66, 20, 54, '#4f5f3a', { top: '#64773f', rr: 12, d: crane(-4, 0, 2.6) }), Tu(28, -37, 56, 10, 36, '#5f7040'), Tu(28, 37, 56, 10, 36, '#5f7040'), Bx(58, -37, 14, 22, 22, 48, '#8b8680'), Bx(58, 37, 14, 22, 22, 48, '#8b8680'),
    ...[[-22, -22], [-22, 0], [-22, 22]].flatMap(([x, y], i) => [Bx(x, y, 6, 14, 46, 74 + (i === 1 ? 12 : 0), '#9c9489', { top: '#c0b8ac' })]), ...pointes(0, 32, 4, 12, 13, 40, '#f3e2c2'), ...pointes(0, -32, 4, 12, 13, 40, '#f3e2c2'), Cy(20, 0, 13, 48, 68, '#7d9050', { top: '#93a866' }), Bx(31, -5, 4, 4, 58, 62, '#e2321b'), Bx(31, 5, 4, 4, 58, 62, '#e2321b')],
  tjeep: () => [Cy(-1, 0, 4, 0, 7, '#d8b68c'), Tu(9, 0, 18, 1.8, 5, '#231c18'), Bx(4, 0, 2, 10, 1, 9, '#8b8680')],
  kami: () => [roue(12, -10, 6), roue(12, 10, 6), roue(-12, -10, 6), roue(-12, 10, 6), Bx(0, 0, 38, 18, 5, 12, '#d6a322', { top: '#edbc36', d: bandes(12, 0, 12, 16, '#1d0f09') }), Cy(-3, -5, 5, 12, 23, '#c22c18'), Cy(-3, 5, 5, 12, 23, '#c22c18'), Cy(-13, 0, 5, 12, 23, '#c22c18'), Cy(6, 0, 3.6, 12, 20, '#efe0c0')],
  brute: () => [roue(20, -17, 9, 8), roue(20, 17, 9, 8), roue(-18, -17, 9, 8), roue(-18, 17, 9, 8), Bx(0, 0, 62, 28, 9, 20, '#5a4238', { top: '#6d5246' }), Bx(-6, 0, 24, 26, 20, 32, '#4a3830', { d: crane(-6, 0, 1.4) }), Bx(5, 0, 3, 22, 23, 29, '#e08a2a'), Po([[33, -22], [42, -8], [42, 8], [33, 22], [28, 18], [28, -18]], 3, 20, '#8b8680'), ...pointes(36, 20, 1, 1, 9, 9, '#efe0c0'), ...pointes(36, -20, 1, 1, 9, 9, '#efe0c0'), Cy(-26, -10, 3, 20, 36, '#a59c90', { top: NOIR }), Cy(-26, 10, 3, 20, 36, '#a59c90', { top: NOIR })],
  mort: () => [roue(16, -12), roue(16, 12), roue(-15, -12), roue(-15, 12), Bx(0, 0, 50, 22, 7, 13, '#4f3a5a', { top: '#64496f' }), Bx(8, 0, 14, 21, 13, 25, '#5a4166'), Bx(9, 0, 13, 20, 18, 22, '#17323a'), Bx(-13, 0, 22, 20, 13, 16, NOIR), Cy(-13, 0, 7, 16, 30, '#3a332e', { top: '#120b08' })],
  elite: () => [roue(24, -20, 10, 9), roue(24, 20, 10, 9), roue(-22, -20, 10, 9), roue(-22, 20, 10, 9), Bx(0, 0, 76, 34, 10, 23, '#7a1b0e', { top: '#94281a' }), Bx(-8, 0, 28, 30, 23, 39, '#5c150b', { d: crane(-8, 0, 1.9) }), Bx(5, 0, 4, 26, 27, 34, '#ffb45e'), Po([[40, -28], [52, 0], [40, 28], [34, 22], [34, -22]], 3, 22, '#8b8680'), ...pointes(0, 20, 6, 11, 11, 12, '#efe0c0'), ...pointes(0, -20, 6, 11, 11, 12, '#efe0c0')],
  bosst: () => [roue(38, -27, 12, 10), roue(38, 27, 12, 10), roue(-10, -27, 12, 10), roue(-10, 27, 12, 10), roue(-38, -27, 12, 10), roue(-38, 27, 12, 10),
    Bx(0, 0, 112, 44, 12, 24, '#2e2320', { top: '#3d302b' }), Bx(34, 0, 44, 36, 24, 38, '#4a1a10', { top: '#61241a' }), Bx(36, 0, 26, 18, 38, 47, ACIER, { d: g => { g.fillStyle = '#2a1d17'; for (let i = 0; i < 5; i++) g.fillRect(25 + i * 5, -7, 2.5, 14); } }),
    Bx(-6, 0, 34, 46, 24, 58, '#3a1510', { top: '#571f16', d: crane(-6, 0, 2.7) }), Bx(-5, 0, 35, 42, 41, 50, '#ff9a3a'), Bx(-42, 0, 28, 40, 24, 34, '#2e2320', { d: bandes(-42, 0, 26, 38, '#b2371c') }),
    ...[-22, 22].flatMap(y => [Cy(-24, y, 4, 20, 70, '#a59c90', { top: NOIR }), Cy(-34, y, 4, 20, 64, '#a59c90', { top: NOIR })]),
    Po([[58, -36], [76, -14], [84, 0], [76, 14], [58, 36], [50, 28], [50, -28]], 3, 26, '#7a7168'), ...[-26, -13, 0, 13, 26].map(y => Po([[66 - abs(y) * .25, y - 5], [66 - abs(y) * .25, y + 5], [96 - abs(y) * .5, y]], 10, 16, '#f3e2c2')),
    ...pointes(-5, 27, 6, 14, 14, 20, '#f3e2c2'), ...pointes(-5, -27, 6, 14, 14, 20, '#f3e2c2')],
  bossw: k => [roue(24, -24, 10, 9), roue(24, 24, 10, 9), roue(-24, -24, 10, 9), roue(-24, 24, 10, 9), Bx(0, 0, 80, 42, 10, 22, '#33251f', { top: '#453229' }), Bx(48, 0, 22, 6, 10, 14, '#6b625a'),
    ...(k === 'f' ? [Tu(-2, -9, 60, 10, 32, '#8f2d17'), Tu(-2, 9, 60, 10, 32, '#8f2d17')] : k === 'm' ? [Bx(0, 0, 60, 34, 22, 32, '#4f3a5a'), Cy(12, 0, 11, 32, 44, NOIR), Cy(-16, 0, 11, 32, 44, NOIR)] : k === 'n' ? [Bx(0, 0, 66, 38, 22, 40, '#5f4a34', { top: '#73593d', d: bandes(0, 0, 62, 34, '#33251f') })] : [Bx(0, 0, 60, 34, 22, 34, '#61241a', { d: bandes(0, 0, 56, 30, '#2e2320') })]),
    ...pointes(0, 21, 5, 15, 12, 14, '#f3e2c2'), ...pointes(0, -21, 5, 15, 12, 14, '#f3e2c2')],
  tboss: () => [Cy(0, 0, 11, 0, 9, '#5d544c'), Tu(20, -5, 28, 3.4, 6, '#1f1815'), Tu(20, 5, 28, 3.4, 6, '#1f1815')],
  // --- décor ---
  baril: () => [Cy(0, 0, 8, 0, 19, '#c22c18', { d: g => { g.fillStyle = '#edbc36'; g.beginPath(); g.arc(0, 0, 4, 0, TAU); g.fill(); } }), Cy(0, 0, 8.5, 6, 8, '#edbc36'), Cy(0, 0, 8.5, 12, 14, '#edbc36')],
  caisse: () => [Bx(0, 0, 26, 22, 0, 17, '#2f8f88', { top: '#3fb3aa', d: g => { g.strokeStyle = '#f6e4c4'; g.lineWidth = 3; g.strokeRect(-9, -7, 18, 14); } })],
  bidon: () => [Bx(0, 0, 15, 9, 0, 17, '#e2321b', { d: g => { g.fillStyle = '#f6e4c4'; g.fillRect(-4, -1.2, 8, 2.4); g.fillRect(-1.2, -3.5, 2.4, 7); } }), Cy(5, 0, 2, 17, 21, '#f6e4c4')],
  epave: () => [Bx(0, 0, 46, 22, 0, 9, '#6e3a22', { top: '#844a2c' }), Bx(-4, 0, 22, 19, 9, 18, '#5a2f1c', { top: '#6e3a22' }), Bx(-4, 0, 23, 16, 11, 15, '#2a1712'), Cy(17, -7, 5, 9, 12, '#3a2a22'), Bx(26, 9, 8, 5, 0, 4, '#844a2c')],
  arbre: () => { const p = []; for (let z = 0; z < 48; z += 3) p.push(Cy(sin(z * .12) * 3, cos(z * .1) * 2, 4 - z * .05, z, z + 3, '#5d3a26', { plat: 1 })); for (const [a, z0] of [[.6, 24], [2.8, 30], [4.6, 20], [5.6, 34]]) for (let i = 0; i < 9; i++) p.push(Cy(cos(a) * (3 + i * 2.6), sin(a) * (3 + i * 2.6), 2.4 - i * .18, z0 + i * 2, z0 + i * 2 + 3, '#6b452e', { plat: 1 })); return p; },
  os: () => [Bx(0, 0, 54, 4, 0, 4, '#e9d5ae'), ...[-18, -9, 0, 9].flatMap((x, i) => [-1, 1].flatMap(s => [0, 1, 2, 3, 4].map(k => Bx(x, s * (3 + sin(k / 4 * 2.2) * 12), 3, 5, k * 4, k * 4 + 4, '#e9d5ae')))), Cy(32, 0, 8, 0, 9, '#efddb8', { fin: .7 }), Bx(41, 0, 10, 8, 0, 5, '#e9d5ae')],
  derrick: () => [Bx(0, 0, 60, 34, 0, 5, '#4b3a30'), ...Array.from({ length: 22 }, (_, i) => { const s = 24 - i * .9; return [[-1, -1], [-1, 1], [1, -1], [1, 1]].map(([a, b]) => Bx(a * s / 2, b * s / 2, 3, 3, 5 + i * 4, 9 + i * 4, '#6e4526')).concat(i % 4 === 0 ? [Bx(0, 0, s, 2, 5 + i * 4, 7 + i * 4, '#6e4526'), Bx(0, 0, 2, s, 5 + i * 4, 7 + i * 4, '#6e4526')] : []); }).flat(), Bx(0, 0, 12, 12, 90, 97, '#844a2c')],
  roc: k => { const r = seeded(k * 77 + 5), R = [26, 40, 62][k % 3], n = 9, pts = []; for (let i = 0; i < n; i++) { const a = i / n * TAU, q = R * rnd2(r, .78, 1.05); pts.push([cos(a) * q, sin(a) * q]); } const H = R * rnd2(r, .6, .85), P1 = [], N = 11, c = ['#a9592f', '#9a4e29', '#b2643a'][k % 3]; let e = 1; for (let i = 0; i < N; i++) { const q = e, dx = i * rnd2(r, -.5, .3), dy = i * rnd2(r, -.4, .4); P1.push(Po(pts.map(([a, b]) => [a * q * rnd2(r, .96, 1.03) + dx, b * q * rnd2(r, .96, 1.03) + dy]), H * i / N, H * (i + 1) / N + .1, teinteHex(c, rnd2(r, .9, 1.06)), { plat: 1, top: teinte(c, 1.02 + i * .022) })); e -= i > 7 ? .13 : rnd2(r, .01, .055); } return P1; },
  // --- icônes des améliorations globales ---
  i_v8: () => [Bx(0, 0, 34, 22, 0, 12, '#6b625a'), ...[-12, -4, 4, 12].flatMap(x => [Cy(x, -8, 3.5, 12, 19, '#c22c18'), Cy(x, 8, 3.5, 12, 19, '#c22c18')]), Bx(0, 0, 18, 9, 12, 24, ACIER)],
  i_bli: () => [Bx(0, 0, 6, 40, 0, 32, '#6b625a', { d: g => { } }), Bx(4, -10, 3, 14, 6, 26, '#8b8680'), Bx(4, 10, 3, 14, 6, 26, '#8b8680')],
  i_cad: () => [Cy(0, 0, 13, 0, 22, '#2a1d17'), Cy(0, 0, 13.6, 7, 15, '#edbc36'), Cy(5, 0, 3, 22, 27, '#8b8680')],
  i_deg: () => [-11, 0, 11].flatMap(y => [Cy(0, y, 5, 0, 20, '#c98b2e'), Cy(0, y, 5, 20, 33, '#b87333', { fin: .1 })]),
  i_por: () => [Tu(-6, 0, 22, 6, 12, '#5a4238'), Tu(12, 0, 18, 8.5, 12, '#c98b2e'), Cy(0, 0, 3, 0, 6, ACIER)],
  i_buf: () => [Po([[-6, -26], [6, -12], [6, 12], [-6, 26], [-10, 18], [-10, -18]], 0, 16, '#8b8680'), ...[-14, 0, 14].map(y => Po([[4 - abs(y) * .3, y - 5], [4 - abs(y) * .3, y + 5], [26 - abs(y) * .3, y]], 5, 11, '#f3e2c2'))],
  i_nit: () => [Tu(0, -8, 34, 7, 8, '#2f6fb0'), Tu(0, 8, 34, 7, 8, '#2f6fb0'), Tu(20, -8, 6, 3, 8, ACIER), Tu(20, 8, 6, 3, 8, ACIER)],
  i_cri: () => [Cy(0, 0, 18, 0, 5, '#e2321b', { d: g => { g.strokeStyle = '#f6e4c4'; g.lineWidth = 3; g.beginPath(); g.arc(0, 0, 11, 0, TAU); g.stroke(); g.fillStyle = '#f6e4c4'; g.fillRect(-17, -1.5, 34, 3); g.fillRect(-1.5, -17, 3, 34); } })],
  i_las: () => { const p = []; for (let i = 0; i < 26; i++) { const a = i / 26 * TAU * .92; p.push(Cy(cos(a) * 21, sin(a) * 14, 4.5, 0, 6 + i * .25, i > 21 ? '#c22c18' : '#c98b2e', { plat: 1 })); } return p; },
  i_pou: () => { const r = seeded(9), p = []; for (let i = 0; i < 14; i++) p.push(Cy(rnd2(r, -20, 20), rnd2(r, -12, 12), rnd2(r, 6, 11), 0, rnd2(r, 8, 22), '#a8a23a', { fin: .4, plat: 1, top: '#d8d26a' })); return p; },
  i_gun: () => [Cy(0, 0, 13, 0, 8, '#b2371c'), Bx(0, 0, 14, 14, 8, 17, '#5d544c'), Tu(17, -4, 26, 2.8, 14, '#2a1d17'), Tu(17, 4, 26, 2.8, 14, '#2a1d17')],
  i_rep: () => [Bx(0, 0, 36, 24, 0, 18, '#d6c39c', { d: g => { g.fillStyle = '#e2321b'; g.fillRect(-10, -3, 20, 6); g.fillRect(-3, -9, 6, 18); } })]
};
function rnd2(r, a, b) { return a + r() * (b - a); }
function teinteHex(c, k) { const n = parseInt(c.slice(1), 16); return '#' + [n >> 16, n >> 8 & 255, n & 255].map(v => min(255, v * k | 0).toString(16).padStart(2, '0')).join(''); }
const _mod = {};
function modele(id, a) {
  if (typeof a === 'number' && id !== 'roc') a = a >= 5 ? 5 : a >= 3 ? 3 : 1; // l'aspect ne change qu'aux niveaux 3 et 5
  const k = a === undefined ? id : id + a; return _mod[k] || (_mod[k] = cuire(FAB[id](a)));
}

// Petite vue d'un modèle dans un canvas d'interface
function portrait(cv, id, lv, ang, sc, tour) {
  const g = cv.getContext('2d'), w = cv.width, h = cv.height, m = modele(id, lv);
  g.setTransform(1, 0, 0, 1, 0, 0); g.clearRect(0, 0, w, h);
  const y = h / 2 + m.H * sc * .4;
  g.globalAlpha = .3; ombre(g, m, w / 2, y, ang, sc); g.globalAlpha = 1;
  if (REM[id]?.lames) for (const s of [-1, 1]) pile(g, modele('lame'), w / 2 - sin(ang) * 17 * s * sc, y + cos(ang) * 17 * s * sc - 6 * sc, tour || 0, sc);
  pile(g, m, w / 2, y, ang, sc);
  const T = REM[id]?.tour; if (T) pile(g, modele(T, lv), w / 2 + cos(ang) * 3 * sc, y + sin(ang) * 3 * sc - 16 * sc, ang + (tour ? sin(tour * .6) * .7 : -.4), sc);
}
