"""Eight relic cards. The crest matches the boss's actual ultimate."""
from pathlib import Path
from PIL import Image, ImageDraw

out = Path(__file__).resolve().parents[2] / "card-demo/assets/fudi"
sheet = Image.open(out / 'boss-ultimate.png').convert('RGBA')
atlas = Image.new("RGBA",(8*48,64))
for i, glow in enumerate(["#ff8652","#67ffa6","#56ddff","#ffcf63","#abacff","#ff9543","#57ffe6","#ff4b76"]):
    card = Image.new("RGBA",(48,64))
    d = ImageDraw.Draw(card)
    for j,c in enumerate(["#120f1d","#d08c42","#ffeba1","#592b34","#111528"]):
        d.rounded_rectangle((j,j,47-j,63-j), max(1,6-j),fill=c)
    for y in range(6,58,3):
        d.line((6,y,41,y),"#1e2337")
    for side in [0,1]:
        k = 1-2*side
        x = 3 if not side else 44
        d.line((x,8,x+k*4,4,x+k*10,4),"#fff2b3",2)
        d.line((x,53,x+k*4,59,x+k*12,59),"#f4bb60",2)
        d.line((x,17,x,43),glow)
        d.line((x+k*3,50,23,57),"#c58242")
    for y in [8,56]:
        d.polygon([(23,y-4),(29,y),(23,y+4),(17,y)],glow,"#ffeb99")
        d.point((23,y),"#ffffff")
    w, h = 120, 112
    art = sheet.crop((0,i*h,w,(i+1)*h))
    art = art.crop(art.getbbox())
    art.thumbnail((42,40),Image.Resampling.LANCZOS)
    card.alpha_composite(art,((48-art.width)//2,(63-art.height)//2))
    atlas.paste(card,(48*i,0))
atlas.save(out/"boss-cards.png")
