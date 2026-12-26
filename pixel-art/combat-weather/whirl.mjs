// node pixel-art/combat-weather/whirl.mjs ../pixelfx
import { writeFileSync } from "node:fs";
import { resolve } from "node:path";
import { pathToFileURL } from "node:url";

const root = pathToFileURL(resolve(process.argv[2]) + "/");
const { createFrame, Painter, composite, hex, rand, smooth, TAU } = await import(new URL("src/core/index.js", root));
const { encodePNG } = await import(new URL("tools/lib/png.mjs", root));
const [night, jade, sea, spray, glint, sun, gold, leaf] =
  ["#0c435d", "#008b92", "#1aced1", "#6dffdb", "#edffed", "#fff4ac", "#f7ad42", "#aadf5a"].map(hex);
const { sin, cos, abs } = Math;

// A short, clockwise gust. Split the helix by depth so the hero can stand inside it.
function vortex(back, front, t) {
  const rise = 1 - (1 - Math.min(1, t / .41)) ** 2;
  const lift = smooth(.45, 1, t);
  const height = 14 + rise * 61;
  const spin = TAU * (2.3 * t - .6 * t * t);
  const width = (.59 + .41 * rise) * (1 - .24 * lift);
  const fade = 1 - smooth(.48, .97, t);
  const center = h => h * (sin(spin - 3.2 * h) * 6 + 5 * lift);
  const radius = h => width * (10 + 29 * h + 14 * h ** 4);

  // The shaded inner wall stays behind the wielder.
  for (let y = 1; y < height; y++) {
    const h = y / height, r = radius(h);
    for (let x = -Math.floor(r); x <= r; x++) {
      const u = x / r;
      const wisp = sin(y * .51 + 2 * spin + u * 3) + sin(y * .81 + 3 * spin + u * 4);
      const col = wisp - u > .94 ? sea : wisp - u > -.4 ? jade : night;
      const alpha = (.52 - u * .13) * (1 - .6 * u * u) * fade * smooth(lift, lift + .25, h);
      back.blend(x + center(h), -y, col, alpha);
    }
  }

  // Broken crescents climb into the flared lip. Let the tips outrun their wake.
  for (let j = 0; j < 26; j++) {
    const rim = j > 19;
    const base = rim ? .94 : j * .05;
    const turn = spin * (.84 + .25 * base) + base * 14 + j * 2.40;
    const arc = 1.7 + 2.85 * rand(j, 23);
    const broad = j % 3 === 0;
    for (let i = 0; i <= 300; i++) {
      const u = i / 300, a = turn + arc * u;
      const h = base + (u - .5) * (rim ? .105 : .26);
      if (h < lift || h > 1) continue;
      const r = radius(h) + (j % 4 - 1) * 2;
      const x = r * cos(a) + center(h), y = -h * height + r * .25 * sin(a) + x * (.12 * sin(spin * .85));
      const layer = sin(a) > 0 ? front : back;
      const protect = layer === front ? 1 - smooth(14, 29, -y) * (1 - smooth(46, 59, -y)) * (1 - smooth(10, 23, abs(x))) : 1;
      const weight = Math.sqrt(sin(Math.PI * u)) * fade * protect;
      const size = weight * (broad ? 4.4 : 1.35) * (.4 + h);
      if (size < .25) continue;
      for (let n = 0; n < size; n++) {
        const core = n === 0 && broad && u > .26 && u < .9;
        const col = core ? glint : n < size * .25 ? spray : n < size * .61 ? sea : jade;
        layer.blend(x, y + n, col, weight * (layer === front ? .98 : .56));
      }
      if (broad && i % 6 === 0) layer.glow(x, y, 7, sea, weight * .037);
    }
  }

  // Flecks of earth skid outwards. Light leaves catch the updraught and tumble away.
  for (let i = 0; i < 54; i++) {
    const heavy = i >= 24;
    const life = (t - .13 * rand(i, 7)) / (heavy ? .36 + .3 * rand(i, 51) : .76 + .17 * rand(i, 47));
    if (life < 0 || life > 1) continue;
    const angle = rand(i, 17) * TAU + life * (heavy ? 1.65 : 5.8);
    const turn = 1 - (1 - life) ** 2;
    const r = (heavy ? 35 : 12) + (heavy ? 25 * life : 48 * turn) + 5 * rand(i, 5);
    const z = heavy ? 44 * life * (1 - life) : (36 + 40 * rand(i, 33)) * turn;
    const x = r * cos(angle), y = .32 * r * sin(angle) - z;
    const layer = sin(angle) > 0 ? front : back;
    const k = 1 - smooth(.69, 1, life);
    if (heavy) {
      layer.disc(x, y, 2 + life * 3, i % 2 ? sea : gold, d => .28 * (1 - d * d) * k);
      layer.line(x, y, x - sin(angle) * 3, y + cos(angle), i % 2 ? spray : sun, k);
    } else {
      const dx = 2.5 * cos(angle * 2.4), dy = 2.3 * sin(angle * 2.4);
      layer.line(x - dx, y - dy, x + dx, y + dy, i % 3 ? gold : leaf, k);
      layer.line(x - dx, y - dy - 1, x, y - 1, sun, k);
      layer.line(x, y + 1, x + dx, y + dy, i % 3 ? gold : leaf, k);
      if (i % 3 === 1) layer.glow(x, y, 5, gold, k * .6);
    }
  }
}

const sheet = createFrame(144 * 16, 136 * 2);
for (let f = 0; f < 16; f++) {
  const layer = y => new Painter(sheet).place(144 * f + 72, 104 + y);
  vortex(layer(0), layer(136), f / 16);
}
const rgba = composite(sheet, new Uint8ClampedArray(sheet.w * sheet.h * 4));
writeFileSync(new URL("../../card-demo/assets/fudi/whirl.png", import.meta.url), encodePNG(sheet.w, sheet.h, rgba));
