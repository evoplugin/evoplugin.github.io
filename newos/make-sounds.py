#!/usr/bin/env python3
"""Generate two original NewOS UI tones; no Apple audio assets are copied."""
import math,pathlib,struct,sys,wave
out=pathlib.Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True)
for name,frequencies in [('lock.wav',(660,440)),('unlock.wav',(440,660))]:
    rate=22050;length=.15;samples=[]
    for n in range(round(rate*length)):
        t=n/rate;fade=min(1,t/.004)*max(0,1-t/length)**2
        blend=min(1,t/.05)
        value=(math.sin(2*math.pi*frequencies[0]*t)*(1-blend)+math.sin(2*math.pi*frequencies[1]*t)*blend)*fade*.17
        samples.append(struct.pack('<h',round(value*32767)))
    with wave.open(str(out/name),'wb') as file:
        file.setnchannels(1);file.setsampwidth(2);file.setframerate(rate);file.writeframes(b''.join(samples))
