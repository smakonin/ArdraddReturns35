#!/usr/bin/env python3
"""Compare decoded map rasters against raw 320x200 DOSBox Staging screenshots."""
from pathlib import Path
import struct,zlib
ROOT=Path(__file__).resolve().parents[1]
ART=ROOT/'game/art'
def read_png(p):
    data=p.read_bytes(); assert data[:8]==b'\x89PNG\r\n\x1a\n'
    pos=8; compressed=[]; palette=None
    while pos<len(data):
        n,tag=struct.unpack_from('>I4s',data,pos); b=data[pos+8:pos+8+n]; pos+=n+12
        if tag==b'IHDR': w,h,depth,mode,*rest=struct.unpack('>IIBBBBB',b); assert depth==8 and mode in (2,3) and rest[-1]==0
        elif tag==b'PLTE': palette=[tuple(b[i:i+3]) for i in range(0,len(b),3)]
        elif tag==b'IDAT': compressed.append(b)
    bpp=3 if mode==2 else 1; stride=w*bpp; raw=zlib.decompress(b''.join(compressed)); rows=[]; prev=[0]*stride
    for y in range(h):
        off=y*(stride+1); f=raw[off]; row=list(raw[off+1:off+1+stride])
        for x in range(stride):
            a=row[x-bpp] if x>=bpp else 0; b=prev[x]; c=prev[x-bpp] if x>=bpp else 0
            p=a+b-c
            pa,pb,pc=abs(p-a),abs(p-b),abs(p-c)
            pred={0:0,1:a,2:b,3:(a+b)//2,4:a if pa<=pb and pa<=pc else b if pb<=pc else c}[f]
            row[x]=(row[x]+pred)&255
        rows.append([tuple(row[x:x+3]) for x in range(0,stride,3)] if mode==2 else [palette[x] for x in row])
        prev=row
    return rows

def compare(ref,map_id,x,y):
    actual=read_png(ref)
    atlas=read_png(ART/('tiles1.png' if map_id=='01' else 'tiles2.png'))
    terrain=(ART/f'world{map_id}.map').read_bytes()
    results=[]
    for phase in range(8):
        wrong=[]
        for j in range(144):
            for i in range(144):
                tile_x,tile_y=i//16,j//16
                glyph=terrain[((y-1+tile_y-4)%70)*70+((x-1+tile_x-4)%70)] if (tile_x,tile_y)!=(4,4) else ord('O')
                expected=atlas[phase*16+j%16][(glyph-65)*16+i%16]
                if actual[9+j][9+i]!=expected: wrong.append((i,j))
        results.append((len(wrong),phase,wrong))
    n,phase,wrong=min(results)
    print(f'{ref.name}: {20736-n}/20736 matching map pixels ({100*(20736-n)/20736:.3f}%), palette row {phase}, mismatch tiles {sorted(set((i//16,j//16) for i,j in wrong))}')
    return n

if __name__=='__main__':
    import sys
    refs=Path(sys.argv[1]) if len(sys.argv)>1 else ROOT/'reference/dos'
    counts=[compare(refs/'start.png','01',34,34),compare(refs/'west-blocked.png','01',33,34),compare(refs/'castle.png','03',35,67)]
    assert all(n==0 for n in counts),counts
