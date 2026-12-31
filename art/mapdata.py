# Makes MapData.lua (run from the addon's folder): python3 -I art/mapdata.py <folder>
# The folder holds, from wago.tools for the current build: the tables UiMapXMapArt, UiMapAssignment,
# WorldMapOverlay, WorldMapOverlayTile (.csv) and the WDT files below (.wdt).
import csv,collections,math,struct,sys
d=sys.argv[1]; R=lambda n:list(csv.DictReader(open(f'{d}/{n}.csv')))
WDT={0:775971,1:782779,2991:7198644,2997:7251908}
SKIP={947,1414,1415,1455,1458,1463,1464}   # world and continents (too many pictures), cities under the ground
SIDE,TOP=1600/3,17066+2/3
arts={r['UiMapArtID'] for r in R('UiMapXMapArt')}
tiles=collections.defaultdict(list)
for r in R('WorldMapOverlayTile'):
    if r['LayerIndex']=='0': tiles[r['WorldMapOverlayID']].append((int(r['RowIndex']),int(r['ColIndex']),int(r['FileDataID'])))
pieces,names=collections.defaultdict(list),collections.defaultdict(dict)
for r in R('WorldMapOverlay'):
    a=r['UiMapArtID']
    if a not in arts: continue
    n=lambda k:int(r[k])
    w,h=n('TextureWidth'),n('TextureHeight'); t=sorted(tiles[r['ID']])
    if t and w:
        assert len(t)==math.ceil(w/256)*math.ceil(h/256)
        pieces[a].append((w,h,n('OffsetX'),n('OffsetY'),*[x[2] for x in t]))
    if n('AreaID_0') and n('HitRectRight'):
        names[a][n('AreaID_0')]=((n('HitRectLeft')+n('HitRectRight'))//2,(n('HitRectTop')+n('HitRectBottom'))//2)
rects,want={},collections.defaultdict(set)
for r in R('UiMapAssignment'):
    i,m=int(r['UiMapID']),int(r['MapID'])
    if i in SKIP or m not in WDT: continue
    s,e,n,w=(float(r['Region_%d'%k]) for k in (0,1,3,4))
    rects[i]=(m,w,n,e,s)
    for c in range(int((TOP-w)//SIDE),int((TOP-e)//SIDE)+1):
        for row in range(int((TOP-n)//SIDE),int((TOP-s)//SIDE)+1): want[m].add((c,row))
ground={}
for m,f in WDT.items():
    b=open(f'{d}/{f}.wdt','rb').read(); i=0; g={}
    while i<len(b):
        t,n=b[i:i+4],struct.unpack('<I',b[i+4:i+8])[0]
        if t==b'DIAM':
            v=struct.unpack('<%dI'%(n//4),b[i+8:i+8+n]); g={(k%64,k//64):v[k*8+7] for k in range(4096) if v[k*8+7]}
        i+=8+n
    cols=collections.defaultdict(list)
    for c,row in sorted(want[m]):
        f=g.get((c,row))
        if not f: continue
        q=cols[c]
        if q and q[-1][0]+q[-1][2]==row and q[-1][1]+q[-1][2]==f: q[-1][2]+=1
        else: q.append([row,f,1])
    ground[m]=cols
    print(m,'pictures',sum(x[2] for q in cols.values() for x in q),'of',len(want[m]))
J=lambda x:','.join(map(str,x)); F=lambda x:('%.1f'%x).rstrip('0').rstrip('.')
o=open('MapData.lua','w')
o.write('''-- What the Map tab needs from the game's own tables and files (build 1.60.1.71619), as addons
-- can't ask for it. Made by art/mapdata.py.
local _, A = ...

-- Every explorable piece of the zone maps: [map art] = { { width, height, x, y, files... }, ... }
A.MAP_PIECES = {
''')
for a in sorted(pieces,key=int): o.write('\t[%s] = { %s },\n'%(a,', '.join('{'+J(p)+'}' for p in sorted(pieces[a]))))
o.write('}\n\n-- Places on them: [map art] = { area, x, y, ... } in the art\'s pixels\nA.MAP_NAMES = {\n')
for a in sorted(names,key=int): o.write('\t[%s] = { %s },\n'%(a,', '.join(J((k,*v)) for k,v in sorted(names[a].items()))))
o.write('}\n\n-- Where each map lies in the world: [map] = { continent, west, north, east, south } in yards\nA.MAP_RECT = {\n')
for i in sorted(rects): o.write('\t[%d] = { %d, %s },\n'%(i,rects[i][0],', '.join(map(F,rects[i][1:]))))
o.write('}\n\n-- Terrain pictures (the minimap\'s): [continent] = { [column] = { first row, first file, how many, ... } }\nA.MAP_GROUND = {\n')
for m in ground:
    o.write('\t[%d] = {\n'%m)
    for c in sorted(ground[m]): o.write('\t\t[%d] = { %s },\n'%(c,', '.join(J(q) for q in ground[m][c])))
    o.write('\t},\n')
o.write('}\n'); print(len(pieces),'arts',sum(map(len,names.values())),'names',len(rects),'rects')
