import sys,os
sys.path.insert(0,sys.argv[1]); outdir=sys.argv[2]
from PIL import Image, ImageDraw
SS=8
def dpad(lit, n=64, litcol=(255,210,0,255)):
    W=n*SS; im=Image.new('RGBA',(W,W),(0,0,0,0)); d=ImageDraw.Draw(im)
    c=W/2; arm=W*0.40; half=W*0.13; gap=W*0.05; tip=W*0.10
    # each button: rectangle from tip-point near centre out to arm length
    def poly(dirn):
        # build for "up", then rotate
        pts=[(-half,-arm),(half,-arm),(half,-(gap+tip)),(0,-gap),(-half,-(gap+tip))]
        rot={'up':lambda x,y:(x,y),'down':lambda x,y:(-x,-y),'left':lambda x,y:(y,-x),'right':lambda x,y:(-y,x)}[dirn]
        return [(c+rot(x,y)[0], c+rot(x,y)[1]) for x,y in pts]
    for dirn in ('up','down','left','right'):
        on=dirn in lit
        d.polygon(poly(dirn), fill=litcol if on else (62,62,70,255), outline=(0,0,0,255))
        # outline thickness
        d.line(poly(dirn)+[poly(dirn)[0]], fill=(10,10,14,255), width=int(W*0.025), joint='curve')
        # small arrow glyph on the button
        pts=poly(dirn); cx=sum(p[0] for p in pts)/5; cy=sum(p[1] for p in pts)/5
        g=W*0.055
        tri={'up':[(cx,cy-g),(cx+g,cy+g*0.7),(cx-g,cy+g*0.7)],'down':[(cx,cy+g),(cx+g,cy-g*0.7),(cx-g,cy-g*0.7)],
             'left':[(cx-g,cy),(cx+g*0.7,cy-g),(cx+g*0.7,cy+g)],'right':[(cx+g,cy),(cx-g*0.7,cy-g),(cx-g*0.7,cy+g)]}[dirn]
        d.polygon(tri, fill=(20,20,24,255) if on else (150,150,160,255))
    return im.resize((n,n),Image.LANCZOS)
os.makedirs(outdir,exist_ok=True)
T={'arrow_up':dpad({'up'}),'arrow_down':dpad({'down'}),'arrow_left':dpad({'left'}),'arrow_right':dpad({'right'})}
blue=(40,150,255,255)
T['skin_dpad']=dpad(set(),64,blue); T['skin_dpad_h']=dpad({'left','right'},64,blue)
T['skin_dpad_omni']=dpad({'up','down','left','right'},64,blue); T['skin_dpad_v']=dpad({'up','down'},64,blue)
for k,v in T.items(): v.save(os.path.join(outdir,k+'.png'))
sheet=Image.new('RGBA',(110*8,110),(90,90,110,255))
for i,v in enumerate(T.values()): sheet.alpha_composite(v.resize((96,96),Image.NEAREST),(i*110+7,7))
sheet.save(os.path.join(outdir,'..','dpad_sheet.png'))
