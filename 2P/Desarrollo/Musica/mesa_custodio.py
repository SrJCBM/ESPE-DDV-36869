"""La cadena bajo la mesa · Custodio, sol menor, 6/8, negra = 80.
Ejecutar con Python y NumPy. Mismo entorno que exploracion.py:
~/Music/Lum-I15/MuseScore_General.sf2 y FluidSynth portátil bajo fs/.
Las cinco primeras pistas son la base. Las otras tres se suman al subir el riesgo.
"""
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
end = 64 * 3 * q
n = end * sr * 3 // (4 * q)
rng = Random(17042)
# Programa GM desde cero, volumen, panorama, envío a sala
parts = [
    ('Contrabajo',43,87,61,42), ('Campanas tubulares',14,68,76,83),
    ('Piano',0,92,51,45), ('Violonchelo',42,73,72,51),
    ('Riesgo - pizzicato',45,87,47,33), ('Riesgo - tremolo',44,56,74,59),
    ('Riesgo - timbales',47,72,63,46), ('Piano - respuesta',0,92,51,45)]
base, tension = (0,1,2,3,7), range(4,7)
tracks = [[] for _ in parts]

def play(ch, bar, eighth, pitch, length, strength):
    start = round((6*bar+eighth)*q/2) + 24 + rng.randint(-11,11)
    stop = min(end-12,start+round(length*q/2)+rng.randint(-8,8))
    events = tracks[ch]
    events.extend([(start,bytes([144+ch,pitch,strength+rng.randint(-3,3)])),
                   (stop,bytes([128+ch,pitch,0]))])
    if ch in (0,3,5) and length>2:
        for fraction,cc in [(0,91),(.25,107),(.55,116),(.8,104),(.97,90)]:
            events.append((start+round(fraction*(stop-start)),bytes([176+ch,11,cc])))

# Bajo, voicing de piano. Descenso cromático del bajo en la primera llamada.
voicings = {
 'g':(31,50,58,65), 'z':(30,50,58,67), 'f':(29,50,57,65),
 'e':(28,52,58,67), 'b':(34,53,62,69), 'c':(36,51,58,67),
 'E':(39,55,58,62), 'a':(33,51,55,60), 'D':(38,54,60,69),
 's':(38,55,60,69), 'd':(38,53,57,60), 'F':(29,53,57,63),
 'x':(32,51,60,67), 'v':(38,55,58,62), 'h':(35,53,62,67)}
sections = ['gzfe Ec sD gbhc EavD', 'EbcF bfeg cxgE casD',
            'gzgf eacD Ebhc xasD', 'vcEa dbFf gecx avsD']
# Frases de dos compases. Un punto equivale a una corchea de silencio.
phrases = [
 ['D--A-B G-----','..F-A- B--G--','E---D- C-B-G-','A--G-- #---..',
  '...B-D F--D--','G----- E--D-C','B---G- A-C-E-','D----- ......'],
 ['G-B-D- A---F-','E--G-- A-C---','D---B- A--F--','G--B-- D-----',
  'C---.. X-C-B-','G-D--- E--D--','..G-E- C---A-','G----- #-----'],
 ['....D- B-A-G-','B--D-- A---F-','G-E--- C--A--','B-C-E- D---..',
  'G--D-E F-D---','..B-G- C--E--','X---G- E-C-A-','D--C-- A-#---'],
 ['B---G- E-----','D--B-- C-----','...F-A D---B-','A--C-- F-----',
  'G-D-B- G---..','E-C--- X---G-','A---C- D--B--','G---A- #-----']]
keys = dict(F=41,G=43,X=44,A=45,B=46,C=48,D=50,E=51)
keys['#']=42
# Cada llamada deja sitio a una respuesta del arco.
bells = {
 0:[(0,62),(4,67)],2:[(3,65)],4:[(0,63)],7:[(3,62)],
 9:[(0,65)],12:[(1,67),(4,62)],15:[(0,57)],
 16:[(3,58)],18:[(2,60)],21:[(0,62),(3,57)],24:[(0,67)],
 25:[(4,68)],27:[(3,67)],30:[(0,60)],31:[(2,57)],
 32:[(0,67),(3,62)],34:[(1,58)],36:[(0,64)],38:[(3,63)],
 39:[(2,62)],42:[(0,67)],43:[(4,60)],44:[(1,63)],47:[(0,62)],
 49:[(3,60)],52:[(0,65)],54:[(3,63)],56:[(0,62),(4,58)],
 59:[(3,60)],61:[(0,58)],63:[(1,57)]}

