# αντιγράφει τα συμπιεσμένα bytes αυτούσια σε καθαρό zip: χωρίς φακέλους και με ευθυγράμμιση 4
import sys,zipfile,struct
src,dst=sys.argv[1:3]; f=open(src,'rb'); z=zipfile.ZipFile(f); out=open(dst,'wb'); cd=[]
for i in z.infolist():
    if i.filename.endswith('/'): continue
    f.seek(i.header_offset+26); a,b=struct.unpack('<HH',f.read(4)); f.seek(i.header_offset+30+a+b); data=f.read(i.compress_size)
    n=i.filename.encode(); off=out.tell(); fl=0 if n.isascii() else 0x800; pad=b''
    if i.compress_type==0:
        r=-(off+30+len(n))%4
        if r: pad=struct.pack('<HH',0xD935,r)+b'\0'*r      # 4 bytes κεφαλίδα + r
    h=struct.pack('<HHHHHIII',20,fl,i.compress_type,0,0x5c21,i.CRC,len(data),i.file_size)
    out.write(b'PK\3\4'+h+struct.pack('<HH',len(n),len(pad))+n+pad+data); cd.append((h,n,off))
s=out.tell()
for h,n,off in cd: out.write(b'PK\1\2'+struct.pack('<H',20)+h+struct.pack('<HHHHHII',len(n),0,0,0,0,0,off)+n)
e=out.tell(); out.write(b'PK\5\6'+struct.pack('<HHHHIIH',0,0,len(cd),len(cd),e-s,s,0)); out.close()
