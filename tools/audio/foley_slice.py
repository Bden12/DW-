"""Cuts the CC0 recordings into single events: writes catalogue.json (path, start, end, features) beside them.
  python -I tools/audio/foley_slice.py [SOURCES]     (default SF_SOUND_SOURCES, else D:/CLAUDESF/sound-sources)
foley.py reads it. The packs and their licences: docs/audio/README.md 1h."""
import os, json, sys, numpy as np, soundfile as sf
from scipy import signal
R=sys.argv[1] if len(sys.argv)>1 else os.environ.get("SF_SOUND_SOURCES","D:/CLAUDESF/sound-sources"); cat=[]
for d,_,fs in os.walk(R):
    if "_archives" in d: continue
    for f in fs:
        if not f.lower().endswith((".wav",".flac",".ogg")) or f.startswith("."): continue
        p=os.path.join(d,f)
        try: x,sr=sf.read(p,always_2d=True)
        except Exception as e: print("bad",p,e); continue
        ch=x.shape[1]; m=x[:,np.argmax(np.abs(x).max(0))]
        h=int(sr*.004); n=len(m)//h
        if n<4: continue
        e=20*np.log10(np.sqrt((m[:n*h].reshape(n,h)**2).mean(1))+1e-7)
        pk=e.max(); noise=np.percentile(e,10); ev=[]; i=0
        while i<n:
            if e[i]>max(pk-24,noise+15) and (i==0 or e[i]>e[max(0,i-6):i].min()+10):
                j=i; top=e[i:i+25].max(); quiet=0
                while j<n and (e[j]>max(top-45,noise+4)):
                    # a new strong onset ends this event
                    if j>i+30 and e[j]>e[j-6:j].min()+14 and e[j]>top-20: break
                    j+=1
                ev.append((i,j,top)); i=max(j,i+20)
            else: i+=1
        for i,j,top in ev:
            a=max(0,i*h-int(.003*sr)); b=min(len(m),j*h+int(.02*sr)); s=m[a:b]
            if len(s)<sr*.02: continue
            X=np.abs(np.fft.rfft(s))**2; fr=np.fft.rfftfreq(len(s),1/sr); T=X.sum()
            c=float((X*fr).sum()/T); lo=float(X[fr<200].sum()/T); hi=float(X[fr>4000].sum()/T)
            cat.append(dict(p=os.path.relpath(p,R).replace("\\","/"),a=a,b=b,sr=sr,ch=ch,dur=round((b-a)/sr,3),db=round(float(top),1),snr=round(float(top-noise),1),cen=round(c),lo=round(lo,2),hi=round(hi,2),clip=int((np.abs(s)>.995).sum())))
json.dump(cat,open(os.path.join(R,"catalogue.json"),"w"))
print(len(cat),"events")
