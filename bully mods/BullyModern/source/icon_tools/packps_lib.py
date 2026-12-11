import struct
def c565(r,g,b): return ((r>>3)<<11)|((g>>2)<<5)|(b>>3)
def e565(v): r=(v>>11)&31; g=(v>>5)&63; b=v&31; return (r<<3|r>>2, g<<2|g>>4, b<<3|b>>2)
def block(px):
    al=[p[3] for p in px]; a0=max(al); a1=min(al)
    if a0==a1: a0=min(255,a0+1) if a0<255 else a0; a1=a0-1 if a0>0 else 0
    pal=[a0,a1]+[((7-i)*a0+i*a1)//7 for i in range(1,7)]
    ai=0
    for i,a in enumerate(al):
        k=min(range(8),key=lambda j:abs(pal[j]-a)); ai|=k<<(3*i)
    abytes=bytes([a0,a1])+ai.to_bytes(6,'little')
    vis=[p for p in px if p[3]>16] or px
    lo=[min(p[c] for p in vis) for c in range(3)]; hi=[max(p[c] for p in vis) for c in range(3)]
    # orient endpoints along dominant correlation
    c0=c565(*hi); c1=c565(*lo)
    if c0<c1: c0,c1=c1,c0
    if c0==c1:
        if c0<0xffff: c0+=1
        else: c1-=1
    e0=e565(c0); e1=e565(c1)
    cp=[e0,e1,tuple((2*a+b)//3 for a,b in zip(e0,e1)),tuple((a+2*b)//3 for a,b in zip(e0,e1))]
    ci=0
    for i,p in enumerate(px):
        k=min(range(4),key=lambda j:sum((cp[j][c]-p[c])**2 for c in range(3))); ci|=k<<(2*i)
    return abytes+struct.pack('<HHI',c0,c1,ci)
def dxt5(im):
    w,h=im.size; px=im.load(); out=bytearray()
    for by in range(0,h,4):
        for bx in range(0,w,4):
            out+=block([px[bx+x,by+y] for y in range(4) for x in range(4)])
    return bytes(out)
