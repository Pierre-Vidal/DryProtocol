// Physique (option à tester) : les véhicules sont solides. Ils se poussent selon leur poids et leur vitesse au lieu de se traverser.
const POIDS = { cab: 6, rem: 3.5, boss: 60 };
function pousse(s, vx, vy, bras = 0) { s.px = clamp((s.px || 0) + vx, -300, 300); s.py = clamp((s.py || 0) + vy, -300, 300); s.pa = clamp((s.pa || 0) + bras, -3, 3); }
function heurte(e, dt) { // un ennemi contre chaque élément du convoi
  if (e.mort || e.acc || e.har || e.h > 10) return; const c = S.cab;
  for (const s of segments()) {
    let dx = e.x - s.x, dy = e.y - s.y; const R = e.r + s.r + 2; if (abs(dx) >= R || abs(dy) >= R) continue; let q = hypot(dx, dy) || 1; if (q >= R) continue;
    const nx = dx / q, ny = dy / q, me = e.lourd ? POIDS.boss : e.masse * 1.3, ms = s === c ? POIDS.cab : POIDS.rem, pen = R - q, part = me / (me + ms);
    if (!e.lourd) { e.x += nx * pen * (1 - part); e.y += ny * pen * (1 - part); }
    const rx = -nx * pen * part, ry = -ny * pen * part; if (s === c) { c.x += rx; c.y += ry; } else { s.ox = clamp((s.ox || 0) + rx, -30, 30); s.oy = clamp((s.oy || 0) + ry, -30, 30); }
    // vitesse de rapprochement, puis échange d'élan
    const vex = cos(e.a) * e.v + e.kx, vey = sin(e.a) * e.v + e.ky, vsx = cos(s.a) * c.v + (s.px || 0), vsy = sin(s.a) * c.v + (s.py || 0), vn = (vex - vsx) * nx + (vey - vsy) * ny; if (vn >= 0) continue;
    const j = -1.35 * vn / (1 / me + 1 / ms), f = clamp(-vn / 260, 0, 1);
    if (!e.lourd) { e.kx += nx * j / me * .8; e.ky += ny * j / me * .8; e.a += (nx * sin(e.a) - ny * cos(e.a)) * f * .5; }
    pousse(s, -nx * j / ms * .8, -ny * j / ms * .8, (nx * sin(s.a) - ny * cos(s.a)) * f * part * 5);
    if (f > .35 && !((e.bruit || 0) > S.rt)) { e.bruit = S.rt + .25; etincelles(s.x + nx * s.r, s.y + ny * s.r, 5); secoue(2 + f * 6 * part); Son.joue('choc', .4 + f * .6); }
  }
}
function elan(s, dt) { // l'élan reçu se dissipe ; les remorques reviennent dans la file
  const f = 1 - min(1, (s.cab ? 5 : 3.5) * dt); s.px = (s.px || 0) * f; s.py = (s.py || 0) * f; s.pa = (s.pa || 0) * f;
  if (s.cab) { s.x += s.px * dt; s.y += s.py * dt; s.a += s.pa * dt * .35; }
  else { const r = min(1, 3 * dt); s.ox = clamp((s.ox || 0) + s.px * dt, -30, 30) * (1 - r); s.oy = clamp((s.oy || 0) + s.py * dt, -30, 30) * (1 - r); s.oa = clamp((s.oa || 0) + s.pa * dt, -.6, .6) * (1 - r); s.x += s.ox; s.y += s.oy; s.a += s.oa; }
}
function assaut(e, dt) { // les jeeps tentent de temps en temps de percuter une remorque
  e.ass = (e.ass ?? rnd(1.5, 5)) - dt; if (e.ass > 0) return null; if (e.ass < -1.6) { e.ass = rnd(3, 6); return null; }
  if (!e.proie || e.proie.ko > 0 || e.ass > -dt * 1.5) e.proie = pickOf(segments()); const s = e.proie; return [s.x + cos(s.a) * 40, s.y + sin(s.a) * 40];
}
