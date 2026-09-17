"""Generate the original seed app icon and two quiet, optional sound cues."""
from pathlib import Path
import json
import math
import struct
import wave
from PIL import Image, ImageDraw

root = Path(__file__).resolve().parents[1]
assets = root / "HabitBotany/Assets.xcassets"
assets.mkdir(parents=True, exist_ok=True)
info = {"author": "xcode", "version": 1}
(assets / "Contents.json").write_text(json.dumps({"info": info}))
for name, rgb in [("AccentColor", (0.322, 0.400, 0.294)), ("LaunchBackground", (0.957, 0.941, 0.894))]:
    folder = assets / (name + ".colorset")
    folder.mkdir(exist_ok=True)
    (folder / "Contents.json").write_text(json.dumps({"info": info, "colors": [{"idiom": "universal", "color": {"color-space": "srgb", "components": dict(zip(["red", "green", "blue", "alpha"], [str(x) for x in (*rgb, 1)]))}}]}, indent=2))
icon_dir = assets / "AppIcon.appiconset"
icon_dir.mkdir(exist_ok=True)
image = Image.new("RGB", (1024, 1024), "#F0EBDC")
d = ImageDraw.Draw(image)
d.ellipse((166, 166, 858, 858), fill="#DFE3CE", outline="#C9D0B8", width=4)
d.ellipse((267, 664, 757, 770), fill="#9F7F5E")
d.ellipse((287, 665, 737, 743), fill="#B6946C")
d.line([(512, 700), (508, 599), (500, 497), (515, 389)], fill="#65734A", width=21)
def leaf(base, tip, width, color):
    x,y=base; tx,ty=tip; dx,dy=tx-x,ty-y
    length=math.hypot(dx,dy); nx,ny=-dy/length,dx/length
    points=[]
    for side in [1,-1]:
        sequence=range(41) if side==1 else range(40,-1,-1)
        for i in sequence:
            t=i/40; w=math.sin(math.pi*t)*width*(1.0 if side==1 else 0.72)
            points.append((x+dx*t+nx*w*side, y+dy*t+ny*w*side))
    d.polygon(points, fill=color)
    d.line([base,tip], fill="#B7C39C", width=4)
leaf((509,596),(293,375),67,"#7E9264")
leaf((505,543),(712,303),72,"#5F7B50")
leaf((513,429),(466,258),40,"#96A473")
d.ellipse((752,250,773,271),fill="#C9AD69")
image.save(icon_dir / "AppIcon.png")
(icon_dir / "Contents.json").write_text(json.dumps({"info": info, "images": [{"filename": "AppIcon.png", "idiom": "universal", "platform": "ios", "size": "1024x1024"}]}, indent=2))
resources=root / "HabitBotany/Resources"
resources.mkdir(exist_ok=True)
rate=44100
for name,duration in [("water",0.38),("growth",0.95)]:
    frames=[]
    for n in range(int(rate*duration)):
        t=n/rate
        if name=="water":
            signal=math.sin(2*math.pi*(720*t+520*t*t))*math.exp(-12*t)
        else:
            signal=sum(math.sin(2*math.pi*f*t)*math.exp(-4*t) for f in (523.25,659.25,783.99))/3
        signal*=min(1,t/0.012)*0.23
        frames.append(struct.pack("<h",int(signal*32767)))
    with wave.open(str(resources/(name+".wav")),"wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(rate); w.writeframes(b"".join(frames))
print("Generated 1024px opaque app icon, color assets, and ambient water/growth cues.")
