// Writes plan.json (shot and narration times) for the sound mix, subtitles and checks.
import {build} from 'esbuild';import fs from 'fs';
await build({entryPoints:['src/plan.ts'],bundle:true,format:'esm',platform:'node',outfile:'out/plan.mjs',logLevel:'error'});const m=await import(process.cwd()+'/out/plan.mjs?'+Date.now());
fs.writeFileSync('out/plan.json',JSON.stringify({gap:m.GAP,plan:m.PLAN,shots:m.SHOTS},null,1));console.log('gap',m.GAP,'end',m.PLAN.at(-1).end,'items',m.PLAN.length);
