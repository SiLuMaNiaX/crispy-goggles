"""Place narration beats on the film timeline, duck music under them, master to -16 LUFS. Writes out/mix.wav and out/film.srt."""
import json,subprocess,numpy as np,re
SR=48000;P=json.load(open('out/plan.json'));T=json.load(open('src/timing.json'));N=900*SR
def load(f,ch): return np.frombuffer(subprocess.check_output(['ffmpeg','-v','error','-i',f,'-f','f32le','-ac',str(ch),'-ar',str(SR),'-']),np.float32).reshape(-1,ch).astype(np.float64)
vo=np.zeros(N);cache={};srt=[]
for it in P['plan']:
    if it['type']!='beat': continue
    k=it['id'];a,z=it['vo'];x=cache.setdefault(k,load(f'public/vo/{k}.mp3',1)[:,0]);lead=it['cues'][0]
    pre=min(.06,a);s=x[int((a-pre)*SR):int(z*SR)].copy();n=int(.03*SR);s[:n]*=np.linspace(0,1,n);s[-n*3:]*=np.linspace(1,0,n*3)
    i=int((it['start']+lead-pre)*SR);vo[i:i+len(s)]+=s
    off=it['start']+lead-a
    for q in [q for q in T[k]['sents'] if q['beat']==it['beat']]:
        words=q['text'].split();L=len(q['text']);n=max(1,-(-L//84));c=[];cur='';left=L # up to two lines of ~42 characters, evenly filled
        for w in words:
            if cur and len(c)<n-1 and len(cur)+len(w)/2>L/n: c.append(cur);cur=w
            else: cur=(cur+' '+w).strip()
        c.append(cur);tot=sum(map(len,c));t=q['start']+off
        for j,l in enumerate(c):
            d=(q['end']-q['start'])*len(l)/tot
            if len(l)>44:
                m=min((i for i,ch in enumerate(l) if ch==' '),key=lambda i:abs(i-len(l)/2));l=l[:m]+'\n'+l[m+1:]
            srt.append([t,t+d+(.25 if j==len(c)-1 else 0),l]);t+=d
rms=np.sqrt(np.mean(vo[np.abs(vo)>.01]**2));vo*=.13/rms
# music by section
st={};[st.setdefault(i.get('id') or i['type'],i['start']) for i in P['plan']]
sec=[(0,st['palace'],'A1'),(st['palace'],st['mosque'],'A2'),(st['mosque'],st['petronas'],'A1'),(st['petronas'],st['langkawi'],'B1'),(st['langkawi'],st['smart'],'A2'),(st['smart'],st['bakun'],'B2'),(st['bakun'],st['penang2'],'A1'),(st['penang2'],st['merdeka'],'B1'),(st['merdeka'],st['close'],'C1'),(st['close'],900,'C2')]
used={};mu=np.zeros((N,2));F=2.5
for a,b,k in sec:
    m=cache.setdefault('m'+k,load(f'public/music/{k}.mp3',2));o=used.get(k,0);end=min(900,b+F);n=int((end-a)*SR)
    if (o+n/SR)>len(m)/SR-6: o=0
    if k in('C1','C2') : # let the finale land with the end of the section
        tr=np.where(np.abs(m).max(1)>.01)[0][-1]/SR;o=max(0,tr-(n/SR)) if k=='C2' else 0
    s=m[int(o*SR):int(o*SR)+n].copy();used[k]=o+n/SR;f=int(F*SR)
    if a>0:s[:f]*=np.sin(np.linspace(0,np.pi/2,f))[:,None]
    if b<900:s[-f:]*=np.cos(np.linspace(0,np.pi/2,f))[:,None]
    mu[int(a*SR):int(a*SR)+len(s)]+=s
mu*=.13/np.sqrt(np.mean(mu**2))
# ducking: music sits about 17 dB under speech, rising between lines
h=SR//50;e=np.sqrt(np.convolve(vo**2,np.ones(h)/h,'same'))[::h];act=(e>.012).astype(float);g=np.zeros_like(act);lv=0
hold=0
for i,a in enumerate(act):
    hold=45 if a else hold-1;tg=1. if hold>0 else 0.;lv+=(tg-lv)*(.10 if tg>lv else .035);g[i]=lv
g=np.interp(np.arange(N),np.arange(len(g))*h,g);gain=10**((-6+(-11.5)*g)/20)
mu*=gain[:,None];mu[-int(3*SR):]*=np.linspace(1,0,int(3*SR))[:,None]
x=(mu+vo[:,None]).astype(np.float32);x.tofile('out/mix.f32')
base=['ffmpeg','-hide_banner','-y','-f','f32le','-ac','2','-ar',str(SR),'-i','out/mix.f32']
r=subprocess.run(base+['-af','loudnorm=I=-16:TP=-1.5:LRA=11:print_format=json','-f','null','-'],capture_output=True,text=True).stderr;j=json.loads(r[r.rindex('{'):])
gain=-16-float(j['input_i'])
subprocess.run(base+['-af',f"volume={gain}dB,alimiter=limit=0.82:attack=4:release=60:level=false",'-ar','48000','out/mix.wav'],check=True,capture_output=True)
vo.astype(np.float32).tofile('out/vo.f32')
f=lambda t:'%02d:%02d:%02d,%03d'%(t//3600,t//60%60,t%60,round(t%1*1000)%1000)
for a,b in zip(srt,srt[1:]): a[1]=min(a[1],b[0]-.02)
open('out/Building_Marvels_of_Malaysia.srt','w').write('\n'.join(f'{i+1}\n{f(a)} --> {f(b)}\n{t}\n' for i,(a,b,t) in enumerate(srt)))
print(j,'\n',[(k,round(b-a)) for a,b,k in sec],len(srt),'captions')
