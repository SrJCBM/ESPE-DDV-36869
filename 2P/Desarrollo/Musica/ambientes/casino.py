"""Casino sin ventanas. Python 3.14, NumPy 2.5.4 y FFmpeg 7.1.4-Jellyfin.
Ejecutar casino.py con los cinco MP3 HQ de Freesound y tres WAV de VSCO 2 CE en ~/Music/Lum-I15/ambientes.
No descarga nada. El README de audio enlaza las fichas CC0.
"""
from pathlib import Path
from subprocess import check_output, run
from tempfile import TemporaryDirectory
import hashlib
import numpy as np

src = Path.home() / 'Music/Lum-I15/ambientes'
ff = Path(r'C:\Program Files\Jellyfin\Server\ffmpeg.exe')
dest = Path(__file__).resolve().parents[2] / 'juego/audio/recursos/ambientes/casino.ogg'
sr = 44100
N = 132 * sr
# Rutas relativas a https://cdn.freesound.org/previews/ y huellas de las tomas.
files = {
    'sala': ('635/635727_612689-hq.mp3','C5693BEB0F66304836744901F57737ABD3854A89C313436C23840E93FC4A0E6A'),
    'aire': ('215/215293_336074-hq.mp3','C6FCCB00C1AAA99A446597A7722371268F5501B1B2465A7C273D51C9E7525670'),
    'viga': ('618/618085_11204664-hq.mp3','89E7905E4BFBF145C125AE5D1B5963DB32784F9BC2B41DD9C4758447DA95623B'),
    'tabla': ('618/618083_11204664-hq.mp3','9C5E8B61631DAD9BAB9B328F2278C12FF7A224410CC71FFA89612F13A8F55BFE'),
    'piso': ('506/506664_4921277-hq.mp3','5DAFD36EDEDFA2DE484AC0445D454DA272439BE0C5AB5D18AA6554C64687B220'),
}

# https://github.com/sgossner/VSCO-2-CE/tree/master/Keys/Upright%20Piano
files.update({
    57: ('Player_dyn1_rr1_018.wav','01387CB5318C5ABF11410AE8E2F4EF6AA83EC03254B4BCCFE865ABA262A2E412'),
    69: ('Player_dyn1_rr1_024.wav','916C3EC2D61FB421E74FB4866EF75D3EF17E9D88E9DC858DA24159846489D33F'),
    81: ('Player_dyn1_rr1_030.wav','D3D47E12108098D25A490FBAC30CBBF29DFAC801BBEBD62B969CC1FE7A8342E5'),
})

def decode(path, filters='anull'):
    data = check_output([ff,'-v','error','-i',path,'-af',filters,'-ac','2',
                         '-ar',str(sr),'-f','f32le','pipe:1'])
    return np.frombuffer(data,'<f4').reshape(-1,2)

def take(key, speed, low, high):
    path = src / Path(files[key][0]).name
    return decode(path, f'aresample={sr},asetrate={round(sr*speed)},aresample={sr},'
                        f'highpass=f={low},lowpass=f={high},lowpass=f={high}')

def rms(x):
    return np.sqrt(np.mean(np.square(x,dtype=float)))

def db(value):
    return 20*np.log10(value)

def fade(n):
    t = np.linspace(0,1,n,dtype='f')[:,None]
    return t*t*(3-2*t)

def join(a,b,n):
    f = fade(n)
    return np.concatenate([a[:-n], a[-n:]*np.sqrt(1-f)+b[:n]*np.sqrt(f), b[n:]])

def room():
    # Se descartan los dos transitorios ajenos a la sala entre 33 y 43 s.
    x = take('sala',.71,32,440)
    def at(s):
        return round(sr*s/.71)
    x = join(x[at(.8):at(32.5)],x[at(44):at(120)],8*sr)
    # El final y el principio son muestras consecutivas de la misma toma.
    n = len(x)-N
    f = fade(n)
    y = x[:N].copy()
    y[:n] = x[N:]*np.sqrt(1-f)+x[:n]*np.sqrt(f)
    return y/rms(y)

def air():
    # Distintos solapes y velocidades evitan una cadencia mecánica.
    y = np.zeros((N,2),dtype='f')
    for i,(time,speed,level) in enumerate([(0,.96,.34),(23,1.04,.24),(45,.89,.32),
                                          (72,.98,.38),(94,1.08,.26),(114,.92,.29)]):
        x = take('aire',speed,39,230)[sr:-sr].copy()
        if i%2:
            x = x[:,::-1]
        x *= level/rms(x)
        f = fade(7*sr)
        x[:len(f)] *= f
        x[-len(f):] *= 1-f
        start = time*sr
        k = min(N-start,len(x))
        y[start:start+k] += x[:k]
        y[:len(x)-k] += x[k:]
    return y

