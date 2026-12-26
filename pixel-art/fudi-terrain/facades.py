"""Bake each facade's height gradients and roof/window flags for directional sunlight."""
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[2] / "card-demo/assets/fudi"
# Front eaves measured at equal 5% intervals from left to right.
EAVES = {
    "grove": [52,59,57,55,53,56,58,60,58,55,53,55,58,60,58,56,53,55,57,59,52],
    "post": [14,14,17,20,18,36,39,37,37,31,30,37,37,37,39,35,19,18,15,14,14],
    "quarry": [52,52,54,56,59,61,45,45,43,40,33,38,44,47,48,60,59,56,55,52,50],
    "ruins": [50,49,46,43,53,57,59,59,57,53,51,53,57,59,59,57,53,43,46,49,50],
    "refuge": [36,39,40,42,44,42,39,39,36,32,27,32,36,39,39,42,44,42,40,39,36],
    "wetland": [34,38,39,41,36,35,36,37,36,34,30,34,36,37,36,35,36,41,39,38,34],
    "causeway": [15,19,20,20,19,17,31,29,30,29,27,29,30,29,31,17,19,20,20,19,15],
    "kilnwood": [57,54,52,50,46,47,48,41,40,39,36,39,40,41,48,47,46,50,52,54,57],
    "archive": [53,55,57,60,58,53,54,42,40,39,39,39,40,42,54,53,58,60,57,55,53],
    "snowridge": [55,59,57,51,58,60,59,57,57,51,49,51,57,57,59,60,58,51,57,59,55],
}
W, H = 480, 336
y,x = np.indices((H,W)) / np.array([H,W])[:,None,None]


def bake(name):
    art = Image.open(ROOT / "fine" / "buildings" / (name + ".png")).convert("RGBA")
    art = art.resize((W,H), Image.Resampling.LANCZOS)
    r,g,b,a = np.array(art).astype(float).transpose(2,0,1)
    eave = np.interp(x,np.linspace(0,1,21),EAVES[name]) * .01
    roof = y < eave
    window = ((r>203)&(g>96)&(r>b*1.65)) | ((b>180)&(g>146)&(b>r*1.4))
    # Shallow tile relief on the roof, recessed eaves and deeper lintels below.
    grey = art.convert("L")
    height = np.asarray(grey.filter(ImageFilter.GaussianBlur(1)),float) * .018
    height += np.asarray(grey.filter(ImageFilter.GaussianBlur(6)),float) * .022
    height -= 3.0 * np.exp(-((y-eave-.012)/.019)**2)
    dy,dx = np.gradient(height)
    dx += (.5-x)*.67
    dy += np.where(roof,.56,-.23)
    norm = np.sqrt(1+dx*dx+dy*dy)
    data = np.dstack((128-dx/norm*127,128-dy/norm*127,roof*170+window*85))
    data[a<20] = [128,128,0]
    return Image.fromarray(data.astype(np.uint8))


if __name__ == "__main__":
    sheet = Image.new("RGB",(5*W,2*H))
    for i,name in enumerate(EAVES):
        sheet.paste(bake(name),(i%5*W,i//5*H))
    sheet.save(ROOT/"terrain/facades.png",optimize=True)
