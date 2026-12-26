"""Efectos I15. Python 3.14 + NumPy y FFmpeg 7.1.4-Jellyfin.
Ejecutar efectos.py con las fuentes CC0 del README en ~/Music/Lum-I15.
Freesound: MP3 HQ en efectos/ o ambientes/. Kenney: efectos/Kenney/Audio/.
Lee los WAV anteriores para medirlos. Solo escribe en recursos/efectos/.
--escucha guarda ejemplos concatenados fuera del proyecto.
"""
from pathlib import Path
from functools import lru_cache
import wave
import hashlib
import sys
import subprocess as sp
import numpy as np

home = Path.home()/'Music/Lum-I15'
ff = Path(r'C:\Program Files\Jellyfin\Server\ffmpeg.exe')
res = Path(__file__).resolve().parents[2]/'juego/audio/recursos'
out = res/'efectos'
sr = 44100
assets = {
    'timbre': ('efectos/685111_13673198-hq.mp3','20A6EE14012A194A53107E5D07E233DD986D87B146474A782DCE2F1B6869716E'),
    'ceramica': ('efectos/763616_9616576-hq.mp3','EA285019852D6019AEFBABFA026D5E308A31417913E4072EB365C4CD9263CA22'),
    'madera_puerta': ('efectos/513793_1654547-hq.mp3','E01E4A66683817A57979250BBB5E75A2A2D1A77EECD92030C93EC240D7E1C520'),
    'trinos': ('efectos/795995_17124503-hq.mp3','466B5E2B32489389D0825D3E0CE94D90B638B9C7A636DB5526E7303B721A31C2'),
    'agua': ('efectos/500355_276010-hq.mp3','95DF13155F71D6F494C68B7F2F7D088E0B1C8AED67CB94F300F6F76F1ADD5D2F'),
    'aves': ('efectos/738675_3902754-hq.mp3','224428D61019E13C3AC486C5D8CC558C6BFC33E61782E97C2F30CC49D74D70CF'),
    'reloj': ('ambientes/797574_13973196-hq.mp3','EC473FC3B16CB66B469AE7E135DB35FBFFD17E1B8B1BE6FCA6F87595CD20280A'),
    'marmol': ('ambientes/788712_16827643-hq.mp3','ED19BF74A1CA3A2BB0E6D466ACCB51125FC0044FFCA0812F10ECC03D4BBF57E6'),
    'copa': ('ambientes/189318_71257-hq.mp3','5C974D04F97290127E995F2D2E86BF70909C3A108C771B434A4F6A88927FC98F'),
    'viga': ('ambientes/618085_11204664-hq.mp3','89E7905E4BFBF145C125AE5D1B5963DB32784F9BC2B41DD9C4758447DA95623B'),
    'slide': ('efectos/Kenney/Audio/card-slide-6.ogg','BE85DA181AC879C20CB667D0F9F156DBDC236D3751737AD27359A15E946430A0'),
    'shove': ('efectos/Kenney/Audio/card-shove-1.ogg','1EA667AA6795D5F14239192116EBCBD8F3F47EB1C7FAAF2EC56844B9067B8B06'),
    'lay': ('efectos/Kenney/Audio/chip-lay-1.ogg','4B2111252CCB64EED67F171E061053849CFBB29873536C03948646F244A3905C'),
    'stack': ('efectos/Kenney/Audio/chips-stack-3.ogg','48CC0F01E2B62BE7677F2E8C02177906CAB80E96FA8176FA05B3CED35BC2A9C2'),
    'collide': ('efectos/Kenney/Audio/chips-collide-4.ogg','1FFA34AF64ADC62FCE583C5AA9A3C98287B1673EF191576A5571F1FFD39529DD'),
    'handle': ('efectos/Kenney/Audio/chips-handle-5.ogg','589753EA21B1955626E82975BE8979F42140F5B0645A8C33C2D1F7E33FBA68CB'),
    'stack4': ('efectos/Kenney/Audio/chips-stack-4.ogg','129A3AF12F096EF9D8326B32C3C674D687F1A0B447157CCD02FB431BA134B580'),
}

def read(p):
    with wave.open(str(p),'rb') as w:
        assert (w.getnchannels(),w.getsampwidth())==(1,2)
        return np.frombuffer(w.readframes(w.getnframes()),'<i2')/32768., w.getframerate()

