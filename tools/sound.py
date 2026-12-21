import numpy as np,wave
rng=np.random.default_rng(42)
rate=24000
def make(name,duration,tones,decay,noise=0):
 t=np.arange(int(rate*duration))/rate
 a=sum(np.sin(6.283185*f*t)*g for f,g in tones)+noise*rng.normal(size=len(t))
 if name=='rain':
  a=np.convolve(a,np.ones(5)/5,'same')
  for i in range(1200):
   start=rng.integers(len(t)-1800)
   a[start:start+1800]+=rng.uniform(.1,.8)*np.sin(t[:1800]*rng.uniform(5000,20000))*np.exp(-t[:1800]*90)
 else:a*=np.minimum(1,t*800)*np.exp(-t*decay)
 a*=np.minimum(1,(duration-t)*70)
 with wave.open(name+'.wav','wb') as w:
  w.setparams((1,2,rate,0,'NONE','NONE'))
  w.writeframes((a/np.max(abs(a))*24000).astype('<i2').tobytes())
make('rain',12,[],0,1)
make('motor',1,[(90,1),(180,.35),(270,.14)],0,.04)
make('on',.24,[(165,1),(330,.5),(498,.2)],16,.13)
make('click',.09,[(920,1),(2250,.65)],60,.66)
make('ring',.45,[(760,1),(1223,.6),(2133,.32)],13,.18)
make('thud',.52,[(83,1),(139,.6),(218,.4)],11,.21)
make('tin',.68,[(198,1),(354,.7),(837,.32),(1152,.34)],9,.32)
make('gear',.19,[(310,1),(324,.9),(638,.5)],16,.34)
make('note',3,[(294,1),(588,.23),(881,.12),(1179,.06)],1.9)
