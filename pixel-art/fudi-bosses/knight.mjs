// H01: draw the broken sun, torn standard, mantle and weapon at atlas resolution.
// forest.py consumes the output in memory. Only the finished atlas is loaded by Godot.
import { createFrame, painterFor, composite, hex } from "../../../pixelfx/src/core/index.js";
import { encodePNG } from "../../../pixelfx/tools/lib/png.mjs";

const [ink, dark, steel, edge, silver, bronze, gold, ivory, ox, wine, red, flame, fire, light] =
  ["100e1c","252137","49506e","97a3c3","e6e7e3","874126","eba74a","fff0ad",
   "330f27","73122c","bf1633","f63721","ff912c","fff2b0"].map(s => hex("#"+s));
const parts = {};
function draw(id, w, h, paint) {
  const f = createFrame(w,h);
  paint(painterFor(f));
  const rgba = new Uint8ClampedArray(w*h*4);
  composite(f,rgba);
  parts[id] = encodePNG(w,h,rgba).toString("base64");
}

function gem(p,x,y,r) {
  for (const [s,c] of [[1,ink],[.84,gold],[.63,ox],[.48,flame],[.28,light]]) {
    const a = r*s;
    p.poly([[x,y-a],[x+a*.69,y],[x,y+a],[x-a*.69,y]], c);
  }
  p.glow(x,y,r*1.2,flame,.7);
}

const tau = 2*Math.PI;
for (let frame=0; frame<6; frame++) {
  const t = frame*tau/6;
  draw("halo"+frame, 260,260, p => {
    // Sixteen independent, chipped sectors rotate by one sector per loop.
    p.place(130,130);
    p.circle(0,0,78,ink,.88);
    p.glowRing(0,0,76,35,flame,.43);
    p.ring(0,0,67,2,bronze);
    for (let i=0; i<16; i++) {
      const a = (i+frame/6)*tau/16;
      const r = 86+2*Math.sin(a*5);
      for (const [radius,w,c] of [[r+3,15,ink],[r,10,bronze],[r-1,8,dark],[r-3,1,gold],
                                    [r-8,2,fire],[r-10,1,light],[r+3,1,gold]]) {
        p.arc(0,0,radius,w,a+.02,a+.36,c);
      }
      p.place(130,130,false,a+.19);
      p.poly([[0,-r-21],[-6,-r],[0,-r+9],[6,-r]], ink);
      p.poly([[0,-r-17],[-4,-r],[0,-r+5],[4,-r]], bronze);
      p.tri(0,-r-17,0,-r+4,-3,-r,gold);
      p.line(0,-r-9,0,-r+11,ivory);
      p.glow(0,-r+3,12,fire,.78);
      p.place(130,130);
    }
    for (let i=0; i<43; i++) {
      const a = i*2.4+t*.12, r=90+27*((i*.73+frame/6)%1);
      const x = Math.cos(a)*r, y=Math.sin(a)*r;
      p.line(x,y,x-2,y+3,i%2?fire:gold);
      p.glow(x,y,6,flame,.72);
    }
  });

  draw("flag"+frame, 144,180, p => {
    p.place(126,48);
    // Shredded ends whip upward. The upper seam stays pinned to the spear.
    const cloth = [[0,2],[-24,3],[-45,-2],[-72,0],[-90,-8],[-105,-16],[-94,-1],[-112,-7],
      [-91,16],[-64,25],[-92,22],[-102,16],[-92,31],[-114,27],[-90,50],[-106,48],
      [-80,71],[-53,68],[-74,78],[-54,82],[-67,95],[-42,86],[-49,99],[-32,92],
      [-40,113],[-10,88],[-16,102],[0,87]];
    const wave = pts => pts.map(([x,y])=>[x+Math.sin(t+y*.05)*x*.04, y+Math.sin(t+x*.06)*x*.096]);
    p.poly(wave(cloth),ink);
    p.poly(wave(cloth.map(([x,y])=>[x*.95,y*.94+2])),wine);
    p.poly(wave([[-2,6],[-28,9],[-51,4],[-92,-3],[-73,17],[-43,23],[-71,23],[-50,33],
      [-29,29],[-39,56],[-17,45],[-26,82],[-2,67]]),red);
    p.poly(wave([[-34,85],[-24,61],[-46,71],[-43,53],[-84,42],[-69,51],[-85,49],[-65,65],[-36,63]]),ox);
    for(const j of [5,8]) p.polyline(wave([[-2,j],[-25,j+1],[-53,j-4],[-76,j-6],[-93,j-12]]),gold);
    p.ring(-26,36,15,3,bronze);
    p.arc(-26,36,15,2,1.1,5.8,ivory);
    p.poly([[-26,14],[-19,36],[-26,68],[-33,36]],gold);
    gem(p,-26,36,10);
    // Embers cling to the torn edges.
    for (const j of [5,7,9,11,13,14,15,18,21,24]) {
      const [[x,y]]=wave([cloth[j]]);
      const dy=10+6*Math.sin(t+j);
      p.tri(x+10,y+4,x-6,y-dy,x+3,y+1,flame);
      p.line(x+5,y+2,x-2,y-dy*.57,fire);
      p.glow(x+3,y,12,flame,.9);
      p.px(x-8,y-dy-4,light);
    }
  });

  draw("cape"+frame, 278,162, p => {
    p.place(140,6);
    for(const side of [-1,1]) {
      p.place(140,6,side>0);
      const s = Math.round(8*Math.sin(t+side));
      const tail = [[3,0],[-53,2],[-78,27],[-103,31+s],[-80,38],[-92,69],
        [-128,78+s],[-108,87],[-121,99],[-98,97],[-127,134+s],[-78,115],
        [-89,137+s],[-46,127],[-25,146],[9,131]];
      p.poly(tail,ink);
      p.poly(tail.map(([x,y])=>[x*.92,y*.94]),ox);
      p.poly([[-47,4],[-68,18],[-81,57],[-114,84+s],[-84,79],[-102,99],[-65,82],[-40,41]],wine);
      p.poly([[-61,18],[-94,34+s],[-68,31],[-78,57],[-69,48],[-54,37]],red);
      p.poly([[-41,38],[-78,101],[-109,124+s],[-68,108],[-76,121+s],[-51,101]],wine);
      p.polyline([[-58,87],[-79,107],[-97,115+s],[-82,103]],flame);
      p.polyline([[-69,75],[-96,87],[-87,87]],gold);
    }
  });
}

