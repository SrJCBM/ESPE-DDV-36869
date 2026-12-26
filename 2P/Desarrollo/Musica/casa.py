"""La Última Mesa · cinco partituras, ocho pistas. Python y NumPy.
Ejecutar sin argumentos para todas, o indicar nombres sin extensión.
Usa MuseScore_General.sf2 y la carpeta fs de FluidSynth en ~/Music/Lum-I15.
Cada fila de armonía es una sección. Las duraciones se expresan en corcheas.
"""
import sys
from pathlib import Path
from random import Random
from struct import pack
from subprocess import run, check_output
from tempfile import TemporaryDirectory
import numpy as np

here = Path(__file__).resolve().parent
home = Path.home() / 'Music/Lum-I15'
ff = Path(r'C:\Program Files\Jellyfin\Server\ffmpeg.exe')
dest = here.parent / 'juego/audio/recursos/musica'
q, sr = 480, 44100

# Título, tempo de negra, compás, tonalidad, alteraciones, tónica menor
# (relativa en Gabinete), armonía y programas GM con volumen, panorama y sala.
scores = {
 'portada': ('La Casa recuerda',75,'4/4','D minor',-1,50,
   ['ijfg bcem xbsV','rbFg cdmj gbsV','ifgb hkcg xbAV','bgrm cexg dvsV'],
   [('Piano',0,98,52,57),('Cuerdas',48,60,63,54),('Violonchelo',42,75,75,50),
    ('Arpa',46,83,42,67),('Celesta',8,59,81,74)]),
 'gabinete': ('Hilo de cobre',80,'3/4','F major',-1,50,
   ['rmbr gFrc ibgF bcrr','bgdi crmb gcxi eVsV','rFbi gmrc bgFe gcrb','idgb rcmg xbrF bgcr'],
   [('Guitarra de nylon',24,100,54,33),('Piano',0,87,72,31),
    ('Arpa',46,73,43,38),('Violonchelo',42,59,67,35)]),
 'mesa_recaudador': ('Saldo pendiente',96,'4/4','A minor',0,45,
   ['iijj fbAV iugk gbsV','bbcr mFgi xgce dbAV','ifju ghgV rbFm xgsV','dgib ecfr mxbA vVsV'],
   [('Piano - izquierda',0,102,58,12),('Piano - derecha',0,99,69,14),
    ('Piano - firma',0,93,74,17),('Riesgo - pizzicato',45,83,50,25),
    ('Riesgo - piano en octavas',0,90,75,14),('Riesgo - viola',41,51,60,32)]),
 'mesa_coleccionista': ('La vitrina vacía II',64,'3/4','E minor',1,52,
   ['ii bb gg ff bb gg sV','rr FF bb gg dd ee sV',
    'ii jj ff bb gg ee sV','bb gg rr ff gg vv sV'],
   [('Piano',0,88,55,47),('Celesta',8,82,68,58),('Violonchelo',42,73,72,52),
    ('Arpa',46,65,44,54),('Riesgo - cuerdas graves',48,65,59,45),
    ('Riesgo - pizzicato',45,85,67,36)]),
 'mesa_dueno': ('El peso de los años',60,'4/4','C minor',-3,48,
   ['ijfb ge xbsV','gkgb cr dmAV','iufg bx cAsV','bgxe id gvsV'],
   [('Contrabajo',43,88,59,43),('Violonchelo',42,85,74,53),('Violas',48,62,49,59),
    ('Piano',0,75,65,56),('Riesgo - cuerdas graves',44,67,69,45),
    ('Riesgo - timbales',47,81,58,48),('Riesgo - arco corto',42,73,43,38)])
}
# Desplazamientos desde la tónica. El bajo y tres voces se conducen por separado.
chords = dict(i=(-12,3,7,14),j=(-13,3,7,12),f=(-14,3,7,12),g=(-7,3,8,12),
 b=(-16,3,7,12),c=(-14,2,8,14),e=(-10,0,5,8),m=(-5,2,7,10),
 x=(-11,1,5,12),s=(-17,2,5,12),V=(-17,2,5,11),A=(-10,2,5,11),
 r=(-9,3,7,14),F=(-14,2,7,10),d=(-9,0,7,12),v=(-5,3,7,12),
 h=(-15,3,9,12),k=(-8,2,7,12),u=(-15,3,7,12))
