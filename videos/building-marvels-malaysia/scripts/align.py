"""Align script sentences to the narration using detected pauses (dynamic programming)."""
import json,re,subprocess
S=json.load(open('script.json'));out={};tot=0
for c in S:
    f=f"public/vo/{c['id']}.mp3"
    dur=float(subprocess.check_output(['ffprobe','-v','error','-show_entries','format=duration','-of','csv=p=0',f]))
    log=subprocess.run(['ffmpeg','-hide_banner','-i',f,'-af','silencedetect=n=-35dB:d=0.18','-f','null','-'],capture_output=True,text=True).stderr
    sil=[(float(e)-float(d),float(e)) for e,d in re.findall(r'silence_end: ([\d.]+) \| silence_duration: ([\d.]+)',log)]
    sil=[s for s in sil if s[0]>0.4 and s[1]<dur-0.3]
    sents=[];
    for bi,b in enumerate(c['beats']):
        for s in re.split(r'(?<=[.?!])\s+',b): sents.append((bi,s))
    # speech-time coordinate (pauses removed)
    def sp(t): return t-sum(min(e,t)-s for s,e in sil if s<t)
    end=sp(dur-0.3); L=[len(s) for _,s in sents];T=sum(L); rate=end/T
    n=len(sents); INF=1e9
    best={(-1):(0,None)};layers=[]
    prev={-1:(0.0,[])}
    for i in range(n-1):
        cur={}
        for j,(a,b) in enumerate(sil):
            for k,(cost,path) in prev.items():
                if k>=j: continue
                t0=0 if k<0 else sp(sil[k][1]); seg=sp(a)-t0; exp=L[i]*rate
                para=sents[i][0]!=sents[i+1][0]
                cc=cost+((seg-exp)/(0.35+0.22*exp))**2-(b-a)*(3.0 if para else 1.5)
                if j not in cur or cc<cur[j][0]: cur[j]=(cc,path+[j])
        prev=cur
    fin=min(((cost+((end-sp(sil[k][1])-L[-1]*rate)/(0.35+0.22*L[-1]*rate))**2,path) for k,(cost,path) in prev.items()),key=lambda x:x[0]) if n>1 else (0,[])
    st=[0.0]+[sil[j][1] for j in fin[1]]; en=[sil[j][0] for j in fin[1]]+[dur-0.15]
    segs=[{'beat':b,'text':s,'start':round(x,2),'end':round(y,2)} for (b,s),x,y in zip(sents,st,en)]
    worst=max(abs((sp(y)-sp(x))/(len(s)*rate)-1) for (b,s),x,y in zip(sents,st,en))
    out[c['id']]={'dur':dur,'sents':segs}; tot+=dur
    print(c['id'],round(dur,1),'worst ratio dev',round(worst,2),'beats at',[next(g['start'] for g in segs if g['beat']==i) for i in range(len(c['beats']))])
# Two short lines in the closing chapter are read in one breath; times checked by speech recognition.
for s in out['close']['sents']:
    for k,v in {'Rock that dissolves':(19.28,20.45),'A sea in the way':(20.5,21.62),'A mountain with no road':(21.89,23.28),'And in each case':(24.09,29.35)}.items():
        if s['text'].startswith(k): s['start'],s['end']=v
json.dump(out,open('src/timing.json','w'),indent=1); print(tot/60)
