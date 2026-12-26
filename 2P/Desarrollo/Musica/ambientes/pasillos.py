"""Pasillos de la Casa. Python 3.14, NumPy y FFmpeg 7.1.4-Jellyfin.
Ejecutar pasillos.py con los MP3 públicos HQ de Freesound en
~/Music/Lum-I15/ambientes. Opcionalmente indicar los jefes como argumentos.
Sin descargas. URL de cada toma: https://cdn.freesound.org/previews/{id[:3]}/{archivo}
"""
import sys
import hashlib
from pathlib import Path
from subprocess import run, check_output
from tempfile import TemporaryDirectory
from functools import lru_cache
import numpy as np

SRC = Path.home() / 'Music/Lum-I15/ambientes'
OUT = Path(__file__).resolve().parents[2] / 'juego/audio/recursos/ambientes'
FF = Path(r'C:\Program Files\Jellyfin\Server\ffmpeg.exe')
SR = 44100
N = 96*SR
FILES = {
    'madera': ('618085_11204664-hq.mp3','89E7905E4BFBF145C125AE5D1B5963DB32784F9BC2B41DD9C4758447DA95623B'),
    'pendulo': ('797574_13973196-hq.mp3','EC473FC3B16CB66B469AE7E135DB35FBFFD17E1B8B1BE6FCA6F87595CD20280A'),
    'campanas': ('454855_8031303-hq.mp3','757168E1EE543BF46AF0DBA657335F2E328668B19F0DB8ABFBCB6E355CB6E8E4'),
    'cuentas': ('449440_7769478-hq.mp3','7FCB568F22368FEB9DB697BA78DD458DCC70EB4B1323B753DF2499074779E3AF'),
    'papel': ('856497_13504080-hq.mp3','DBFBF120D9B6A09C64A8DF9E7292EAD6A10CCB77417990ADB4A058F845AF907B'),
    'monedas': ('631599_1166611-hq.mp3','6ABD97359FC7AD5745E5C079ACFF54C269FE566BD8C4FC9BD785F94C81F5841F'),
    'copa': ('170335_266678-hq.mp3','BD5961EF6BF3A3BADD468FFD1C50F88CD219DB5C2B0243AA0983749BC4FB98EF'),
    'vitrina': ('191948_2326086-hq.mp3','0A8601B8A287851F66CB85D74CD944978F5C5EA2A5DE1EE0D58D6A8452AB6467'),
    'verja': ('621168_11270292-hq.mp3','E703DF518998F387670290246F6294327D2029D051EABDF10F35B3CA25073938'),
    'marmol': ('788712_16827643-hq.mp3','ED19BF74A1CA3A2BB0E6D466ACCB51125FC0044FFCA0812F10ECC03D4BBF57E6'),
    'viento': ('840120_6089768-hq.mp3','2578B92A2F980BCCF94270133DEA51049D1DF13DD71A274F83FA7E46C9A16F6B'),
    'cristal': ('189318_71257-hq.mp3','5C974D04F97290127E995F2D2E86BF70909C3A108C771B434A4F6A88927FC98F'),
}

def rms(x):
    return np.sqrt(np.mean(np.square(x,dtype=float)))

def db(x):
    return 20*np.log10(x)

def fade(n):
    t = np.linspace(0,1,n,dtype='f')[:,None]
    return t*t*(3-2*t)

@lru_cache(maxsize=8)
def source(name, low, high):
    file,digest = FILES[name]
    path = SRC/file
    assert hashlib.sha256(path.read_bytes()).hexdigest().upper()==digest
    filters = f'highpass=f={low},lowpass=f={high},lowpass=f={high}'
    data = check_output([FF,'-v','error','-i',path,'-af',filters,
                         '-ar',str(SR),'-ac','2','-f','f32le','-'])
    return np.frombuffer(data,'<f4').reshape(-1,2)

def clip(name,start,end,rate,low,high):
    raw = source(name,low,high)[round(start*SR):round(end*SR)]
    # Reproducción a otra velocidad, sin osciladores ni generadores de ruido.
    if rate==1:
        return raw.copy()
    out = np.empty((round(len(raw)/rate),2),dtype='f')
    for pos in range(0,len(out),SR):
        span = out[pos:pos+SR]
        idx = np.arange(pos,pos+len(span))*rate
        j = np.minimum(idx.astype(int),len(raw)-2)
        span[:] = raw[j]+(raw[j+1]-raw[j])*(idx-j)[:,None]
    return out

def circle(x):
    n = len(x)-N
    assert 0<n<N
    f = fade(n)
    y = x[:N].copy()
    y[:n] = x[N:]*np.sqrt(1-f)+y[:n]*np.sqrt(f)
    return y/rms(y)

def place(y,t,x):
    pos = round(t*SR)%N
    n = min(len(x),N-pos)
    y[pos:pos+n] += x[:n]
    if n<len(x):
        y[:len(x)-n] += x[n:]

