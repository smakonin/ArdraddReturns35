#!/usr/bin/env python3
"""Decode original QuickBASIC SCREEN 7 GET records without third-party packages."""
from pathlib import Path
from collections import Counter
import hashlib, struct, zlib, json, re
ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / 'OG' / 'release'
OUT = ROOT / 'game' / 'art'
OUT.mkdir(parents=True, exist_ok=True)
BASE = [(0,0,0),(0,0,170),(0,170,0),(0,170,170),(170,0,0),(170,0,170),(170,85,0),(170,170,170),(85,85,85),(85,85,255),(85,255,85),(85,255,255),(255,85,85),(255,85,255),(255,255,85),(255,255,255)]
ORDER=(13,11,14,12)
def decode(data,off,w,h):
    assert struct.unpack_from('<HH',data,off)==(w,h)
    stride=(w+7)//8
    assert off+4+h*4*stride<=len(data)
    return [[sum(((data[off+4+y*4*stride+p*stride+x//8]>>(7-x%8))&1)<<p for p in range(4)) for x in range(w)] for y in range(h)]
def chunk(name,data):
    return struct.pack('>I',len(data))+name+data+struct.pack('>I',zlib.crc32(name+data)&0xffffffff)
def png(path,rows):
    h,w=len(rows),len(rows[0])
    raster=b''.join(b'\0'+bytes(v for rgb in row for v in rgb) for row in rows)
    path.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',w,h,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(raster,9))+chunk(b'IEND',b''))
def screen(name,palette):
    data=(SRC/name).read_bytes()
    assert len(data)==35007
    idx=decode(data,7,319,199)
    rgb=[[(0,0,0)]*320]+[[(0,0,0)]+[palette[v] for v in row] for row in idx]
    png(OUT/(name.lower().replace('.ega','.png')),rgb)
    return Counter(v for row in idx for v in row)
title=screen('TITLE3.EGA',BASE)
assert title=={0:43900,2:6118,9:12099,10:821,12:543}
palette=BASE.copy()
palette[3]=BASE[0]
palette[5]=BASE[7]
for v in ORDER: palette[v]=BASE[0]
palette[13]=BASE[9]
screen('MAINS1.EGA',palette)
data=(SRC/'TILES1.EGA').read_bytes()
assert len(data)==4657
tiles=[decode(data,7+180*i,16,16) for i in range(26)]
assert ''.join(format(v,'x') for v in tiles[0][0])=='b0bd0dc0c0000e0e'
assert Counter(v for row in tiles[0] for v in row)=={0:128,11:32,12:32,13:32,14:32}
rows=[]
for active in ORDER:
    pal=palette.copy()
    for v in ORDER: pal[v]=BASE[9] if v==active else BASE[0]
    rows += [[pal[v] for tile in tiles for v in tile[y]] for y in range(16)]
png(OUT/'tiles1.png',rows)
m=(SRC/'WORLD01.MAP').read_bytes()
assert len(m)==4900 and all(65<=b<=90 for b in m)
assert m[33*70+29:33*70+38]==b'LLABBEHBB'
(OUT/'world01.map').write_bytes(m)
# Story uses the same screen loader as TITLE3; character screens use (0,0).
screen('INTRO1.EGA',BASE)
for name in ('MKCHR1.EGA','MKCHR2.EGA'):
    raw=(SRC/name).read_bytes()
    assert len(raw)==30007 and struct.unpack_from('<HH',raw,7)==(320,200)
    missing=7+4+160*200-len(raw)
    assert missing==2004 and raw[-76:]==bytes(76)
    idx=decode(raw+bytes(missing),7,320,200)
    png(OUT/name.lower().replace('.ega','.png'),[[BASE[v] for v in row] for row in idx])
    print(f'{name}: provisionally zero-filled {missing} missing tail raster bytes; native placement (0,0).')
# Build a provisional DOS-style bitmap font (public-domain font8x8; see source header).
font=(ROOT/'tools/font8x8_basic.h').read_text()
glyphs=re.findall(r'\{((?:\s*0x[0-9A-Fa-f]{2},?){8})\s*\}',font)
assert len(glyphs)==128
values=[[int(x,16) for x in re.findall(r'0x[0-9A-Fa-f]{2}',g)] for g in glyphs]
font_rows=[]
for by in range(8):
    for y in range(8):
        font_rows.append([255 if values[by*16+bx][y] & (1<<x) else 0 for bx in range(16) for x in range(8)])
raster=b''.join(b'\0'+bytes(v for alpha in row for v in (255,255,255,alpha)) for row in font_rows)
(OUT/'font8x8.png').write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',128,64,8,6,0,0,0))+chunk(b'IDAT',zlib.compress(raster,9))+chunk(b'IEND',b''))
# Decode the exact historical Continue fixture, keeping equipped fields and inventory separate.
b=(SRC/'SAVEGAME.DAT').read_bytes()
assert len(b)==152
keys=['str','dex','int','level','exp','hp','max_hp','mp','max_mp','gold','food','weapon1','weapon2','armor','x','y','x2','y2','mode','quest1','quest2','quest3','quest4','quest5','quest6','quest7']
inventory_keys=['ship_x','ship_y','short_sword','dagger','shield','spell_book','long_sword','bow','long_bow','sling','magic_dagger','magic_sword','cloth','leather','chain_mail','plate_mail','magic_mail','dungeon_level','mode','ship_x2','ship_y2','dead','ship_x3','ship_y3','ship_y4','ship_x4']
slot=dict(zip(keys,struct.unpack_from('<26h',b,24)))
slot.update(name=b[:10].decode('ascii').rstrip(),sex=chr(b[10]),role=b[11:19].decode('ascii').strip(),world=b[19:21].decode('ascii'),city=b[21:23].decode('ascii'),inventory=dict(zip(inventory_keys,struct.unpack_from('<26h',b,100))))
assert (slot['str'],slot['dex'],slot['int'],slot['x'],slot['y'])==(6,3,19,34,34)
(OUT/'continue_slot.json').write_text(json.dumps(slot,indent=2)+'\n')
manifest={name:hashlib.sha256((SRC/name).read_bytes()).hexdigest() for name in ['TITLE3.EGA','MAINS1.EGA','TILES1.EGA','WORLD01.MAP','INTRO1.EGA','MKCHR1.EGA','MKCHR2.EGA','SAVEGAME.DAT']}
(OUT/'source-sha256.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('Decoded original menu, frame, 26 tile glyphs × 4 palette phases, WORLD01.MAP.')

# Milestone 3: preserve all source map bytes and their display palettes.
bubble_raw=(SRC/'BUBBLE.EGA').read_bytes()
bubble=decode(bubble_raw,7,16,16)
def tile_atlases(source_name):
    raw=(SRC/source_name).read_bytes()
    glyphs=[decode(raw,7+180*i,16,16) for i in range(26)]
    normal=[]
    cursor=[]
    for blink in (False,True):
        for active in ORDER:
            pal=palette.copy()
            if blink: pal[3],pal[5]=BASE[7],BASE[0]
            for v in ORDER: pal[v]=BASE[9] if v==active else BASE[0]
            normal += [[pal[v] for tile in glyphs for v in tile[y]] for y in range(16)]
            cursor += [[pal[tile[y][x]^bubble[y][x]] for tile in glyphs for x in range(16)] for y in range(16)]
    stem=source_name.lower().split('.')[0]
    png(OUT/(stem+'.png'),normal)
    png(OUT/(stem+'_bubble.png'),cursor)
tile_atlases('TILES1.EGA')
tile_atlases('TILES2.EGA')
for f in SRC.glob('WORLD*.MAP'):
    data=f.read_bytes()
    assert len(data)==4900 and all(65<=v<=90 for v in data)
    (OUT/f.name.lower()).write_bytes(data)
    manifest[f.name]=hashlib.sha256(data).hexdigest()
lookup=(SRC/'LOOK.DAT').read_bytes()
assert len(lookup)==522
look=[lookup[i:i+10].decode('cp437').strip() for i in range(0,520,10)]
inventory=(SRC/'SCREEN01.DAT').read_bytes()
assert len(inventory)==920
inventory_rows=[inventory[i:i+40].decode('cp437') for i in range(0,920,40)]
loc=(SRC/'LOCATE.DAT').read_bytes()
assert len(loc)==300
locations=[]
for i in range(0,len(loc),15):
    header=loc[i:i+3]
    coords=list(struct.unpack_from('<6h',loc,i+3))
    if header in (b'E  ',b'FA ',b'FB ',b'FC ',b'FD ',b'K  ',b'H01',b'H02',b'H12'):
        locations.append(dict(key=header.decode('ascii').strip(),coords=coords))
assert [x['coords'] for x in locations if x['key']=='E']==[[15,3,65,69,35,67]]
assert [x['coords'] for x in locations if x['key']=='K']==[[74,74,65,65,5,11]]
(OUT/'world_data.json').write_text(json.dumps(dict(look=look,inventory=inventory_rows,locations=locations),indent=2)+'\n')
for name in ['TILES2.EGA','BUBBLE.EGA','LOOK.DAT','SCREEN01.DAT','LOCATE.DAT']:
    manifest[name]=hashlib.sha256((SRC/name).read_bytes()).hexdigest()
(OUT/'source-sha256.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('Decoded 14 maps, both indexed tile sets, XOR bubble, lookup table, inventory grid, and valid LOCATE records.')

# Milestone 5: original FAKEINT.DAT, preserve fixed one-based record ordering.
raw=(SRC/"FAKEINT.DAT").read_bytes()
assert len(raw)==42*15
combat=[]
for offset in range(0,len(raw),15):
    glyph,*fields=struct.unpack_from("<c7h",raw,offset)
    combat.append(dict(id=glyph.decode("ascii"),**dict(zip(["x","y","hp","damage","exp","range","round"],fields))))
(OUT/"combat_data.json").write_text(json.dumps(combat,indent=2)+"\n")
manifest["FAKEINT.DAT"]=hashlib.sha256(raw).hexdigest()
(OUT/"source-sha256.json").write_text(json.dumps(manifest,indent=2)+"\n")

# Compile the 34 original QuickBASIC DRAW statements to clipped run-length pixel masks.
# S is scale/4, B suppresses drawing, N restores the old point, TA rotates.
# Rounding is a provisional approximation of the DOS integer rasterizer.
source=(ROOT/"OG"/"GAME.BAS").read_text(encoding="cp437")
dung=source.split("SUB DungScroll (Info AS Chrinfo, Info2 AS Chrinfo2, Direction$, x, y) STATIC",1)[1].split("Skipping:",1)[0]
commands=re.findall(r'DRAW "([^"]+)"',dung)
assert len(commands)==34
directions={"U":(0,-1),"D":(0,1),"L":(-1,0),"R":(1,0),"E":(1,-1),"F":(1,1),"G":(-1,1),"H":(-1,-1)}
def raster_line(x,y,xx,yy):
    dx=abs(xx-x); sx=1 if x<xx else -1
    dy=-abs(yy-y); sy=1 if y<yy else -1
    err=dx+dy
    while True:
        yield x,y
        if x==xx and y==yy: break
        e=2*err
        if e>=dy: err+=dy; x+=sx
        if e<=dx: err+=dx; y+=sy
def compile_draw(command):
    import math
    command=command.replace(" ","")
    tokens=re.findall(r"(?:C|S|TA)\d+|[BN]*M\d+,\d+|[BN]*[UDLREFGH]\d+",command)
    assert "".join(tokens)==command,command
    color=7; scale=1; rotation=0; x=y=76; pixels={}
    for tok in tokens:
        if tok.startswith("C"): color=int(tok[1:]);continue
        if tok.startswith("S"): scale=int(tok[1:])/4;continue
        if tok.startswith("TA"): rotation=int(tok[2:]); continue
        m=re.fullmatch(r"([BN]*)([MUDLREFGH])(\d+)(?:,(\d+))?",tok)
        flags,dir,n,ny=m.groups()
        n=int(n)
        if dir=="M": xx,yy=n,int(ny)
        else:
            dx,dy=directions[dir]; dx*=n*scale;dy*=n*scale
            if rotation==180: dx,dy=-dx,-dy
            else: assert rotation==0
            xx=x+int(round(dx));yy=y+int(round(dy))
        if "B" not in flags:
            for px,py in raster_line(x,y,xx,yy):
                if 9<=px<=152 and 9<=py<=152: pixels[(px,py)]=color
        if "N" not in flags: x,y=xx,yy
    runs=[]
    for y in range(9,153):
        x=9
        while x<=152:
            c=pixels.get((x,y))
            if c is None: x+=1;continue
            start=x
            while x<=152 and pixels.get((x,y))==c:x+=1
            runs.append([start,y,x-start,c])
    return runs
(OUT/"dungeon_draw.json").write_text(json.dumps([compile_draw(s) for s in commands],separators=(",",":"))+"\n")
manifest["GAME.BAS"]=hashlib.sha256((ROOT/"OG"/"GAME.BAS").read_bytes()).hexdigest()
(OUT/"source-sha256.json").write_text(json.dumps(manifest,indent=2)+"\n")

# Milestone 7: original conclusion background.
screen("ENDING.EGA",BASE)
manifest["ENDING.EGA"]=hashlib.sha256((SRC/"ENDING.EGA").read_bytes()).hexdigest()
(OUT/"source-sha256.json").write_text(json.dumps(manifest,indent=2)+"\n")

# Milestone 8: match the observed DOSBox EGA registers; preserve both blink states.
raw=(SRC/'MAINS1.EGA').read_bytes()
idx=decode(raw,7,319,199)
alt=palette.copy()
alt[3],alt[5]=BASE[7],BASE[0]
png(OUT/'mains1_blink.png', [[BASE[0]]*320]+[[BASE[0]]+[alt[v] for v in row] for row in idx])
screen('TITLE1.EGA',BASE)
title2=decode((SRC/'TITLE2.EGA').read_bytes(),7,319,199)
for stage in range(16):
    pal=[BASE[0]]+[(BASE[9] if v<=13 else BASE[4]) if v<=stage else BASE[0] for v in range(1,16)]
    png(OUT/f'title2_{stage:02d}.png',[[BASE[0]]*320]+[[BASE[0]]+[pal[v] for v in row] for row in title2])
for name in ('TITLE1.EGA','TITLE2.EGA'):
    manifest[name]=hashlib.sha256((SRC/name).read_bytes()).hexdigest()
qq=(ROOT/'OG'/'QQ1.BAS').read_text(encoding='cp437')
credits=re.findall(r'^   Fade "([^"]*)", "([^"]*)", "([^"]*)", "([^"]*)"',qq.split('SUB ShowNames\n',1)[1].split('END SUB',1)[0],re.M)
assert len(credits)==25,len(credits)
(OUT/'credits.json').write_text(json.dumps(credits,indent=2)+'\n')
manifest['QQ1.BAS']=hashlib.sha256((ROOT/'OG'/'QQ1.BAS').read_bytes()).hexdigest()
(OUT/'source-sha256.json').write_text(json.dumps(manifest,indent=2)+'\n')