# Perfil de cada melodía. Los dígitos son grados de la escala menor.
# 0 es la sensible inferior, - prolonga, . separa, X es segunda napolitana.
steps=dict(zip('0123456789X',[-1,0,2,3,5,7,8,10,12,14,1]))
themes = {
 'portada': [
 '...52-3- 1-----.. ..7-5-4- 6---5--- 4-3---2- 0-------',
 '3--5-7-- 6-42---- ...5-4-3 2---1--- X--4-6-- 5---0---',
 '5--23--8 7-5-4--- 6---3-2- 1--4-6-- X---1--- ..2-0---',
 '...6-5-3 4----2-- 7-5---4- X--1---- ..3-2--- 0-----..'],
 'gabinete': [
 '3-57-- .5-3-- 6--5-4 32---- ..5-31 4--2-- 3-52-- 3---..',
 '6-43-- .2-1-- 7-53-- 6---.. 4-6-7- 8-5--- X-4-2- 0-----',
 '.35-7- 8--5-- 6-54-- .3-2-- 1-3-6- 5---2- 4--7-5 3-----',
 '1--35- 6-4--- 7-53-- ..4-2- X--4-- 5-7-8- 6--2-- 3-----'],
 'mesa_recaudador': [
 '5.3-..21 .0..3-5. 7-5.3... .42-0... 1..35.2- .6-4..3. 4.1-..6- 2---0-..',
 '6-..3.5. 4..27-.. 5.2-..7. .31.4-.. X.4-..1. 2-4.6... 3.5-..2. .0------',
 '..53.2-1 7..3-5.. 4-6..1-4 .5..20.. 3.7-5.3. ..2-7-5. X-4.1-.. 2..0----',
 '1---.4.6 .3-5..1- 2.4-.6.. 7..5-3.. .2-5.4.. 6-3...20 ..5-2.0. 1---0---'],
 'mesa_coleccionista': [
 '3-51-- 3-51-- 4--61- 3--5-- .351-- 4--1-- 2--0--',
 '5-73-- 2--5-- 3-56-- 4---.. 5-31-- 4--2-- 1--0--',
 '3-51-- 3-50-- 3-57-- 6--5-- 4-61-- .42--- 2--0--',
 '3-51-- 4--6-- 5-73-- 5--3-- .461-- 3--1-- 2--0--'],
 'mesa_dueno': [
 '1-----50 3---2--- .4--61-- X-----1- 2---0---',
 '4--6--5- 1---3--- 7-4---2- 3--1--5- 2-----0-',
 '1--5-3-- 7-----4- 6--X--1- 2-4--6-- ..2-0---',
 '6----3-- X--4--2- 1---5--- 4-3---1- 2---0---']
}

def play(ch,pos,key,length,force):
    start=round((bar*units+pos)*q/2)+25+rng.randint(-12,12)
    stop=min(end-10,start+round(length*q/2)+rng.randint(-8,8))
    assert 0<=start<stop and 0<key<128
    tracks[ch].extend([(start,bytes([144+ch,key,force+rng.randint(-3,3)])),
                       (stop,bytes([128+ch,key,0]))])
    if parts[ch][1] in (41,42,43,44,48) and length>2:
        for f,value in [(0,90),(.22,107),(.57,117),(.81,106),(.96,88)]:
            tracks[ch].append((start+round((stop-start)*f),bytes([176+ch,11,value])))

