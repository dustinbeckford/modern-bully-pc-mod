import struct,sys,os
sys.path.insert(0,os.path.dirname(__file__))
from nifparse import parse
FMT={0:'RGB',1:'RGBA',4:'DXT1',5:'DXT3',6:'DXT5'}
def read_pixeldata(d,o):
    st=o
    fmt,=struct.unpack_from('<I',d,o); o+=4
    bpp=d[o]; o+=1
    o+=4+4  # hint, extra
    o+=1    # flags
    o+=4    # tiling
    o+=1    # sRGB (20.3.0.4+)
    chans=[]
    for i in range(4):
        t,c=struct.unpack_from('<II',d,o); b=d[o+8]; s=d[o+9]; chans.append((t,c,b,s)); o+=10
    pal,nmip,bypp=struct.unpack_from('<iII',d,o); o+=12
    mips=[]
    for i in range(nmip):
        mips.append(struct.unpack_from('<III',d,o)); o+=12
    npix,nfaces=struct.unpack_from('<II',d,o); o+=8
    return dict(fmt=fmt,bpp=bpp,chans=chans,nmip=nmip,bypp=bypp,mips=mips,npix=npix,nfaces=nfaces,pix_off=o,hdr=o-st)
def textures(path):
    n=parse(path); d=n['data']; S=n['strings']; B=n['blocks']
    out=[]
    for i,(t,o,sz) in enumerate(B):
        if t!='NiSourceTexture': continue
        # name int, nextra, extras..., controller, useext byte, filename str idx, pixeldata ref
        p=o; p+=4; ne,=struct.unpack_from('<I',d,p); p+=4+4*ne; p+=4
        useext=d[p]; p+=1
        fn,=struct.unpack_from('<i',d,p); p+=4
        pref,=struct.unpack_from('<i',d,p)
        pd=read_pixeldata(d,B[pref][1])
        pd['block']=pref; pd['block_off']=B[pref][1]; pd['block_size']=B[pref][2]
        out.append((S[fn] if 0<=fn<len(S) else None, pd))
    return n,out
def to_dds(d,pd):
    w,h,_=pd['mips'][0]; fmt=FMT.get(pd['fmt'])
    raw=d[pd['pix_off']:pd['pix_off']+pd['npix']]
    flags=0x1|0x2|0x4|0x1000|0x20000
    if fmt in('DXT1','DXT3','DXT5'):
        pf=struct.pack('<II4sIIIII',32,0x4,fmt.encode(),0,0,0,0,0)
        lin=len(raw)
    else:
        bits=32 if fmt=='RGBA' else 24
        pf=struct.pack('<II4sIIIII',32,0x41 if bits==32 else 0x40,b'\0\0\0\0',bits,0xff,0xff00,0xff0000,0xff000000 if bits==32 else 0)
        lin=w*bits//8
    hdr=b'DDS '+struct.pack('<IIIIIII',124,flags|0x80000,h,w,lin,0,pd['nmip'])+b'\0'*44+pf+struct.pack('<IIIII',0x1000|0x400000|0x8,0,0,0,0)
    return hdr+raw
if __name__=='__main__':
    path=sys.argv[1]; outdir=sys.argv[2]; pat=sys.argv[3].split(',')
    os.makedirs(outdir,exist_ok=True)
    n,tx=textures(path)
    for name,pd in tx:
        if name and any(name.lower().startswith(p.lower()) for p in pat):
            print(name, FMT.get(pd['fmt'],pd['fmt']), pd['mips'][0][:2], 'mips',pd['nmip'], 'npix',pd['npix'], 'chans',pd['chans'][0])
            open(os.path.join(outdir,name.replace('.tga','.dds')),'wb').write(to_dds(n['data'],pd))
