"""Original Mono Foley scored for Lumoria, no recording or external samples.
Bakes held PCM off the browser's main thread. Run with Python + NumPy.
"""
from pathlib import Path
import numpy as np, struct
from math import tau
rng=np.random.default_rng(8646803)
rate=12000
def time(s):return np.arange(int(s*rate))/rate
def noise(n,lo,hi):
    f=np.fft.rfftfreq(n,1/rate)
    x=rng.normal(size=len(f))+1j*rng.normal(size=len(f))
    x*=1/np.sqrt(1+(lo/np.maximum(.01,f))**4+(f/hi)**5)
    x[0]=0
    a=np.fft.irfft(x,n=n)
    return a/a.std()
def resonant(s,start,f0,f1,roll,amp,detune=0):
    t=np.arange(len(s))/rate-start
    dt=np.clip(t,0,1.4)
    freq=f0+(f1-f0)*(1-np.exp(-dt*roll*.85))+detune*np.sin(71*t)
    env=(1-np.exp(-dt*870))*np.exp(-roll*dt)
    s+=amp*env*np.sin(np.cumsum(freq)*tau/rate)
def stream():
    # Circular (FFT) noise: no seam on the slow pool or high spray component.
    t=time(4.79);n=len(t)
    a=t/t[-1]*tau
    s=.40*noise(n,74,249)+.42*noise(n,187,1158)+.39*noise(n,1225,3992)
    s*=.86+.058*np.cos(a*4)+.04*np.sin(7*a+.9)+.084*np.sin(a*2)
    s+=noise(n,1270,3667)*(.075+.073*np.sin(10*a+.2))
    for j in range(94):
        f=rng.uniform(490,1760);x=rng.uniform(.09,3.98)
        resonant(s,x,f,f*rng.uniform(1.055,1.66),rng.uniform(14,79),rng.uniform(.09,.43))
    return np.tanh(.51*s)
def limb():
    t=time(1.46);s=np.zeros_like(t)
    # A branch under tension: irregular stick-slip pulses, no held sine note.
    for a,b,base in [(0.064,.484,132),(.537,.952,168),(.931,1.18,101)]:
        k=a
        while k<b:
            u=(k-a)/(b-a)
            f=base*(1+.21*np.sin(np.pi*u)+rng.uniform(-.041,.041))
            env=np.sin(np.pi*u)**.52
            for j,h,atten in [(1,.41,14),(1.6,.33,30),(2.97,.28,47),(5.16,.19,80),(8.2,.085,108)]:
                resonant(s,k,f*j,f*j*.77,atten,h*env*rng.uniform(.66,1.1))
            k+=rng.uniform(.013,.036)*(.85+.6*np.cos(5.2*u))
    s+=noise(len(t),134,520)*.09*np.sin(np.pi*t/t[-1])**3
    return s*np.sin(np.pi*t/t[-1])**.42
def bird(seq):
    t=time(seq[-1][0]+seq[-1][1]+.17)
    s=np.zeros_like(t)
    breath=noise(len(t),1478,4421)
    for start,length,notes,gain in seq:
        u=np.clip((t-start)/length,0,1)
        f=np.interp(u,np.linspace(0,1,len(notes)),notes)
        f+=np.sin(2*np.pi*31*t+.131)*36+np.sin(t*113)*28
        ph=np.cumsum(f)*tau/rate
        env=np.sin(np.pi*u)**1.11*(.88+.12*np.cos(13.71*u))
        s+=gain*(np.sin(ph)+.076*np.sin(2*ph)+.041*breath)*env
    s+=.127*np.roll(s,717)+.044*np.roll(s,1125)
    return s
sounds=[stream(),limb(),
    bird([(.06,.172,[1521,1770,2460,2300,1910],.73),(.342,.133,[1970,2180,2480,1950],.91),(.511,.117,[1680,1970,1850],.71),(.744,.19,[1930,2510,2380,1740,1400],.61)]),
    bird([(.046,.16,[1870,2570,2330],.71),(.233,.108,[2130,1800,2630],.52),(.36,.091,[2000,1580,2580],.54),(.454,.075,[1970,1560,2490],.38),(.545,.067,[1830,1490,2340],.26)])]
out=b'LF01'+struct.pack('<5I',rate,*map(len,sounds))
for i,s in enumerate(sounds):
    s=s/np.max(np.abs(s))*(112 if i==0 else 109)
    raw=np.rint(s).astype('i1')
    print(i,len(s),'duration %.3f rms %.3f peak %.2f seam %d'%(len(s)/rate,np.std(raw)/128,np.max(abs(raw))/128,int(raw[-1])-int(raw[0])))
    out+=raw.tobytes()
Path(__file__).with_name('lum_field_voices.bin').write_bytes(out)