def wood(y):
    # Segundo, toma, velocidad, panorama, pico relativo al RMS de sala, distancia.
    events = [
        (11.73,'tabla',.62,-.43,1.53,.6),
        (32.41,'viga',.77,.32,2.85,.45),
        (39.86,'piso',.45,.49,1.10,.95),
        (68.52,'viga',.56,-.20,2.02,.92),
        (86.17,'tabla',.85,.26,1.34,.48),
        (111.63,'piso',.36,-.36,1.5,.82),
        (117.28,'viga',.92,-.51,1.87,.38)]
    for time,key,speed,pan,peak,distance in events:
        x = take(key,speed,65,round(2100-950*distance)).copy()
        f = fade(round(.024*sr))
        x[:len(f)] *= f
        x[-len(f):] *= 1-f
        x *= peak/abs(x).max()
        start = round(time*sr)
        y[start:start+len(x)] += x*np.sqrt([1-pan,1+pan])
        # Reflexiones de la madera grabada en las dos paredes y al fondo.
        for i,(delay,gain) in enumerate([( .041,.31),(.079,.26),(.123,.18),(.178,.14),
                (.267,.115),(.324,.10),(.489,.072),(.563,.055),(.791,.035),(1.13,.018)]):
            k = start+round(sr*delay*(.85+distance*.42))
            y[k:k+len(x)] += (x[:,::-1] if i%2 else x)*gain*distance

def piano(y):
    # Ataques aislados, sin pulso fijo. Una segunda menor queda suspendida.
    # Tiempo, altura MIDI, intensidad relativa y posición estéreo.
    notes = [(5.7,57,.81,-.19),(8.91,64,.59,.12),(21.2,74,.48,.24),
             (28.6,69,.40,.09),(46.45,52,.77,-.25),(51.16,65,.59,.12),
             (53.91,64,.46,.04),(64.7,57,.66,-.18),(78.84,62,.72,-.12),
             (81.22,63,.38,.17),(96.73,69,.53,.08),(102.35,76,.36,.24),
             (109.84,53,.66,-.22),(123.1,64,.47,.12),(127.29,57,.59,-.22)]
    cache = {}
    for t,key,level,pan in notes:
        if key not in cache:
            source = min((57,69,81),key=lambda k: abs(k-key))
            x = take(source,2**((key-source)/12),72,1750).copy()
            x[:441] *= fade(441)
            x[-sr:] *= 1-fade(sr)
            x /= rms(x[:sr])
            cache[key] = x
        x = cache[key]*level*np.sqrt([1-pan,1+pan])
        # La cola de la última nota cruza el inicio. Solo se retardan tomas reales.
        for j,(delay,gain) in enumerate([(0,1),(.039,.31),(.082,.27),(.154,.23),
                (.217,.18),(.302,.14),(.415,.11),(.594,.09),(.73,.07),
                (.946,.055),(1.234,.043),(1.61,.031),(2.09,.018)]):
            pos = round((t+delay)*sr)%N
            n = min(len(x),N-pos)
            reflected = x[:,::-1] if j%2 else x
            y[pos:pos+n] += gain*reflected[:n]
            y[:len(x)-n] += gain*reflected[n:]

def main():
    for name,digest in files.values():
        path = src/Path(name).name
        assert hashlib.sha256(path.read_bytes()).hexdigest().upper()==digest, name
    y = room()+air()
    wood(y)
    piano(y)
    y *= 10**(-30.55/20)/rms(y)
    # Seleccionar una unión discreta en el lecho continuo antes del primer evento.
    jump = abs(np.diff(y[:2*sr],axis=0)).max(axis=1)
    cut = sr+1+np.argmin(jump[sr:])
    y = np.roll(y,-cut,axis=0)
    with TemporaryDirectory(dir=src) as tmp:
        out = Path(tmp)/dest.name
        run([ff,'-v','error','-f','f32le','-ar',str(sr),'-ac','2','-i','pipe:0',
             '-c:a','libvorbis','-q:a','8','-metadata','title=Casino sin ventanas - El piano del fondo',out],
            input=y.astype('<f4').tobytes(),check=True)
        x = decode(out)
        level,peak = db(rms(x)),db(abs(x).max())
        delta = abs(x[0]-x[-1]).max()
        around = np.vstack([x[-sr//4:],x[:sr//4]])
        normal = np.percentile(abs(np.diff(around,axis=0)),99)
        print(len(x),len(x)/sr,'s RMS',level,'pico',peak,'salto',delta,'p99',normal,
              'RMS antes/despues',db(rms(x[-sr//4:])),db(rms(x[:sr//4])))
        assert len(x)==N and abs(level+30)<=1 and peak<-12 and delta<normal
        dest.parent.mkdir(parents=True,exist_ok=True)
        dest.write_bytes(out.read_bytes())

if __name__=='__main__':
    main()

