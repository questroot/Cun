import { writeFileSync } from "node:fs";
import { resolve } from "node:path";
import { pathToFileURL } from "node:url";

if (process.argv.length !== 3) {
  throw new Error("Usage: node pixel-art/fudi-world/pickup-star.mjs <pixelfx checkout>");
}
const load = path => import(pathToFileURL(resolve(process.argv[2], path)));
const { createFrame, painterFor, composite, hex, sparkle, TAU } = await load("src/core/index.js");
const { encodePNG } = await load("tools/lib/png.mjs");
const size = 112, count = 20;
const frame = createFrame(size * count, size);
const p = painterFor(frame);
const [ink, bronze, amber, lemon, ivory] = ["#401e42", "#c06336", "#ffad38", "#ffe477", "#fffddd"].map(hex);
const shards = ["#fff8bb", "#ffb13f", "#64ffe4", "#87ceff", "#bf8dff", "#ff8eb5"].map(hex);

// A four-point golden compass with a white centre and separate diagonal ticks.
function star(x, y, r) {
  for (let i = -r; i <= r; i++) {
    const edge = Math.abs(i) / r;
    const w = Math.floor((1 - Math.sqrt(edge)) ** 2 * r);
    p.rect(x - w - 1, y + i, w * 2 + 3, 1, ink);
    p.rect(x - w, y + i, w * 2 + 1, 1, i > 0 ? bronze : lemon);
    if (w > 0) p.rect(x - w + 1, y + i, w * 2 - 1, 1, amber);
    if (w >= 2) p.rect(x - w + 1, y + i, w, 1, lemon);
  }
  sparkle(p, x, y, r * 0.66, ivory, lemon, 0.37);
  p.glow(x, y, r * 2.4, amber, 0.32);
  for (const side of [-1, 1]) for (const up of [-1, 1]) {
    for (let d = 3; d < r * 0.65; d++) p.dot(x + side * d, y + up * d, d % 6 === 0 ? ivory : amber);
  }
}

// Four looping flight frames followed by a single sixteen-frame burst.
for (let f = 0; f < count; f++) {
  const x = size * f + size / 2, y = size / 2;
  if (f < 4) {
    star(x, y, [6, 7, 8, 7][f]);
    continue;
  }
  const t = (f - 4) / 16;
  if (t < 0.4) {
    const fade = 1 - t / 0.4;
    const radius = 4 + 25 * (1 - fade ** 3);
    p.ring(x, y, radius, 1, lemon, fade);
    p.glowRing(x, y, radius, 3, amber, 0.36 * fade);
  }
  for (let i = 0; i < 36; i++) {
    const angle = i * TAU / 36 + 0.11 * Math.cos(i * 14);
    const u = t / (0.69 + 0.31 * (i % 5) / 4);
    if (u >= 1) continue;
    const r = (33 + 18 * (i % 6) / 5) * (1 - (1 - u) ** 3);
    const px = Math.round(x + r * Math.cos(angle));
    const py = Math.round(y + 0.72 * r * Math.sin(angle) - 22 * u + 35 * u * u);
    const color = shards[(i + Math.floor(i / 6)) % 6];
    if (i % 4 === 0) {
      sparkle(p, px, py, 3 * (1 - u), ivory, color, 0.24);
    } else {
      const w = Math.round((2 + 1.35 * Math.sin(u * 11 + i)) * (1 - u));
      p.rect(px - 1, py - 1, w + 1, 2, ink, (1 - u) * 0.8);
      p.rect(px - 1, py - 2, w + 1, 2, color, Math.min(1, 2 - 2 * u));
      p.glow(px, py, 5, color, 0.34 * (1 - u));
    }
  }
  if (t < 0.5) star(x, y, [11, 16, 15, 12, 11, 8, 6, 3][f - 4]);
}
const rgba = composite(frame, new Uint8ClampedArray(size * count * size * 4));
const target = new URL("../../card-demo/assets/effects/fudi-pixelfx/pickup-star.png", import.meta.url);
writeFileSync(target, encodePNG(size * count, size, rgba));