def event(y,t,key,start,end,rate,level,pan,band,depth=.6,edges=(.014,.075)):
    x = clip(key,start,end,rate,*band)
    a,b = [min(len(x)//2,max(2,round(s*SR))) for s in edges]
    x[:a] *= fade(a)
    x[-b:] *= 1-fade(b)
    x *= level/np.max(np.abs(x))
    x *= np.sqrt([1-pan,1+pan])
    place(y,t,x)
    # Ecos cortos en las paredes y reflexiones distantes de la misma toma.
    for j,(delay,gain) in enumerate([(.032,.34),(.061,.26),(.105,.22),(.154,.19),
            (.227,.155),(.312,.13),(.402,.11),(.546,.084),(.72,.066),(.97,.04),(1.34,.022)]):
        place(y,t+delay*(.74+depth*.48),(x[:,::-1] if j%2 else x)*gain*depth*.51)

def blank():
    return np.zeros((N,2),dtype='f')

def custodio():
    y = blank()
    # 32 oscilaciones completas. Cada extremo conserva un golpe distinto de la toma.
    for i in range(64):
        center = 39.73+(i%36)*.9925
        side = 1 if i%2 else -1
        level = np.interp(i,[0,9,17,23,37,45,54,64],[1.66,2.05,1.42,1.82,1.34,1.95,1.54,1.66])
        event(y,.48+i*1.5,'pendulo',center-.22,center+.53,.68,level,.17*side,(125,2280),.26)
    for t,a,b,s,v in [(1.03,16.42,20.56,.69,.31),(23.67,24.4,28.7,.73,.39),
                      (57.34,15.8,23.3,.69,.46),(81.25,5.63,12.2,.7,.36)]:
        event(y,t,'campanas',a,b,s,v,-.31,(115,970),1.12,(.62,2.26))
    return y

def recaudador():
    y = blank()
    # El movimiento del tablero y el roce de las hojas dejan pausas entre cuentas.
    for j,t in enumerate([5.06,21.6,34.8,44.55,62.82,78.44,91.83]):
        event(y,t,'madera',.09,1.79,[.85,.61,.72,.54][j%4],0.69,
              -.2 if j%2 else .24,(135,1250),.28,(.11,.4))
    for j,t in enumerate([3.88,13.48,24.92,41.13,54.04,70.1,83.66,93.96]):
        event(y,t,'papel',1.77,3.06,[.66,.5,.72][j%3],1.05,-.23,(160,2620),.24,(.14,.21))
    # Recreación de un ábaco con ráfagas cortas de cuentas reales.
    beads = [2.06,2.53,2.98,3.99,4.25,6.68,9.44,9.93,10.47,11.27]
    for j,(t,pattern) in enumerate([(.72,[0,.20,.46,.86]),(8.2,[0,.24,.69]),(16.8,[0,.38]),
            (27.62,[0,.19,.67,.94,1.21]),(47.86,[0,.57,.79]),(56.21,[0,.23,.55,1.59]),
            (74.72,[0,.33]),(87.41,[0,.21,.44,.93])]):
        for i,dt in enumerate(pattern):
            center = beads[(j*3+i)%len(beads)]
            event(y,t+dt,'cuentas',center-.017,center+.034,.31+.035*((i+j)%4),
                  1.83 if i==0 else 1.53,-.37+.08*i,(270,5400),.21,(.005,.027))
    for t,a,b,s in [(9.8,.13,.82,.83),(31.44,1.8,3.06,.78),(51.8,.15,.82,.65),
                    (67.29,1.85,3.09,1.04),(89.62,.14,.84,.94)]:
        event(y,t,'papel',a,b,s,2.28,.19,(95,4900),.35)
    for t,a,b,s in [(1.96,8.16,9.05,.88),(19.5,3.28,4.49,.82),(38.9,6.72,7.69,.94),
                    (60.36,8.16,9.07,.76),(81.28,4.45,5.64,.88)]:
        event(y,t,'monedas',a,b,s,1.83,.35,(220,4000),.34)
    return y

def coleccionista():
    y = blank()
    for t,a,b,s,p in [(2.12,.41,1.82,.88,-.22),(10.7,.33,2.81,.79,-.38),(37.42,2.97,5.29,.72,.41),
                      (63.8,1.47,2.9,.64,.24),(86.22,3.74,5.27,.9,-.25)]:
        event(y,t,'vitrina',a,b,s,1.18,p,(164,2370),.34)
    for t,a,s,p,v in [(.78,.29,.56,-.34,1.13),(20.7,3.75,.59,.15,1.0),
                     (40.09,16.30,.73,.4,1.54),(58.23,8.54,.53,.25,1.04),
                     (74.41,31.42,.62,-.42,1.16),(88.21,12.28,.7,-.29,1.34)]:
        event(y,t,'cristal',a-.093,a+2.71,s,v,p,(260,5100),.94,(.016,.51))
    for t,s,p in [(4.65,.51,.2),(25.2,.52,-.31),(45.02,.48,-.19),(68.85,.51,-.38),(91.22,.47,.18)]:
        event(y,t,'copa',.55,2.53,s,.21,p,(260,1650),.47,(.89,1.26))
    # Colas sin el golpe inicial. Apenas vibran tras el movimiento de la vitrina.
    for j,t in enumerate([95.0,8.7,15.6,32.61,42.8,52.03,61.5,78.4,84.91]):
        a = [.36,3.82,8.61][j%3]
        event(y,t,'cristal',a,a+2.09,[.44,.49,.54][j%3],.36,
              .22 if j%2 else -.32,(160,3400),.82,(.26,1.24))
    return y

def dueno():
    y = blank()
    wind = circle(clip('viento',46,156,.94,89,1760))
    for t0,t1,a,b in [(0,16,.44,.87),(16,34,.87,.34),(34,59,.34,1.16),
                      (59,78,1.16,.48),(78,88,.48,.78),(88,96,.78,.44)]:
        region = wind[t0*SR:t1*SR]
        region *= a+(b-a)*fade(len(region))
    y += wind
    for t,a,b,s,p in [(2.23,7.55,8.69,.84,-.31),(5.55,1.91,3.77,.8,-.46),(28.47,7.55,10.21,.73,.15),
                      (61.23,4.32,6.18,.84,.4),(84.91,10.98,12.58,.77,-.27)]:
        event(y,t,'marmol',a,b,s,4.55,p,(70,3200),.81)
    for t,a,b,s,p in [(.51,33.44,34.7,.74,.26),(15.6,33.3,34.85,.69,.33),(39.37,43.36,45.75,.72,-.3),
                      (70.72,35.92,37.83,.68,.15),(90.72,44.13,45.35,.81,.35)]:
        event(y,t,'verja',a,b,s,4.9,p,(180,3200),.97,(.14,.32))
    return y

def export(name,make):
    y = make()
    # Compresión estéreo enlazada. Anticipar transitorios sin alterar el panorama.
    block = 441
    peaks = np.max(abs(y.reshape(-1,block,2)),axis=(1,2))
    env = np.maximum.reduce([np.roll(peaks,k)*(1-abs(k)/16) for k in range(-4,15)])
    gain = np.minimum(1,(.63/np.maximum(env,.001))**.63)
    gain = sum(np.roll(gain,k) for k in range(-2,3))/5
    y *= np.interp(np.arange(N)/block,np.arange(len(gain)),gain,period=len(gain))[:,None]
    for _ in range(4):
        y *= 10**(-30.1/20)/rms(y)
        # Redondear solo los picos aislados, con la misma ganancia en ambos canales.
        peak = np.max(abs(y),axis=1)
        hot = peak>.155
        y[hot] *= ((.155+.055*np.tanh((peak[hot]-.155)/.055))/peak[hot])[:,None]
    # El empalme queda dentro de una región continua, lejos de ataques.
    offset = 0
    window = y[offset:offset+SR//5]
    cut = offset+1+int(np.argmin(abs(np.diff(window,axis=0)).max(axis=1)
                          + .08*abs(window[1:]).max(axis=1)))
    y = np.roll(y,-cut,axis=0)
    with TemporaryDirectory(dir=SRC) as folder:
        file = Path(folder)/('pasillo_'+name+'.ogg')
        run([FF,'-v','error','-f','f32le','-ar',str(SR),'-ac','2','-i','pipe:0',
             '-c:a','libvorbis','-q:a','8',file],input=y.astype('<f4').tobytes(),check=True)
        raw = check_output([FF,'-v','error','-stream_loop','1','-i',file,'-f','f32le','-'])
        both = np.frombuffer(raw,'<f4').reshape(-1,2)
        x = both[:N]
        assert np.array_equal(x,both[N:]) and not np.array_equal(x[:N//2],x[N//2:])
        level,peak = db(rms(x)),db(abs(x).max())
        edge = both[N-SR//4:N+SR//4]
        jump = abs(x[0]-x[-1]).max()
        p99 = np.percentile(abs(np.diff(edge,axis=0)),99)
        print(name,len(x),level,peak,'salto',jump,'p99',p99,flush=True)
        assert abs(level+30)<=1 and peak<-12 and jump<p99
        OUT.mkdir(exist_ok=True)
        (OUT/file.name).write_bytes(file.read_bytes())
    source.cache_clear()

if __name__ == '__main__':
    scores = dict(custodio=custodio,recaudador=recaudador,coleccionista=coleccionista,dueno=dueno)
    for name in sys.argv[1:] or scores:
        export(name,scores[name])

