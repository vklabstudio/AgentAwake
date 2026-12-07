# Draws the AgentAwake icon: amber crescent moon + terminal prompt on a navy squircle.
from PIL import Image, ImageDraw, ImageFilter
import sys
S=4; W=1024*S
img=Image.new("RGBA",(W,W),(0,0,0,0))
m=100*S; r=185*S
grad=Image.new("RGBA",(W,W)); gd=ImageDraw.Draw(grad)
for y in range(W):
    t=y/W; gd.line([(0,y),(W,y)],fill=(int(38-24*t),int(30-20*t),int(78-52*t),255))
mask=Image.new("L",(W,W),0); ImageDraw.Draw(mask).rounded_rectangle([m,m,W-m,W-m],r,fill=255)
img.paste(grad,(0,0),mask)
AMBER=(242,140,64,255)
glow=Image.new("RGBA",(W,W),(0,0,0,0))
ImageDraw.Draw(glow).ellipse([270*S,300*S,690*S,720*S],fill=(242,140,64,110))
glow=glow.filter(ImageFilter.GaussianBlur(75*S))
img=Image.alpha_composite(img,Image.composite(glow,Image.new("RGBA",(W,W),(0,0,0,0)),mask))
moon=Image.new("L",(W,W),0); md=ImageDraw.Draw(moon)
md.ellipse([250*S,330*S,650*S,730*S],fill=255)
md.ellipse([360*S,260*S,740*S,640*S],fill=0)
img.paste(Image.new("RGBA",(W,W),AMBER),(0,0),moon)
# terminal prompt ">_" top-right
d=ImageDraw.Draw(img); lw=34*S; CREAM=(255,232,205,255)
pts=[(560*S,300*S),(630*S,355*S),(560*S,410*S)]
d.line(pts,fill=CREAM,width=lw,joint="curve")
for x,y in (pts[0],pts[2]): d.ellipse([x-lw/2,y-lw/2,x+lw/2,y+lw/2],fill=CREAM)
d.rounded_rectangle([660*S,393*S,770*S,427*S],17*S,fill=CREAM)
img.resize((1024,1024),Image.LANCZOS).save(sys.argv[1] if len(sys.argv)>1 else "icon_1024.png")
