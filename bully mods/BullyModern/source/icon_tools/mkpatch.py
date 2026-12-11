import sys,struct,hashlib
orig,new,out=sys.argv[1:4]
a=open(orig,'rb').read(); b=open(new,'rb').read()
assert len(a)==len(b)
ranges=[];i=0;n=len(a)
while i<n:
    if a[i]!=b[i]:
        j=i
        while j<n and (a[j]!=b[j] or (j+16<n and a[j:j+16]!=b[j:j+16])): j+=1
        ranges.append((i,j)); i=j
    else: i+=1
rec=b''.join(struct.pack('<II',s,e-s)+b[s:e] for s,e in ranges)
hdr=b'BMPATCH1'+struct.pack('<I',len(a))+hashlib.sha256(a).digest()+hashlib.sha256(b).digest()+struct.pack('<I',len(ranges))
open(out,'wb').write(hdr+rec)
print(out, 'ranges',len(ranges),'bytes',sum(e-s for s,e in ranges),'orig sha',hashlib.sha256(a).hexdigest()[:16])
