import sys,os,math
sys.path.insert(0,sys.argv[1]); outdir=sys.argv[2]
from PIL import Image, ImageDraw, ImageFont, ImageFilter
os.makedirs(outdir,exist_ok=True)
FB='C:/Windows/Fonts/arialbd.ttf'
SS=8
def canvas(n): return Image.new('RGBA',(n*SS,n*SS),(0,0,0,0))
def fin(im,n): return im.resize((n,n),Image.LANCZOS)
def face(sym,col,n=32):
    im=canvas(n); d=ImageDraw.Draw(im); W=n*SS
    m=W*0.04
    d.ellipse([m,m,W-m,W-m],fill=(20,20,24,255),outline=(150,150,160,255),width=int(W*0.05))
    d.ellipse([W*0.12,W*0.1,W*0.88,W*0.55],fill=(255,255,255,28))
    c=W/2; r=W*0.23; lw=int(W*0.085)
    if sym=='cross':
        for a in (45,135):
            dx=r*math.cos(math.radians(a)); dy=r*math.sin(math.radians(a))
            d.line([c-dx,c-dy,c+dx,c+dy],fill=col,width=lw)
    elif sym=='circle':
        d.ellipse([c-r,c-r,c+r,c+r],outline=col,width=lw)
    elif sym=='square':
        rr=r*0.85; d.rectangle([c-rr,c-rr,c+rr,c+rr],outline=col,width=lw)
    elif sym=='triangle':
        pts=[(c,c-r*1.05),(c+r*1.05,c+r*0.75),(c-r*1.05,c+r*0.75)]
        d.line(pts+[pts[0]],fill=col,width=lw,joint='curve')
    return fin(im,n)
def outlined_text(d,xy,txt,font,fill=(255,255,255,255),ow=6):
    d.text(xy,txt,font=font,fill=fill,anchor='mm',stroke_width=ow,stroke_fill=(0,0,0,255))
def shoulder(label,trigger,n=64):
    im=canvas(n); d=ImageDraw.Draw(im); W=n*SS
    if trigger:
        d.rounded_rectangle([W*0.2,W*0.12,W*0.8,W*0.88],radius=W*0.22,fill=(200,200,210,255),outline=(60,60,70,255),width=int(W*0.04))
        d.rounded_rectangle([W*0.26,W*0.16,W*0.74,W*0.42],radius=W*0.16,fill=(240,240,245,255))
    else:
        d.rounded_rectangle([W*0.06,W*0.26,W*0.94,W*0.74],radius=W*0.24,fill=(200,200,210,255),outline=(60,60,70,255),width=int(W*0.04))
        d.rounded_rectangle([W*0.12,W*0.29,W*0.88,W*0.45],radius=W*0.12,fill=(240,240,245,255))
    f=ImageFont.truetype(FB,int(W*0.36))
    outlined_text(d,(W/2,W/2),label,f,ow=int(W*0.035))
    return fin(im,n)
def stick(label,press,n=32):
    im=canvas(n); d=ImageDraw.Draw(im); W=n*SS
    if press:
        d.ellipse([W*0.1,W*0.38,W*0.9,W*0.95],fill=(70,70,78,255),outline=(150,150,160,255),width=int(W*0.04))
        d.polygon([(W*0.5,W*0.36),(W*0.32,W*0.12),(W*0.68,W*0.12)],fill=(255,210,0,255),outline=(0,0,0,255))
        f=ImageFont.truetype(FB,int(W*0.34)); outlined_text(d,(W/2,W*0.68),label,f,ow=int(W*0.04))
    else:
        d.ellipse([W*0.05,W*0.05,W*0.95,W*0.95],fill=(70,70,78,255),outline=(150,150,160,255),width=int(W*0.05))
        d.ellipse([W*0.2,W*0.2,W*0.8,W*0.8],outline=(110,110,120,255),width=int(W*0.04))
        f=ImageFont.truetype(FB,int(W*0.5)); outlined_text(d,(W/2,W/2),label,f,ow=int(W*0.04))
    return fin(im,n)
def pill(label,n=32):
    im=canvas(n); d=ImageDraw.Draw(im); W=n*SS
    d.rounded_rectangle([W*0.3,W*0.1,W*0.7,W*0.55],radius=W*0.12,fill=(70,70,78,255),outline=(170,170,180,255),width=int(W*0.04))
    f=ImageFont.truetype(FB,int(W*0.2)); outlined_text(d,(W/2,W*0.78),label,f,ow=int(W*0.025))
    return fin(im,n)
T={
 'HUD_buttonCross':face('cross',(124,178,232,255)),
 'HUD_buttonCircle':face('circle',(255,102,102,255)),
 'HUD_buttonSquare':face('square',(232,150,210,255)),
 'HUD_buttonTriangle':face('triangle',(64,226,160,255)),
 'Button_L1':shoulder('L1',False),'Button_R1':shoulder('R1',False),
 'Button_L2':shoulder('L2',True),'Button_R2':shoulder('R2',True),
 'Analog_L':stick('L',False),'Analog_R':stick('R',False),
 'Analog_L3':stick('L3',True),'Analog_R3':stick('R3',True),
 'Button_Select':pill('SHARE'),'Button_start':pill('OPTIONS'),
}
for k,v in T.items(): v.save(os.path.join(outdir,k+'.png'))
# preview
cell=110; sheet=Image.new('RGBA',(cell*7,cell*2),(90,90,110,255))
for i,(k,v) in enumerate(T.items()):
    sheet.alpha_composite(v.resize((96,96),Image.NEAREST),((i%7)*cell+7,(i//7)*cell+7))
sheet.save(os.path.join(outdir,'..','ps_sheet.png'))
