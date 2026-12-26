// node pixel-art/combat-weather/ink-vortex.mjs ../pixelfx
import { writeFileSync } from "node:fs";
import { resolve } from "node:path";
import { pathToFileURL } from "node:url";

const root = pathToFileURL(resolve(process.argv[2]) + "/");
const { createFrame, Painter, composite, hex, rand, smooth, TAU } = await import(new URL("src/core/index.js", root));
const { encodePNG } = await import(new URL("tools/lib/png.mjs", root));
const [ink, plum, wine, red, fire, gold, sun] =
  ["#110d1b","#30152e","#72142f","#e73543","#ff6a33","#ffbd5e","#fff5d3"].map(hex);
const { sin, cos } = Math;
const sheet = createFrame(192 * 20, 156 * 2);

// Each wisp has its own crest, a trailing double tail and one bright eye.
function gather(back, front, t) {
  const swell = smooth(-.04, .33, t), pull = smooth(.41, .84, t);
  const spin = TAU * (t + t*t*.48);
  for (let i = 0; i < 24; i++) {
    const seed = i * 2.40;
    const retract = smooth(.38 + rand(i,1)*.15, .85, t);
    const size = (.78 + rand(i,3)*.5) * smooth(0, .13, t) * (1-smooth(.58,.84,t));
    const angle = seed + spin * (.86 + .22 * rand(i,4));
    const r = (10 + (32 + 26*rand(i,2)) * swell) * (1-retract);
    const layer = sin(angle) > 0 ? front : back;
    const height = -6 - 21 * swell - 17 * sin(seed + 3*t);
    for (let j = 36; j >= 0; j--) {
      const u = j / 36, a = angle - u * .48;
      const radius = r + sin(seed + 9*u - spin) * u * 5;
      const x = radius * cos(a), y = height * (1-retract) + radius * .41 * sin(a) - 73*retract + 1.8*sin(10*u+seed);
      const w = size * ((1-u)*3.2 + sin(14*u+seed)*.42);
      if (w < .18) continue;
      layer.disc(x, y, w, ink,1);
      layer.blend(x, y-w+.4, j < 7 ? fire : red, .95);
      layer.blend(x, y+1, plum, .9);
      if (j === 0) {
        const side = sin(a) > 0 ? 1 : -1;
        layer.line(x, y-1, x + 2*side, y-2, gold, size);
        for (let n = 0; n < 2; n++) {
          layer.line(x + side*n*2, y-2, x + side*(5-n)*size, y-6*size+n, ink, size);
          layer.blend(x+side*(5-n)*size, y-6*size+n, fire, size);
        }
        layer.glow(x,y,5,red,.64);
      }
    }
  }
  // Chipped rotating seal below the caster, three spirals tightening overhead.
  for (let i = 0; i < 12; i++) {
    for (let j = 0; j < 30; j++) {
      const a = i * TAU / 12 + j * .014 - spin * .25;
      const r = (14 + 35*swell) * (1-.35*pull) - (j < 4 ? j*1.7 : 0);
      const x = r*cos(a), y = .4*r*sin(a);
      const alpha = swell*(1-smooth(.78,1,t));
      back.disc(x,y,1.25,ink,alpha); back.blend(x,y-1,j < 4 ? gold : red,alpha);
    }
  }
  const k = smooth(.44,.87,t), R = 17*k;
  if (!R) return;
  const cy = -49 - 24*pull;
  front.glow(0,cy,40*k,red,.49);
  for (let i = 0; i < 9; i++) {
    const a = i*TAU/9;
    for (let j = 36; j >= 0; j--) {
      const u = j/36, v = a-1.47*u;
      const x = k*((18+5*u)*cos(v)+u*8*sin(i+u*4+spin));
      const y = cy+k*((18+4*u)*sin(v)-u*(16+8*sin(i+spin*2)));
      front.disc(x,y,(1-u)*5*k,plum,1);
      front.blend(x,y-2,i%3 ? red : fire,k);
      if (j>28) front.blend(x*1.24,y-3-j%3,gold,k);
    }
  }
  front.disc(0,cy,R+1,red,1); front.disc(0,cy,R,ink,1);
  for (let i = 0; i < 3; i++) {
    for (let j = 79; j >= 0; j--) {
      const u = j/80, angle = i * TAU / 3 + spin*1.9 - u*2.4;
      const x = R*u*cos(angle), y = cy+R*u*sin(angle);
      front.disc(x,y,k*(1+3.3*u),wine,1);
      front.disc(x,y,k*(.8+1.1*u),fire,1);
      front.disc(x+.9,y-.5,k*.96,u < .46 ? gold : sun,k);
      if (j%6 === 0) front.glow(x,y,6,gold,.093*k);
    }
  }
  front.disc(0,cy,k*3,ink,1);
  front.line(-1,cy,2,cy-1,sun,k);
}
for (let f = 0; f < 20; f++) {
  const layer = y => new Painter(sheet).place(192*f+96,120+y);
  gather(layer(0),layer(156), (f+.5)/20);
}
const rgba = composite(sheet,new Uint8ClampedArray(sheet.w*sheet.h*4));
writeFileSync(new URL("../../card-demo/assets/fudi/ink-vortex.png",import.meta.url),encodePNG(sheet.w,sheet.h,rgba));
