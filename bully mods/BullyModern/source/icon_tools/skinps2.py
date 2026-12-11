import sys,os,struct
sys.path.insert(0,sys.argv[1]); sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from PIL import Image
from packps_lib import block
src,dst,pngdir=sys.argv[2],sys.argv[3],sys.argv[4]
raw=bytearray(open(src,'rb').read())
h,w=struct.unpack_from('<II',raw,12); mips=struct.unpack_from('<I',raw,28)[0]
im=Image.open(src).convert('RGBA')
cells=[('HUD_buttonCross',(0,64,49,49)),('HUD_buttonCircle',(64,64,49,49)),('HUD_buttonSquare',(0,128,49,49)),('HUD_buttonTriangle',(64,128,49,49)),
 ('Button_Select',(128,64,64,64)),('Button_L1',(192,64,64,64)),('Button_L2',(256,64,64,64)),('Button_R1',(320,64,64,64)),('Button_R2',(384,64,64,64)),('Button_start',(448,64,64,64)),
 ('skin_dpad',(384,128,64,64)),('skin_dpad_h',(448,128,64,64)),('skin_dpad_omni',(0,192,64,64)),('skin_dpad_v',(64,192,64,64))]
for name,(x,y,cw,ch) in cells:
    ic=Image.open(os.path.join(pngdir,name+'.png')).convert('RGBA').resize((cw,ch),Image.LANCZOS)
    im.paste((0,0,0,0),(x,y,x+cw,y+ch)); im.alpha_composite(ic,(x,y))
off=128; size=w; changed=0
for lvl in range(mips):
    bw=max(1,(size+3)//4); lvl_im=im.resize((size,size),Image.LANCZOS) if size!=w else im
    scale=size/w
    px=lvl_im.load()
    for by in range(bw):
        for bx in range(bw):
            x0,y0=bx*4/scale,by*4/scale; x1,y1=(bx*4+4)/scale,(by*4+4)/scale
            hit=any(x0<cx+cw and x1>cx and y0<cy+ch and y1>cy for _,(cx,cy,cw,ch) in cells)
            if hit:
                if size>=4: pix=[px[bx*4+i,by*4+j] for j in range(4) for i in range(4)]
                else:
                    t=lvl_im.resize((4,4),Image.LANCZOS).load(); pix=[t[i,j] for j in range(4) for i in range(4)]
                o=off+(by*bw+bx)*16
                raw[o:o+16]=block(pix); changed+=1
    off+=bw*bw*16; size=max(1,size//2)
assert off==len(raw),(off,len(raw))
open(dst,'wb').write(raw); print('blocks changed',changed)
bg=Image.new('RGBA',(512,320),(90,90,110,255)); bg.alpha_composite(Image.open(dst).convert('RGBA').crop((0,0,512,320))); bg.save(os.path.join(os.path.dirname(dst),'uiskin_ps2.png'))
