import json,sys,subprocess
from pathlib import Path
from PIL import Image, ImageDraw
platform=sys.argv[1]
subprocess.run(['ruby','scripts/configure_apple.rb',platform],check=True)
d=Path(platform)/'Runner/Assets.xcassets/AppIcon.appiconset'
base=Image.new('RGB',(1024,1024),'#111c2e')
draw=ImageDraw.Draw(base)
for y in range(1024):
    t=1-y/1024
    draw.line((0,y,1024,y),fill=(16+int(20*t),28+int(40*t),46+int(55*t)))
for y in (224,448,672):
    draw.rounded_rectangle((184,y,840,y+160),radius=50,fill='#eaf5ff')
    draw.rounded_rectangle((214,y+30,810,y+130),radius=23,fill='#112437')
    draw.ellipse((253,y+53,307,y+107),fill='#3ce4ad')
    draw.rounded_rectangle((400,y+62,745,y+98),radius=18,fill='#56bbff')
if platform=='macos':
    mask=Image.new('L',base.size)
    ImageDraw.Draw(mask).rounded_rectangle((70,70,954,954),radius=199,fill=255)
    base.putalpha(mask)
for item in json.loads((d/'Contents.json').read_text())['images']:
    size=round(float(item['size'].split('x')[0])*int(item['scale'][0]))
    base.resize((size,size),Image.Resampling.LANCZOS).save(d/item['filename'])
if platform=='ios':
    for p in Path('ios/Runner/Assets.xcassets/LaunchImage.imageset').glob('*.png'):
        n=3 if '@3x' in p.name else 2 if '@2x' in p.name else 1
        base.resize((84*n,84*n),Image.Resampling.LANCZOS).save(p)