def write(p,x):
    assert abs(x).max()<1
    with wave.open(str(p),'wb') as w:
        w.setparams((1,2,sr,0,'NONE','NONE'))
        w.writeframes(np.rint(x*32767).astype('<i2').tobytes())

def levels(x):
    return 20*np.log10([np.sqrt(np.mean(x*x)),abs(x).max()])

@lru_cache(maxsize=6)
def take(key,low,high):
    rel,sha=assets[key]
    p=home/rel
    assert hashlib.sha256(p.read_bytes()).hexdigest().upper()==sha,p
    raw=sp.check_output([ff,'-v','error','-i',p,'-af',
        f'highpass=f={low},lowpass=f={high},aresample={sr}',
        '-ac','1','-ar',str(sr),'-f','f32le','-'])
    return np.frombuffer(raw,'<f4')

def rate(x,speed):
    indices=np.arange(0,len(x)-1,speed)
    i=indices.astype(int)
    return x[i]+(indices-i)*(x[i+1]-x[i])

def mix(name,length):
    y=np.zeros(length)
    def add(key,start,end,speed,gain,at=0,band=(70,12500),attack=.0005,tail=.025,cut=.04):
        x=take(key,*band)[round(start*sr):round(end*sr)]
        x=rate(x,speed * (.91 if name in ("campana","interfaz","tic","pajaros","porcelana") else .96))
        x=x[np.argmax(abs(x)>=abs(x).max()*cut):]
        pos=round(at*sr)
        x=x[:length-pos]
        x*=gain/abs(x).max()
        n=min(len(x)//2,round(attack*sr))
        x[:n]*=np.linspace(.025,1,n)
        n=min(len(x)//2,round(tail*sr))
        x[-n:]*=np.linspace(1,0,n)**1.5
        y[pos:pos+len(x)]+=x
    if name=='campana':
        add('timbre',.77,2.65,.68,1,band=(160,5900),tail=.48)
        add('copa',.26,1.58,.44,.14,.009,tail=.6)
    elif name=='naipe':
        add('shove',.141,.314,1.08,.54,tail=.044)
        add('slide',.134,.271,.93,.94,.051,tail=.038)
    elif name=='sello':
        # Ficha asentada con peso y resonancia corta de metal.
        add('stack',.012,.28,.71,.74)
        add('madera_puerta',.32,.58,.72,.87,.002,(80,1600),tail=.15,cut=.14)
        add('copa',.26,1.0,.53,.085,.022,(130,4500),tail=.46)
        add('stack4',.03,.22,.68,.38,.089,(190,4000),tail=.12)
    elif name=='quiebra':
        add('collide',.032,.21,.64,.67,band=(130,3500))
        add('handle',.031,.37,.81,.77,band=(80,3700),tail=.11)
        add('stack4',.03,.226,.62,.64,.028,(65,3500))
        add('madera_puerta',2.858,3.14,.75,.79,.043,(63,1050),tail=.14,cut=.21)
    elif name=='porcelana':
        add('ceramica',2.571,2.908,.86,1,band=(270,9700),tail=.118,cut=.13)
        add('ceramica',4.32,4.54,1.02,.23,.107,tail=.074)
        add('copa',.28,.81,1.04,.093,.043,tail=.21)
    elif name=='paso':
        add('marmol',7.86,8.19,1.04,1,band=(86,4100),tail=.064,cut=.12)
    elif name=='puerta':
        add('madera_puerta',2.24,3.139,1.34,1,band=(58,6400),tail=.092,cut=.15)
        add('viga',.17,.93,1.14,.09,.018,(130,3100),tail=.15)
    elif name=='interfaz':
        add('lay',.03,.16,.92,1,band=(190,5100),tail=.039)
        add('collide',.03,.16,.77,.21,.013,(130,3500),tail=.04)
    elif name=='tic':
        add('reloj',39.61,40.35,.81,.75,band=(80,8500),tail=.32,cut=.18)
        add('reloj',40.66,41.31,.52,.38,.005,(65,2600),tail=.48,cut=.14)
        add('copa',.26,1.26,.34,.09,.018,tail=.61)
    elif name=='pajaros':
        add('trinos',1.98,5.65,1,1,band=(710,10800),attack=.001,tail=.31,cut=.075)
    elif name=='gaviotas':
        add('agua',2.1,5.98,1,.32,band=(100,4900),attack=.001,tail=.51)
        add('aves',24.16,27.16,.81,.78,.024,(490,8500),tail=.19,cut=.045)
    else:
        raise ValueError(name)
    # Redondear los agudos conservando algo de señal directa para el detalle.
    corte, directo, ms = {
        'campana': (1550,.055,36), 'naipe': (2300,.08,11),
        'sello': (1250,.055,16), 'quiebra': (1500,.06,17),
        'porcelana': (1950,.07,13), 'paso': (1100,.06,13),
        'puerta': (1250,.065,24), 'interfaz': (1350,.045,10),
        'tic': (1350,.045,17), 'pajaros': (3050,.085,70),
        'gaviotas': (1750,.055,85),
    }[name]
    # Filtro gaussiano simétrico, sin retrasar el contacto.
    sigma=sr*.1325/corte
    radio=round(4*sigma)
    filtro=np.exp(-.5*(np.arange(-radio,radio+1)/sigma)**2)
    y=directo*y+(1-directo)*np.convolve(y,filtro/filtro.sum(),mode='same')
    n=round(sr*ms/1000)
    t=np.linspace(0,1,n)
    y[:n]*=.045+.955*t*t*(3-2*t)
    y[-100:]*=np.linspace(1,0,100)
    return y

def master(y,target):
    # Mantener los niveles en la parte baja de la tolerancia de los originales.
    target=target-1.92
    crest=target[1]-target[0]
    step=44
    peak=np.maximum.reduceat(abs(y),np.arange(0,len(y),step))
    env=np.maximum.reduce([np.interp(np.arange(len(peak))+i,np.arange(len(peak)),peak)
                           * (1-abs(i)/24) for i in range(-18,6)])
    env=np.convolve(np.pad(env,(3,3),mode='edge'),np.ones(7)/7,mode='valid')
    env=np.interp(np.arange(len(y)),np.arange(len(env))*step,env)
    env=np.maximum(env,.018*env.max())/env.max()
    lo,hi=-.84,1.8
    for _ in range(20):
        amount=(lo+hi)/2
        x=y*env**amount
        if np.diff(levels(x))[0]>crest:
            hi=amount
        else:
            lo=amount
    # Rodilla suave para ataques particularmente breves.
    if np.diff(levels(x))[0]>crest+.45:
        lo,hi=.01,10.
        z=x/abs(x).max()
        for _ in range(22):
            drive=(lo+hi)/2
            x=np.tanh(z*drive)
            if np.diff(levels(x))[0]>crest:
                lo=drive
            else:
                hi=drive
    x*=10**((target[1]-levels(x)[1])/20)
    # Recortar el preataque residual y conservar la duración con la cola ya apagada.
    start=np.argmax(abs(x)>max(.001,abs(x).max()*.021))
    x=np.pad(x[start:],(0,start))
    x[:44]*=np.linspace(.05,1,44)
    return x

def main():
    sounds={}
    for name in 'campana naipe sello quiebra porcelana paso puerta interfaz tic pajaros gaviotas'.split():
        ref,hz=read(res/(name+'.wav'))
        target=levels(ref)
        y=master(mix(name,round(len(ref)*sr/hz)),target)
        # La escucha aprobada ya incluye estos 6 dB de atenuación.
        y*=10**(-6/20)
        print(name,levels(y).round(2),'inicio',round(y[0]*32767),flush=True)
        assert np.max(abs(levels(y)-(target-7.92)))<.05 and abs(y[0])*32767>=.5
        sounds[name]=y
    out.mkdir(exist_ok=True)
    for name,y in sounds.items():
        p=out/(name+'.wav')
        write(p,y)
        x,hz=read(p)
        assert hz==sr and len(x)==len(y) and x[0]!=0
    if '--escucha' in sys.argv:
        folder=home/'efectos/escucha'
        folder.mkdir(exist_ok=True)
        pause=np.zeros(round(.68*sr))
        def preview(file,clips):
            write(folder/file,np.concatenate([np.r_[x,pause] for x in clips]))
        preview('once_v3_menos6.wav',sounds.values())

        tones={'campana':(.72,1,1.08),'naipe':(.84,1,1.12),
               'sello':(.9,1,1.1),'porcelana':(.9,1,1.35)}
        preview('tonos_v3_menos6.wav',[rate(sounds[k],v) for k in tones for v in tones[k]])

if __name__=='__main__':
    main()