for section, progression in enumerate(sections):
    harmony = progression.replace(' ','')
    assert len(harmony)==16
    for i,symbol in enumerate(harmony):
        bar = 16*section+i
        low,u,m,t = voicings[symbol]
        level = [49,47,52,46][section]+[1,4,2,-3,3,6,1,-5,0,2,4,6,3,0,-2,-6][i]
        split = i in ([2,5,10,13],[3,7,9],[1,4,6,9,12,14],[2,8,11])[section]
        play(0,bar,0,low,3.35 if split else 5.63,level+5)
        if split:
            play(0,bar,4,low+12,1.58,level-4)
        for pos,key in bells.get(bar,[]):
            play(1,bar,pos,key,5.2 if pos==0 else 3.6,level-(5 if pos else 0))
        pattern = [(1,2,3.05),(.1,3,3.1),(2,1,4),(1,1.08,3),
                   (3,1,2),(.1,2,4),(1,3,3.08),(2,2.07,2.16)]
        times = pattern[(i+section*3+i//4)%8]
        for j,(pos,key) in enumerate(zip(times,(u,m,t))):
            if j==2 and i in (7,15):
                continue
            play(2,bar,pos,key,5.75-pos,level-2+j)
        if i in (1,6,10,14) and section!=3:
            play(2,bar,4.5,m+12,1.25,level-9)
        # Las cadenas: grupos de corcheas que se desplazan hacia contratiempo.
        pulse = [(0,2,3,5),(0,1,3,4,5),(0,2,3.5,5),(0,1.5,3,4.5),
                 (0,1,2,3,5),(0,2,3,4,5),(0,1.5,3,4,5),(0,3,5)]
        for j,pos in enumerate(pulse[(i+section+i//4)%8]):
            pitch = [low+12,m,u,m,t][j] if pos!=3 else u
            play(4,bar,pos,pitch,.68,level+(9 if pos in (0,3) else -1))
        play(5,bar,.08 if i%4!=3 else 1.5,m,5.57 if i%4!=3 else 4,level-7)
        if i%4 in (1,2):
            play(5,bar,2.05,t,3.6,level-12)
        if i%4!=1:
            play(6,bar,0,low if low>=36 else low+12,1.85,level+3)
        if i in (3,6,11,14,15):
            play(6,bar,4.5,38,1.18,level-4)
    for p,phrase in enumerate(phrases[section]):
        phrase=phrase.replace(' ','')
        assert len(phrase)==12
        for i,k in enumerate(phrase):
            if k not in keys:
                continue
            j=i+1
            while j<12 and phrase[j]=='-':
                j+=1
            # Dos respuestas del piano en el registro alto en cada sección.
            piano = p in [(1,6),(0,5),(3,4),(2,6)][section]
            play(7 if piano else 3,section*16+2*p,i,keys[k]+(24 if piano else 0),
                 j-i-.19,51+min(i,12-i)-(5 if p==7 else 0))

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
    meta=[(0,bytes.fromhex(h)) for h in ('ff51030b71b0','ff580406032408','ff5902fe01')]
    for i,name in enumerate([b'A',b'B',b"A'",b'C']):
        meta.append((i*end//4,bytes([255,6,len(name)])+name))
    data=b'MThd'+pack('>IHHH',6,1,len(channels)+1,q)+chunk(meta)
    for ch in channels:
        name,program,volume,pan,send=parts[ch]
        events=[(0,bytes([255,3,len(name)])+name.encode()),(0,bytes([192+ch,program]))]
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
    x*=10**(target/20)/rms(x)
    mask=abs(x)>.48
    x[mask]=np.sign(x[mask])*(.48+.14*np.tanh((abs(x[mask])-.48)/.14))
    return x

def encode(path,x,label):
    cmd=[ff,'-v','error']
    run(cmd+['-f','f32le','-ar',str(sr),'-ac','2','-i','pipe:0','-c:a','libvorbis',
             '-q:a','8','-metadata','title=La cadena bajo la mesa - '+label,
             '-metadata','BPM=80','-metadata','KEY=G minor','-metadata','METER=6/8',path],
        input=x.tobytes(),check=True)
    y=np.frombuffer(check_output(cmd+['-i',path,'-f','f32le','pipe:1']),'<f4').reshape(-1,2)
    print(label,len(y),db(rms(y)),db(abs(y).max()),'salto',abs(y[-1]-y[0]))
    assert len(y)==n and not np.array_equal(y[:n//2],y[n//2:])
    return y

def export(folder):
    a=folder/'mesa_custodio.ogg'
    b=folder/'mesa_custodio_tension.ogg'
    c=folder/'mesa_custodio_mezcla.ogg'
    bed=encode(a,render(folder,base,-22),'Base')
    assert abs(db(rms(bed))+22)<1 and db(abs(bed).max())<-3
    layer=render(folder,tension,-26)
    # Reserva para el códec y para la entrada a plena ganancia.
    while abs(bed+layer).max()>.82:
        layer*=.96
    risk=encode(b,layer,'Tension')
    mix=bed+risk
    print('Suma exacta',db(rms(mix)),db(abs(mix).max()))
    assert db(abs(mix).max())<-1
    preview=encode(c,mix,'Mezcla completa')
    assert db(abs(preview).max())<-1
    for file in (a,b,c):
        ((here if file==c else dest)/file.name).write_bytes(file.read_bytes())
    (here/'mesa_custodio.mid').write_bytes(midi((*base,*tension),1))

if __name__=='__main__':
    with TemporaryDirectory(dir=home) as tmp:
        export(Path(tmp))

