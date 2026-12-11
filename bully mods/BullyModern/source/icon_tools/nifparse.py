import struct,sys
def u8(d,o): return d[o],o+1
def u16(d,o): return struct.unpack_from('<H',d,o)[0],o+2
def u32(d,o): return struct.unpack_from('<I',d,o)[0],o+4
def parse(path):
    d=open(path,'rb').read()
    o=d.index(b'\n')+1
    ver,o=u32(d,o); endian,o=u8(d,o); uver,o=u32(d,o); nblocks,o=u32(d,o)
    ntypes,o=u16(d,o); types=[]
    for i in range(ntypes):
        l,o=u32(d,o); types.append(d[o:o+l].decode()); o+=l
    bt=[]
    for i in range(nblocks):
        t,o=u16(d,o); bt.append(t&0x7fff)
    sizes=[]
    for i in range(nblocks):
        s,o=u32(d,o); sizes.append(s)
    nstr,o=u32(d,o); maxlen,o=u32(d,o); strs=[]
    for i in range(nstr):
        l,o=u32(d,o); strs.append(d[o:o+l].decode('latin1')); o+=l
    ngroups,o=u32(d,o); o+=4*ngroups
    blocks=[]
    for i in range(nblocks):
        blocks.append((types[bt[i]],o,sizes[i])); o+=sizes[i]
    return dict(data=d,ver=hex(ver),uver=uver,types=types,blocks=blocks,strings=strs,end=o)
if __name__=='__main__':
    n=parse(sys.argv[1])
    print(n['ver'],n['uver'],n['types'],len(n['blocks']),len(n['strings']),n['end'],len(n['data']))
    from collections import Counter
    print(Counter(b[0] for b in n['blocks']))
    for b in n['blocks'][:6]: print(b, n['data'][b[1]:b[1]+min(b[2],64)].hex(' '))
