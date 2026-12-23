// Renders the silent picture in chunks to out/part_NN.mp4. Run again to resume.
import {bundle} from '@remotion/bundler';import {renderMedia,selectComposition} from '@remotion/renderer';import fs from 'fs';import path from 'path';
const ex='/opt/pw-browsers/chromium',N=27000,K=1500;fs.rmSync('out/bundle',{recursive:true,force:true});const serveUrl=await bundle({entryPoint:path.resolve('src/index.tsx'),outDir:path.resolve('out/bundle')});
const c=await selectComposition({serveUrl,id:'film',browserExecutable:ex});
for(let i=0;i*K<N;i++){const f=`out/part_${String(i).padStart(2,'0')}.mp4`;if(fs.existsSync(f))continue;const t0=Date.now();
 await renderMedia({serveUrl,composition:c,codec:'h264',outputLocation:f+'.tmp.mp4',frameRange:[i*K,Math.min(N,(i+1)*K)-1],muted:true,crf:17,pixelFormat:'yuv420p',colorSpace:'bt709',imageFormat:'jpeg',jpegQuality:93,concurrency:4,browserExecutable:ex,timeoutInMilliseconds:120000,x264Preset:'medium'});
 fs.renameSync(f+'.tmp.mp4',f);console.log(f,Math.round((Date.now()-t0)/1000)+'s')}
console.log('DONE');
