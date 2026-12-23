// Renders one still per diagram for visual checking.
import {bundle} from '@remotion/bundler';import {renderStill,selectComposition,openBrowser} from '@remotion/renderer';import fs from 'fs';import path from 'path';
const out=process.argv[2];fs.mkdirSync(out,{recursive:true});const J=JSON.parse(fs.readFileSync(process.argv[3]));
const serveUrl=await bundle({entryPoint:path.resolve('src/index.tsx')});const ex='/opt/pw-browsers/chromium';
const b=await openBrowser('chrome',{browserExecutable:ex});
const q=[...J];await Promise.all([0,1,2,3].map(async()=>{while(q.length){const [f,p]=q.shift();const c=await selectComposition({serveUrl,id:'sheet',inputProps:p,puppeteerInstance:b,browserExecutable:ex});await renderStill({serveUrl,composition:c,inputProps:p,output:`${out}/${f}.jpeg`,imageFormat:'jpeg',scale:.4,puppeteerInstance:b,browserExecutable:ex});}}));await b.close({silent:true});
