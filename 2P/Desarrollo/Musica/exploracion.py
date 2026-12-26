"""El reloj sin esfera · La Última Mesa. Ejecutar con Python y NumPy.
Banco MuseScore_General.sf2 y FluidSynth portátil descomprimido en
~/Music/Lum-I15/fs (el SF2 va en ~/Music/Lum-I15). FFmpeg de Jellyfin.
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
out = here.parent / 'juego/audio/recursos/musica/exploracion.ogg'
q, sr = 480, 44100
end = 64 * 3 * q
n = end * sr * 4 // (5 * q)
rng = Random(17041)
# Bajo y tres voces interiores. El semitono mi-fa cambia de registro al volver.
chords = dict(
 d=(38,53,57,64), j=(37,53,57,62), f=(36,53,57,64),
 g=(43,53,58,62), b=(34,53,57,62), a=(33,52,55,61),
 e=(40,50,55,58), s=(33,52,55,62), c=(36,52,58,62),
 h=(41,52,57,60), x=(39,51,55,62), m=(45,52,57,60),
 u=(35,53,57,62), k=(42,52,57,62), l=(43,51,58,63),
 t=(41,50,57,65), r=(40,52,55,61), v=(33,53,57,62))
sections = ['djfb geas dtug bxsa'.replace(' ',''),
            'bhcg lxba gchm bxra'.replace(' ',''),
            'dfub gkge thcb leva'.replace(' ',''),
            'glxb htme bgxg evsa'.replace(' ','')]
# Cada grupo describe dos compases en corcheas. Guion prolonga, punto respira.
# Los grados se escriben a altura real, do central = 60.
lines = [
 ['..E-F--A G-E-', 'D---..C-E---','...B-A-G F---','E--D--#---..',
  '.A--E-F-D---','..D-F-G-B-A-','H---A--F G--E','D-----......'],
 ['R--Q--H-A---','..G-E-D-F---','..X--G-B-H--','A---G-E-#---',
  'D-G---.B A-G-','E---..C-D-E-','F--D--X--G--','E-----......'],
 ['....A-E-F--G','A--H--R-Q---','B---A--D E--F','G--F--D-----',
  '..R-Q-H-A---','G-E---F-D---','X--D--..B-G-','F---E-#-----'],
 ['.B--G--D....','X---..D-F---','A--E--F--D--','C---..B-----',
  '..F-D---G--B','G---X-D-----','....E-F-A--G','D---#-------']]
pitch = dict(B=58,C=60,D=62,E=64,F=65,G=67,A=69,H=70,Q=72,R=74,X=63)
pitch['#'] = 61
tracks = [[] for _ in range(5)]
def note(ch, bar, beat, key, length, vel):
    start = round((3*bar+beat)*q) + rng.randint(-12,13) + 23
    stop = min(end-8,start+round(length*q)+rng.randint(-12,10))
    tracks[ch].extend([(start,bytes([144+ch,key,vel+rng.randint(-4,4)])),
                       (stop,bytes([128+ch,key,0]))])

for section, harmony in enumerate(sections):
    for i, symbol in enumerate(harmony):
        bar = section*16+i
        bass,*inner = chords[symbol]
        swell = [0,3,6,2,4,1,-3,-6,1,5,8,5,2,0,-4,-7][i]
        level = [47,50,49,44][section]+swell
        note(0,bar,0,bass,2.68 if i%3 else 1.85,level+5)
        # Acordes abiertos, balanceo desplazado y silencios en las cadencias
        pattern = [(0.51,1.02,1.54),(1,1.04,2.03),(.48,1.48,1.51),
                   (.96,1.01,1.07),(.52,2,1.01),(.02,.53,1.52)]
        times = pattern[(i+section*2+i//4)%6]
        for j,(t,key) in enumerate(zip(times,inner)):
            if i in (7,15) and j==2:
                continue
            note(0,bar,t,key,2.84-t,level-5+j*2)
        if section in (1,2) or i in (0,4,8,12,14,15):
            note(2,bar,.07,bass+12,2.77,level-9)
        if (i+section)%4 in (1,2) and i<14:
            note(3,bar,1.51,inner[1]+12,1.3,level-8)
            if section!=3:
                note(3,bar,2.49,inner[2]+12,1.7,level-13)
    for p,phrase in enumerate(lines[section]):
        phrase = phrase.replace(' ','')
        assert len(phrase)==12, phrase
        solo = p in [{2,3,5,6},{0,1,4,5,6},{0,1,3,5,7},{0,1,4,5}][section]
        for i,s in enumerate(phrase):
            if s not in pitch:
                continue
            j=i+1
            while j<12 and phrase[j]=='-':
                j+=1
            key=pitch[s]
            bar=section*16+p*2
            vel=[52,56,54,48][section]+min(i,12-i)-(6 if p==7 else 0)
            if solo:
                # Violonchelo una octava más abajo. Dejar respirar cada frase.
                gap = .18 if j==12 or phrase[j]=='.' else .065
                note(1,bar,i/2,key-12,(j-i)/2-gap,vel-3)
                (start,_),(stop,_) = tracks[1][-2:]
                for fraction,expression in [(0,98),(.15,110),(.36,118),(.78,113),(.96,99)]:
                    tick = start + round((stop-start)*fraction)
                    tracks[1].append((tick,bytes([177,11,expression])))
                if j-i>=3:
                    tracks[1].extend([(start+(stop-start)//3,bytes([177,1,9])),
                                      (stop,bytes([177,1,0]))])
            else:
                note(4,bar,i/2,key+12,(j-i)/2-.085,vel)
            if solo and j-i>=4 and p%2==0:
                note(4,bar,i/2+.52,key+12,1.3,vel-17)

def vlq(t):
    data=[t&127]
    while t>>7:
        t >>= 7
        data.insert(0,128+(t&127))
    return bytes(data)

def midi(turns):
    duration=end*turns
    def chunk(events):
        t=0
        data=bytearray()
        for tick,event in sorted(events,key=lambda pair:pair[0]):
            data.extend(vlq(tick-t)+event)
            t=tick
        data.extend(vlq(duration-t)+bytes([255,47,0]))
        return b'MTrk'+pack('>I',len(data))+data
    meta=[(0,bytes.fromhex(h)) for h in ('ff51030c3500','ff580403021808','ff5902ff01')]
    for i,name in enumerate([b'A',b'B',b"A'",b'C']):
        meta.append((i*end//4,bytes([255,6,len(name)])+name))
    data=b'MThd'+pack('>IHHH',6,1,6,q)+chunk(meta)
    for ch,(program,volume,pan) in enumerate([(0,100,55),(42,76,76),(48,53,63),
                                               (46,80,40),(0,97,60)]):
        events=[(0,bytes([192+ch,program]))]
        for cc,value in [(7,volume),(10,pan),(91,55)]:
            events.append((0,bytes([176+ch,cc,value])))
        for turn in range(turns):
            events.extend((t+end*turn,event) for t,event in tracks[ch])
        data+=chunk(events)
    return data

def rms(x):
    return np.sqrt(np.mean(np.square(x,dtype=float)))

def db(x):
    return 20*np.log10(x)

def render(folder):
    mid=folder/'dos.mid'
    mid.write_bytes(midi(2))
    raw=folder/'dos.raw'
    run([next((home/'fs').rglob('fluidsynth.exe')),'-ni','-R','1','-C','0',
         '-r',str(sr),'-g','0.45','-o','synth.reverb.room-size=0.72',
         '-o','synth.reverb.damp=0.45','-o','synth.reverb.level=0.38',
         '-F',raw,'-T','raw','-O','float',home/'MuseScore_General.sf2',mid],check=True)
    # Solo la segunda vuelta, con el ambiente que dejó la primera.
    x=np.fromfile(raw,'<f4',count=2*n,offset=8*n).reshape(n,2)
    x*=10**(-22/20)/rms(x)
    print('Pico antes de masterizar',db(abs(x).max()))
    # Rodilla suave únicamente sobre transitorios fuertes
    mask=abs(x)>.48
    x[mask]=np.sign(x[mask])*(.48+.14*np.tanh((abs(x[mask])-.48)/.14))
    temp=folder/'exploracion.ogg'
    cmd=[ff,'-v','error']
    run(cmd+['-f','f32le','-ar',str(sr),'-ac','2','-i','pipe:0','-c:a','libvorbis',
             '-q:a','7','-metadata','title=El reloj sin esfera','-metadata','BPM=75',
             '-metadata','KEY=D minor','-metadata','METER=3/4',temp],
        input=x.tobytes(),check=True)
    y=np.frombuffer(check_output(cmd+['-i',temp,'-f','f32le','pipe:1']),'<f4').reshape(-1,2)
    level,peak=db(rms(y)),db(abs(y).max())
    print(len(y),level,peak,'salto',abs(y[-1]-y[0]),'RMS borde',db(rms(y[:1000])))
    assert len(y)==n and abs(level+22)<1 and peak<-3
    assert not np.array_equal(y[:n//2],y[n//2:])
    out.parent.mkdir(parents=True,exist_ok=True)
    out.write_bytes(temp.read_bytes())
    here.joinpath('exploracion.mid').write_bytes(midi(1))

if __name__=='__main__':
    with TemporaryDirectory(dir=home) as tmp:
        render(Path(tmp))