draw("shaft",44,222,p=>{
  p.place(22,0);
  for(const [w,c] of [[10,ink],[6,bronze],[3,dark]]) p.beam(0,39,0,213,w,c);
  p.line(-3,42,-3,211,gold);
  for(const y of [37,47,56,99,132,180,203]) {
    p.rect(-7,y,14,6,ink);
    p.rect(-6,y+1,12,3,bronze);
    p.line(-5,y+1,4,y+1,gold);
  }
  for (const side of [false,true]) {
    p.place(22,0,side);
    p.poly([[0,0],[-11,25],[-9,33],[-19,24],[-14,42],[0,53]],ink);
    p.poly([[0,4],[-8,25],[-3,38],[-16,30],[-10,42],[0,47]],gold);
    p.poly([[0,6],[-4,24],[0,31]],ivory);
    p.poly([[0,32],[-5,39],[0,46]],wine);
  }
  gem(p,0,31,12);
  gem(p,0,210,10);
});

draw("blade",102,226,p=>{
  // The edges are deliberately uneven. An unbroken hot seam runs down the fuller.
  for(const side of [false,true]) {
    p.place(51,0,side);
    p.poly([[1,2],[-23,39],[-22,68],[-18,71],[-23,76],[-23,112],[-29,105],
      [-28,124],[-19,146],[-5,166],[-4,204],[1,215]],ink);
    p.poly([[0,6],[-20,40],[-19,66],[-14,72],[-20,77],[-20,116],[-13,132],[-9,50]],side?steel:edge);
    p.polyline([[0,7],[-20,40],[-19,64]],side?edge:silver);
    p.polyline([[-19,78],[-19,115],[-13,128]],silver);
    p.poly([[0,13],[-13,44],[-13,123],[-6,131],[0,143]],dark);
    p.poly([[0,17],[-9,45],[-6,52],[-11,61],[-5,85],[-9,103],[-4,131],[0,136]],ox);
    p.poly([[1,18],[-4,49],[-2,65],[-6,81],[-2,114],[0,132]],red);
    p.poly([[0,48],[-3,66],[-1,78],[-8,91],[-2,87],[-3,110],[0,129]],fire);
    for(const y of [48,70,100,112]) p.polyline([[-12,y-8],[-7,y],[-12,y+4]],gold);
    p.poly([[0,131],[-16,122],[-26,110],[-43,104],[-34,127],[-50,154],[-29,142],
      [-23,150],[-26,168],[-12,156],[0,164]],ink);
    p.poly([[0,134],[-19,126],[-24,114],[-38,109],[-28,129],[-44,148],
      [-25,137],[-15,148],[-21,159],[0,148]],bronze);
    p.poly([[-4,140],[-21,127],[-35,112],[-25,130],[-39,144],[-24,136]],gold);
    p.polyline([[-41,146],[-25,131],[-35,113]],ivory);
    p.poly([[-3,138],[-15,108],[-13,129],[-6,146]],gold);
    p.rect(-4,158,5,51,bronze);
    p.line(-4,159,-4,207,gold);
  }
  gem(p,0,141,21);
  gem(p,0,207,16);
  p.glowLine(0,26,0,134,15,flame,.46);
  p.line(0,26,0,127,light);
});

draw("eyes",74,66,p=>{
  p.place(37,34);
  p.glowLine(-9,-2,11,1,9,flame,.95);
  p.line(-10,-3,4,2,fire);
  p.line(-7,-2,3,1,light);
  p.line(8,1,13,-2,light);
  p.glowLine(2,0,34,-2,4,flame,.64);
});
process.stdout.write(JSON.stringify(parts));
