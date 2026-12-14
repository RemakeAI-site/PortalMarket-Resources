"""Generate original short mono escapement and glass tones offline."""
from math import sin,exp,tau
import struct,random
from pathlib import Path
size=16000
rand=random.Random(310227)
def strike(t,at,f,a,r,noise=.25):
 t-=at
 if t<0:return 0.
 onset=1-exp(-1980*t)
 return a*onset*(sin(tau*f*t+.012*sin(t*1210))*exp(-t/r)+.33*sin(tau*f*2.347*t)*exp(-t*1.44/r)+.177*sin(tau*f*4.083*t)*exp(-t*2.71/r)+noise*rand.uniform(-1,1)*exp(-t*289))
def render(length,notes):
 signal=[sum(strike(i/size,*row) for row in notes) for i in range(round(size*length))]
 peak=max(abs(i) for i in signal)
 return bytes(round(116.*x/peak)&255 for x in signal)
clips=[render(.142,[(0.,0+839,.66,.017,1.2),(.019,1439,.36,.011),(.038,350,.378,.02)]),
render(.561,[(0.,183.,1.,.061),(.024,354,.799,.049),(.273,507,.29,.086)]+[(.056+k*.04,k*87+820.,.347,.018,.55) for k in range(7)]),
render(.294,[(0.,223.,.717,.03,.87),(.055,123.,1.,.032),(.079,501.,.352,.027)]),
render(.817,[(0.,784.,.582,.128),(.05,987.77,.28,.134),(.117,1174.66,.319,.121),(.223,1567.9,.18,.094)])]
file=Path(__file__).resolve().parents[1]/'chr_game_chimes.bin'
file.write_bytes(struct.pack('<4s5I',b'CF27',size,*map(len,clips))+b''.join(clips))
print(file, file.stat().st_size)