def theme(ch,octave,force,short=False):
    phrase=themes[name][section].split()[i//2]
    assert len(phrase)==units
    for t,k in enumerate(phrase):
        if k not in steps:
            continue
        j=t+1
        while j<units and phrase[j]=='-':
            j+=1
        length=(j-t)*2-.22
        if short:
            length=min(2.3,length*.55)
        play(ch,2*t,root+steps[k]+12*octave,length,force+min(t,units-t))

def house():
    play(0,0,bass,6.8,L+2)
    for t,p in zip([(1,2,5),(2,4,4.1),(.15,3,6),(3,3.1,4)][(i+section)%4],(a,b,c)):
        play(0,t,p,7.58-t,L-4)
    if i%3!=1 or section==2:
        play(1,.12,b,7.55,L-5)
    if i%4 in (1,2):
        play(3,4.5,a+12,3.1,L-3)
        play(3,6,b+12,2.3,L-7)
    if i%2==0:
        if (section,i) in [(0,0),(1,6),(2,8),(3,0)]:
            theme(4,1,L-1)
        else:
            theme(2,0,L+2)
    if i in (3,9):
        play(4,5,c+12,2.7,L-9)

def workshop():
    notes=(bass,a,b,c,b,a)
    for t in [(0,2,3,5),(0,1,2,4),(0,2,3,4),(0,1,3,5),(0,2,4)][(i+2*section)%5]:
        play(0,t,notes[t],(4.8 if t==0 else 1.65),L+(3 if not t else -3))
    if i%2==0:
        theme(3 if i in (4,10) else 1,0 if i in (4,10) else 1,L+1)
    if i%4 in (1,2):
        play(2,1.55,b+12,2.7,L-6)
        if i%4==1:
            play(2,3.94,c+12,1.82,L-11)
    if i%4==3:
        play(2,3,a+12,2.5,L-6)

def ledger():
    play(0,0,bass,1.66,L+5)
    play(0,4 if i%3 else 4.5,bass+12,1.05,L)
    for t in [(2,6),(1.5,5),(2,5.5,7),(3,6),(1,5,6.5)][(i+section)%5]:
        play(1,t,a,.86,L-3)
        play(1,t+.06,c if t<4 else b,.88,L-1)
    if not i%2:
        theme(2,1,L+4,True)
    # El acento del recuento se adelanta media corchea.
    for j,t in enumerate([(0,1,3,4,6,7),(0,1.5,3,4,5,7),(0,2,3,4.5,6)][(section+i)%3]):
        play(3,t,(bass+12,a,b,a,c,b)[j],.69,L+(7 if t==0 else 0))
    for t in ((2.5,5.5) if i%2 else (1.5,6.5)):
        play(4,t,b+12,.49,L-3)
        if i%4==2:
            play(4,t+.5,b,.43,L-4)
    if i%4!=0:
        play(5,.27,c,7.32,L-6)

def glass():
    # Una sola melodía. El arco atraviesa la barra de compás sin volver a atacar.
    level=[46,48,50,44][section]+[0,1,2,2,3,2,0,-1,2,2,0,-1,-2,-4][i]
    if i%2==0:
        theme(1,0,level+5)
    if i%2==0 or i==13:
        play(2,.11,bass+12,11.5 if i<12 else 5.56,level-1)
    # Balanceo de tres negras. El piano deja libre el final de las frases.
    play(0,0,bass,5.58,level+3 if i%2==0 else level-1)
    play(0,2,a,3.63,level-4)
    if i not in (5,9,13):
        play(0,4,b,1.7,level-6)
    if i in (5,11):
        play(3,2,b,3.55,level-3)
        play(3,4,c,2.78,level-7)
    # La tensión mantiene las mismas tres negras, sin redobles ni contratiempos.
    play(4,.07,bass,5.74,level-4)
    for t,p in [(0,bass+12),(2,a),(4,bass+12)]:
        play(5,t,p,1.12,level+(7 if t==0 else 1))

def proprietor():
    play(0,0,bass,7.56 if i%3 else 5.36,L+1)
    if not i%3:
        play(0,6,bass+12,1.6,L-5)
    if not i%2:
        theme(1,0,L+4)
    play(2,.25,b,7.43,L-3)
    play(2,2.15 if i%2 else .43,c,5.51,L-7)
    if i%5!=3:
        play(3,1 if i%2 else 3,a+12,4.62,L-3)
        play(3,5.07,b+12,2.68,L-6)
    play(4,.1,a,7.42,L-1)
    for pos in [(0,4.5),(0,3,6),(0,5.5),(0,3.5,4.5,7)][(i+section)%4]:
        play(5,pos,bass if bass>=36 else bass+12,.76,L+1 if pos==0 else L-8)
    for j,t in enumerate([(0,1,3,4,5,7),(0,1.5,3,4,5.5,7),(0,2,3,4,6)][(i+section)%3]):
        play(6,t,(bass+12,b,a,bass+12,a,b)[j],.78,L+(3 if j%3==0 else -4))

def compose():
    global title,bpm,meter,key,sf,root,parts,units,n,end,rng,tracks,base,tension
    global bar,i,section,L,bass,a,b,c,tempo
    title,bpm,meter,key,sf,root,progression,parts=scores[name]
    units=8 if meter=='4/4' else 6
    bars=sum(len(row.replace(' ','')) for row in progression)
    end=bars*units*q//2
    tempo=60_000_000//bpm
    n=bars*units*30*sr//bpm
    assert n*bpm==bars*units*30*sr and tempo*bpm==60_000_000
    rng=Random(name)
    tracks=[[] for _ in parts]
    base=[j for j,p in enumerate(parts) if not p[0].startswith('Riesgo')]
    tension=list(range(len(base),len(parts)))
    bar=0
    for section,row in enumerate(progression):
        for i,symbol in enumerate(row.replace(' ','')):
            bass,a,b,c=[root+x for x in chords[symbol]]
            L=[48,50,52,46][section]+[0,3,5,-2,2,4,0,-5,1,3,6,0,2,1,-3,-6][i]
            if i==bars//4-1:
                L-=5
            arrangements[name]()
            bar+=1
    for track in tracks:
        active=set()
        for tick,msg in sorted(track):
            if msg[0]>>4==9:
                assert msg[1] not in active,(name,tick,msg)
                active.add(msg[1])
            elif msg[0]>>4==8:
                active.remove(msg[1])
        assert not active

arrangements=dict(portada=house,gabinete=workshop,mesa_recaudador=ledger,
                  mesa_coleccionista=glass,mesa_dueno=proprietor)

def vlq(t):
    data=[t&127]
    while t>>7:
        t >>= 7
        data.insert(0,128+(t&127))
    return bytes(data)

def midi(channels,turns):
    def chunk(events):
        t=0
        data=bytearray()
        for tick,event in sorted(events,key=lambda pair:pair[0]):
            data.extend(vlq(tick-t)+event)
            t=tick
        data.extend(vlq(end*turns-t)+bytes([255,47,0]))
        return b'MTrk'+pack('>I',len(data))+data
    top,bottom=map(int,meter.split('/'))
    meta=[(0,bytes([255,81,3])+tempo.to_bytes(3,'big')),
          (0,bytes([255,88,4,top,3 if bottom==8 else 2,36 if bottom==8 else 24,8])),
          (0,bytes([255,89,2,sf%256,int(key.endswith('minor'))]))]
    for i,name in enumerate([b'A',b'B',b"A'",b'C']):
        meta.append((i*end//4,bytes([255,6,len(name)])+name))
    data=b'MThd'+pack('>IHHH',6,1,len(channels)+1,q)+chunk(meta)
    for ch in channels:
        instrument,program,volume,pan,send=parts[ch]
        events=[(0,bytes([255,3,len(instrument)])+instrument.encode()),(0,bytes([192+ch,program]))]
        for cc,value in [(7,volume),(10,pan),(91,send)]:
            events.append((0,bytes([176+ch,cc,value])))
        for turn in range(turns):
            events.extend((t+end*turn,event) for t,event in tracks[ch])
        data+=chunk(events)
    return data

def rms(x):
    return np.sqrt(np.mean(np.square(x,dtype=float)))

def db(x):
    return 20*np.log10(x)

def render(folder,channels,target):
    mid=folder/'dos.mid'
    mid.write_bytes(midi(channels,2))
    raw=folder/'dos.raw'
    run([next((home/'fs').rglob('fluidsynth.exe')),'-ni','-R','1','-C','0',
         '-r',str(sr),'-g','0.45','-o','synth.reverb.room-size=0.72',
         '-o','synth.reverb.damp=0.45','-o','synth.reverb.level=0.38',
         '-F',raw,'-T','raw','-O','float',home/'MuseScore_General.sf2',mid],check=True)
    # La cola de sala de la primera vuelta continúa en la segunda.
    x=np.fromfile(raw,'<f4',count=2*n,offset=8*n).reshape(n,2)
    if name=='mesa_coleccionista':
        # Igualar la cola a la que precede al inicio real de la segunda vuelta.
        # El fundido de 80 ms solo afecta a la resonancia, sin cambiar el pulso.
        width=sr*80//1000
        tail=np.fromfile(raw,'<f4',count=2*width,offset=8*(n-width)).reshape(width,2)
        w=np.linspace(0,1,width,dtype='f')[:,None]
        x[-width:]+=(tail-x[-width:])*w*w*(3-2*w)
    x*=10**(target/20)/rms(x)
    mask=abs(x)>.48
    x[mask]=np.sign(x[mask])*(.48+.14*np.tanh((abs(x[mask])-.48)/.14))
    return x

def encode(path,x,label):
    cmd=[ff,'-v','error']
    run(cmd+['-f','f32le','-ar',str(sr),'-ac','2','-i','pipe:0','-c:a','libvorbis',
             '-q:a','8','-metadata','title='+title+' - '+label,
             '-metadata',f'BPM={bpm}','-metadata','KEY='+key,'-metadata','METER='+meter,path],
        input=x.tobytes(),check=True)
    y=np.frombuffer(check_output(cmd+['-i',path,'-f','f32le','pipe:1']),'<f4').reshape(-1,2)
    print(path.name,len(y),db(rms(y)),db(abs(y).max()),'salto',abs(y[-1]-y[0]))
    assert len(y)==n and not np.array_equal(y[:n//2],y[n//2:])
    return y

def export(folder):
    files=[folder/(name+'.ogg')]
    bed=encode(files[0],render(folder,base,-22),'Base')
    assert abs(db(rms(bed))+22)<1 and db(abs(bed).max())<-3
    if tension:
        b=folder/(name+'_tension.ogg')
        c=folder/(name+'_mezcla.ogg')
        layer=render(folder,tension,-26)
        while abs(bed+layer).max()>.82:
            layer*=.96
        risk=encode(b,layer,'Tension')
        mix=bed+risk
        print('Suma exacta',db(rms(mix)),db(abs(mix).max()))
        assert db(abs(mix).max())<-1
        preview=encode(c,mix,'Mezcla completa')
        assert db(abs(preview).max())<-1
        files.extend([b,c])
    for file in files:
        ((here if file.stem.endswith('_mezcla') else dest)/file.name).write_bytes(file.read_bytes())
    (here/(name+'.mid')).write_bytes(midi(base+tension,1))

if __name__=='__main__':
    for name in sys.argv[1:] or scores:
        compose()
        with TemporaryDirectory(dir=home) as tmp:
            export(Path(tmp))

