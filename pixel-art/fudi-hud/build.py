"""Pixel borders and ornaments for the Fudi outdoor HUD. Build with pixel-art-studio."""
from pathlib import Path
import sys
sys.path.insert(0, str(Path.home()/'.codex/skills/pixel-art-studio/scripts'))
from pixelstudio import Sprite

out = Path(__file__).resolve().parents[2] / 'card-demo/assets/fudi'
ink, dark, jade, sea, mist, leaf, gem = '#0b111c', '#11202a', '#183038', '#234348', '#30605b', '#51af95', '#9bffe1'
wood, umber, brown, brass, gold, ivory = '#362530', '#5b3831', '#915535', '#ba803c', '#efbc6b', '#ffe4a0'
a = Sprite(320, 88, palette=[ink,dark,jade,sea,mist,leaf,gem,wood,umber,brown,brass,gold,ivory])

def panel(x,y,w,h,lit=False):
    r=x+w-1
    b=y+h-1
    def bezel(inset,c,bevel):
        l,t=x+inset,y+inset
        u,v=r-inset,b-inset
        d=bevel
        a.polygon([(l+d,t),(u-d,t),(u,t+d),(u,v-d),(u-d,v),(l+d,v),(l,v-d),(l,t+d)],c)
    for i,c in enumerate([ink,brass if not lit else leaf,wood,sea if lit else jade]):
        bezel(i,c, max(4-i,1))
    a.line(x+5,y+1,r-5,y+1,gem if lit else gold)
    a.line(x+5,y+3,r-5,y+3,leaf if lit else mist)
    for j in range(y+5,b-3,4):
        a.line(x+3,j,r-3,j,sea if not lit else mist)
    for sign,px in [(1,x),(-1,r)]:
        for side,py in [(1,y),(-1,b)]:
            for n in range(3):
                a.line(px+sign*(n+1),py+side*4,px+sign*4,py+side*(n+1),[brown,ivory,brass][n])
            a.px(px+sign*4,py+side*4,gem)
            a.px(px+sign*6,py+side*2,brass)
            if w>90:
                a.line(px+sign*5,py+side*2,px+sign*11,py+side*2,brown)
                a.px(px+sign*6,py+side*2,ivory)

def cloud(x,y):
    for dx,dy,n in [(0,0,13),(4,-1,12),(7,-2,5),(-4,2,10)]:
        a.line(x+dx,y+dy,x+dx+n,y+dy,mist)

panel(0,0,159,45)
panel(162,0,154,35)
panel(162,36,154,18)
for x,y in [(129,8),(177,6),(290,9),(293,42)]:
    cloud(x,y)
for x,y in [(136,10),(142,14),(149,9),(209,29),(282,28),(293,24),(299,26),(305,21)]:
    a.polygon([(x-7, y+6), (x,y), (x+6,y+6)],mist)
    a.polygon([(x,y),(x+2,y+5),(x+6,y+6)],dark)
    a.line(x-3,y+2,x,y,leaf)
a.ellipse(126,6,131,11,gold)
a.line(8,16,150,16,wood)
a.line(9,17,149,17,mist)
for y,c,t in [(20,'#ee8362',ivory),(32,leaf,gem)]:
    a.rect(66,y-1,150,y+8,ink)
    a.rect(67,y,149,y+7,umber,False)
    for x in [65,151]:
        a.polygon([(x-2,y+3),(x,y+1),(x+2,y+3),(x,y+5)],gold)
        a.px(x,y+3,t)
for i in range(2):
    panel(i*70,47,68,25,bool(i))
    panel(142+i*30,56,28,28,bool(i))
    panel(204+i*29,56,27,19,bool(i))
    x,y=i*70+6,51
    # Winged boot, toe aimed to the right.
    a.polygon([(x+5,y+3),(x+13,y+3),(x+10,y+10),(x+15,y+12),(x+15,y+14),(x+6,y+14),(x+3,y+11)],ink)
    a.polygon([(x+6,y+4),(x+12,y+4),(x+9,y+10),(x+14,y+12),(x+6,y+12),(x+4,y+11)],brown)
    a.line(x+6,y+13,x+14,y+13,gold)
    a.line(x+5,y+3,x+13,y+3,ivory)
    for j in range(3):
        a.line(x+j,y+2+j*3,x+7,y+6+j*2,gem if i else gold)
        a.line(x+2+j,y+4+j*3,x+6,y+7+j*2,leaf if i else brass)
a.save_png(str(out/'jade-hud.png'))
