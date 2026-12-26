// node pixel-art/combat-weather/blood.mjs <pixelfx checkout>
import { writeFileSync } from "node:fs";
import { resolve } from "node:path";
import { pathToFileURL } from "node:url";

const root = pathToFileURL(resolve(process.argv[2]) + "/");
const { createFrame, painterFor, composite, hex } = await import(new URL("src/core/index.js", root));
const { encodePNG } = await import(new URL("tools/lib/png.mjs", root));
const [rim, stain, dark, red, lit, glint] = ["#490f21", "#99162a", "#c71d30", "#f6273d", "#ff5045", "#ffac6b"].map(hex);

// Forward, sideways, flight in frames, radius. Stagger the drops so the jet breaks apart.
const drops = [
  [23, -17, 8, 1.0], [17, 12, 6, 1.0], [33, 10, 7, 1.3], [8, 19, 7, 0.8],
  [34, -6, 9, 1.0], [14, -18, 9, 0.9], [16, -6, 6, 1.4], [26, 1, 8, 1.8],
  [27, -10, 9, 1.55], [21, 15, 7, 1.3],
];
const heavyDrops = [
  ...drops,
  [31, -23, 9, 1.25], [13, 26, 7, 1.0], [16, -24, 8, 1.1],
  [41, 7, 9, 1.4], [36, 17, 8, 1.1], [39, -12, 8, 1.6],
];
function spray(p, frame, angle, pattern) {
  const cs = Math.cos(angle), sn = Math.sin(angle);
  for (const [forward, side, land, size] of pattern) {
    const x = cs * forward - sn * side, y = (sn * forward + cs * side) * .65;
    if (frame >= land) {
      const wet = frame === land;
      p.ellipse(x, y, size * (wet ? 1.3 : 1.9), size * .83, d => d > .7 ? rim : wet ? red : stain);
      if (size > 1.3) {
        p.line(x - 1, y - 1, x, y - 1, wet ? lit : dark);
        if (frame === land + 1) p.px(x + 3, y - 3, red);
      }
      continue;
    }
    const loc = f => {
      const u = f / land, d = 1 - (1 - u) ** 2.6;
      return [x * d, y * d - (1 - u) * (16 + .68 * land * land * u)];
    };
    if (!frame && forward < 24) continue;
    const [hx, hy] = loc(frame + (forward > 24 ? .91 : .24));
    const [tx, ty] = loc(Math.max(0, frame + (frame > 4 ? .22 : -.64)));
    p.beam(tx, ty, hx, hy, 2.2 * size, (u, v) => v > .75 ? rim : u > .4 ? red : dark,
      (u, v) => v < .35 + u * .65 ? 1 : 0);
    p.line(tx, ty, hx, hy, dark);
    p.circle(hx, hy, size, d => d > .72 ? dark : lit);
    p.px(hx - .5, hy - .5, size > 1.3 ? glint : red);
  }
}

// Up through down, mirrored horizontally by the game to cover all eight facings.
const sheet = createFrame(96 * 12, 96 * 10);
const painter = painterFor(sheet);
for (let row = 0; row < 10; row++)
  for (let f = 0; f < 12; f++) {
    painter.place(96 * f + 48, 96 * row + 58);
    spray(painter, f, (row % 5 - 2) * Math.PI / 4, row < 5 ? drops : heavyDrops);
  }
const rgba = composite(sheet, new Uint8ClampedArray(sheet.w * sheet.h * 4));
const path = new URL("../../card-demo/assets/fudi/blood.png", import.meta.url);
writeFileSync(path, encodePNG(sheet.w, sheet.h, rgba));
