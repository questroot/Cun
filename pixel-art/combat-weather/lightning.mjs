// node pixel-art/combat-weather/lightning.mjs <pixelfx checkout>
import { writeFileSync } from "node:fs";
import { resolve } from "node:path";
import { pathToFileURL } from "node:url";

const root = pathToFileURL(resolve(process.argv[2]) + "/");
const { createFrame, painterFor, composite, hex, rand, smooth } = await import(new URL("src/core/index.js", root));
const { encodePNG } = await import(new URL("tools/lib/png.mjs", root));
const spell = ["#613eff", "#478fff", "#85f5ff", "#f9ffff"].map(hex);
const sky = ["#3547bc", "#6abbff", "#aeecff", "#f8ffff"].map(hex);
const guard = ["#6230db", "#9b67ff", "#f7adff", "#fff9e3"].map(hex);

// Jagged subdivisions share their endpoints, including the joints between forks.
function arc(p, C, a, b, seed, layers, energy, main = false) {
  if (layers) {
    const [dx, dy] = [b[0] - a[0], b[1] - a[1]];
    const k = (rand(seed, layers) - .5) * .49;
    const mid = [a[0] + .49 * dx - k * dy, a[1] + .49 * dy + k * dx];
    arc(p, C, a, mid, seed * 2, layers - 1, energy, main);
    arc(p, C, mid, b, seed * 2 + 1, layers - 1, energy, main);
    return;
  }
  p.glowLine(...a, ...b, main ? 8 : 5, C[0], energy * .46);
  if (main && energy > .25) p.beam(...a, ...b, 3.7 * energy, C[1]);
  p.line(...a, ...b, C[energy > .76 ? 3 : energy > .45 ? 2 : 1], Math.min(1, energy * 2));
}

function sparks(p, C, f, range, count, x0 = 0) {
  for (let i = 0; i < count; i++) {
    const t = (f - i % 3) / (9 + i % 4);
    if (t < 0 || t >= 1) continue;
    const x = (i % 2 ? -1 : 1) * range * (.22 + .78 * rand(i, 3));
    const h = range * (.12 + .66 * rand(i, 5));
    const loc = u => [x0 + x * u, -4 * h * u * (1 - u) + u * range * .22 * (rand(i, 8) - .5)];
    const tip = loc(t);
    p.glow(...tip, 4, C[1], .55 * (1 - t));
    p.line(...loc(Math.max(0, t - .075)), ...tip, C[t < .55 ? 3 : 2], 1 - t * t);
  }
}

// Points run down the trunk. Each offshoot starts at the actual painted joint.
const spellPath = [[5,-196],[-9,-175],[3,-154],[-4,-132],[13,-103],[4,-100],
  [-9,-76],[-2,-71],[-12,-53],[4,-32],[-3,-28],[0,0]];
const cloudPath = [[0,-114],[9,-96],[-4,-73],[7,-69],[-6,-51],[-2,-43],[-16,-25],[-11,0]];
const fistPath = [[6,-53],[-4,-44],[5,-33],[-1,-28],[4,-17],[-3,-11],[0,0]];

function strike(p, C, f, path, reach) {
  const strength = 1 - smooth(.08, .35, f * .052);
  const skyBolt = C === sky;
  const origin = path.at(-1);
  const seed = f + 27;
  if (strength > 0) {
    const pts = path.map(([x,y], i) => [x + (i === 0 || i === path.length - 1 ? 0 : (rand(i, seed) - .5) * 4), y]);
    for (let i = 1; i < pts.length - 1; i += 2) {
      const a = pts[i], side = i % 4 === 1 ? -1 : 1;
      const step = side * (.49 + .2 * rand(i, 1)) * reach;
      const mid = [a[0] + step * .6, a[1] + reach * .28];
      const tip = [a[0] + step, Math.min(-2, mid[1] + reach * (.38 + .39 * rand(i, 6)))];
      arc(p, C, a, mid, seed + i, 2, .85 * strength);
      arc(p, C, mid, tip, seed + i + 1, 2, .64 * strength);
      arc(p, C, mid, [tip[0] + side * 4, mid[1] + reach * .28], seed + i + 2, 2, .64 * strength);
    }
    for (let i = 1; i < pts.length; i++) {
      arc(p, C, pts[i-1], pts[i], seed + i, 2, strength, true);
    }
    p.glow(...origin, reach * .36, C[1], .85 * strength);
    p.glowLine(origin[0] - reach * .54, 0, origin[0] + reach * .54, 0, reach * .24, C[0], .65 * strength);
    if (skyBolt) p.glow(...pts[0], 10, C[2], strength);
  }
  if (!skyBolt && f < 8) {
    for (let j = 0; j < 7; j++) {
      const theta = j * 2 * Math.PI / 7;
      const r = reach * (.46 + .34 * rand(j, 8) + f * .024);
      arc(p, C, [0,0], [Math.cos(theta)*r, Math.sin(theta)*r*.25], j + seed, 3, 1 - f / 8);
    }
  }
  sparks(p, C, f, skyBolt ? 16 : reach, skyBolt ? 14 : 26, origin[0]);
}

function arcing(p, f, radius) {
  for (let i = 0; i < 3; i++) {
    const pos = a => [Math.cos(a) * radius, Math.sin(a) * radius * .85];
    const theta = i * 2.09 + f * Math.PI / 6;
    const a = pos(theta), b = pos(theta + 1.4);
    arc(p, guard, a, b, f * 3 + i, 2, 1);
    arc(p, guard, a, [a[0] * .45, a[1] * .35], i + f, 1, .7);
    if (radius > 10) arc(p, guard, a, [b[0] * .68, b[1] * .45], i + f, 2, .84);
    p.glow(...a, 4, guard[2], .6);
  }
}

const sheet = createFrame(112 * 12, 540);
const p = painterFor(sheet);
for (let f = 0; f < 12; f++) {
  strike(p.place(112*f+56, 206), spell, f, spellPath, 42);
  strike(p.place(112*f+56, 224+125), sky, f, cloudPath, 40);
  strike(p.place(56*f+28, 368+65), guard, f, fistPath, 20);
  arcing(p.place(24*f+12, 448+12), f, 6);
  arcing(p.place(36*f+18, 472+18), f, 12);
  sparks(p.place(32*f+16, 508+16), guard, f, 11, 16);
}
const rgba = composite(sheet, new Uint8ClampedArray(sheet.w * sheet.h * 4));
writeFileSync(new URL("../../card-demo/assets/fudi/lightning.png", import.meta.url), encodePNG(sheet.w, sheet.h, rgba));
