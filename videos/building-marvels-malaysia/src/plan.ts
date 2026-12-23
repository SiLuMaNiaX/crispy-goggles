import timing from './timing.json'; import script from '../script.json';
export const FPS=30, TOTAL=900;
/** One shot: s = sentence index in the beat (+ optional offset seconds), k = image | scene | diagram */
export type Shot={s:number,o?:number,img?:string,sc?:string,di?:string,arg?:any,mv?:[number,number,number,number,number,number],fx?:string,big?:string,small?:string,at?:number,side?:'l'|'r'};
// mv: scale,x,y start -> scale,x,y end (x,y in % of frame)
const IN:any=[1.02,0,0,1.13,0,-1],OUT:any=[1.14,0,0,1.03,0,0],PR:any=[1.12,3.5,0,1.12,-3.5,0],PL:any=[1.12,-3.5,0,1.12,3.5,0],UP:any=[1.14,0,-4.5,1.14,0,4.5],DN:any=[1.14,0,4.5,1.14,0,-4.5];
export const SHOTS:Record<string,Shot[][]>={
open:[[{s:0,sc:'palace',mv:IN},{s:1,img:'monsoon',mv:PR,fx:'rain'},{s:2,sc:'langkawi',mv:OUT}],
 [{s:0,img:'rainforest',mv:PL,fx:'mist'},{s:1,img:'traffic',mv:IN,fx:'rain'},{s:3,img:'cave',mv:IN,fx:'dust'},{s:4,di:'MapSea'}],
 [{s:0,img:'joint',mv:IN,fx:'dust'},{s:0,o:3.6,sc:'merdeka',mv:UP},{s:1,di:'Timeline'}]],
palace:[[{s:0,sc:'palace',mv:OUT},{s:2,img:'joint',mv:PL,fx:'dust'}],
 [{s:0,sc:'palace',arg:{k:21,x:1290},mv:IN,big:'4 storeys',small:'entirely in timber',at:1.2},{s:2,img:'joint',mv:[1.3,-6,2,1.16,-2,0],fx:'dust'}],
 [{s:0,di:'PegJoint'},{s:3,img:'nail',mv:IN},{s:4,di:'PegJoint'}],
 [{s:0,di:'Pillars'},{s:3,di:'Breathe'},{s:5,sc:'palace',mv:PR}]],
penang1:[[{s:0,img:'strait',mv:PL},{s:1,sc:'penang1',mv:IN,big:'13.5 km',small:'end to end, 8.4 km over water',at:3.6},],
 [{s:0,img:'piers',mv:IN},{s:2,sc:'penang1',mv:[1.25,-1,2,1.4,-1,3]}],
 [{s:0,di:'CableStay'},{s:3,sc:'penang1',mv:OUT}]],
mosque:[[{s:0,sc:'mosque',mv:IN}],
 [{s:0,sc:'mosque',arg:{k:6.6,x:960},mv:DN},{s:2,img:'spaceframe',mv:PR}],
 [{s:0,di:'Triangle'},{s:2,sc:'mosque',arg:{k:7.4,x:960},mv:[1.02,0,4,1.2,0,9]}],
 [{s:0,di:'MosqueScale'},{s:2,sc:'mosque',mv:OUT,big:'24,000',small:'worshippers',at:.8}]],
kltower:[[{s:0,sc:'kltower',mv:UP,big:'421 m',small:'telecommunications tower',at:9},{s:2,img:'muqarnas',mv:[1.02,0,0,1.18,0,0]}],
 [{s:0,img:'tree',mv:UP,fx:'dust'},{s:2,di:'TreeWall'}],
 [{s:0,sc:'kltower',mv:IN},{s:3,img:'tree',mv:OUT,fx:'dust'}]],
petronas:[[{s:0,sc:'petronas',mv:UP}],[{s:0,di:'Cliff'}],
 [{s:0,di:'Piles'},{s:5,img:'concrete',mv:PR,big:'13,200 m³',small:'of concrete per tower, one continuous pour',at:1}],
 [{s:0,di:'StarPlan'}],
 [{s:0,sc:'petronas',arg:{x:960,H:1500},mv:UP},{s:1,img:'ironworkers',mv:PL},{s:3,img:'concrete',mv:IN}],
 [{s:0,sc:'petronas',arg:{x:960,H:1800},mv:[1.02,0,8,1.12,0,12],big:'170 m',small:'above the street',at:1},{s:1,di:'Sway'}],
 [{s:0,sc:'petronas',mv:OUT,big:'451.9 m',small:'tallest buildings in the world, 1998 to 2004',at:.6}]],
langkawi:[[{s:0,img:'clouds',mv:PR,fx:'mist'},{s:1,sc:'langkawi',mv:IN}],
 [{s:0,sc:'langkawi',mv:[1.2,-2,0,1.32,-3,0],big:'125 m',small:'curved deck',at:.4},{s:2,di:'Roll'},{s:4,di:'CurveBridge',arg:{mast:.6}}],
 [{s:0,di:'CurveBridge',arg:{mast:0,lean:1,walk:1,title:'A deliberate lean'}},{s:2,sc:'langkawi',mv:PL}],
 [{s:0,img:'helicopter',mv:PL,fx:'mist'},{s:3,sc:'langkawi',mv:OUT}]],
smart:[[{s:0,sc:'smart',mv:IN},{s:1,img:'monsoon',mv:PL,fx:'rain'},{s:2,img:'traffic',mv:PR,fx:'rain'},{s:3,sc:'smart',mv:OUT}],
 [{s:0,sc:'smart',mv:IN,big:'SMART',small:'Stormwater Management and Road Tunnel',at:.2},{s:2,img:'tbm',mv:IN,big:'13.2 m',small:'across the cutting face',at:3},{s:2,o:4.9,di:'KarstBore'}],
 [{s:0,di:'Smart',arg:[[0,1],[2,2]]}],[{s:0,di:'Smart',arg:[[0,3],[1,4],[2,1]]}],
 [{s:0,di:'SmartCount'},{s:2,sc:'smart',arg:{wet:1},mv:IN,big:'5 million m³',small:'diverted in 22 hours, December 2021',at:1.6},{s:3,img:'traffic',mv:OUT,fx:'rain'}]],
bakun:[[{s:0,img:'longhouse',mv:PL,fx:'mist'},{s:1,sc:'bakun',mv:IN,big:'205 m',small:'high, with a crest 750 m long',at:1.6}],
 [{s:0,sc:'bakun',mv:[1.25,0,-3,1.36,0,-5]},{s:1,img:'rockfill',mv:PR},{s:3,di:'DamSection',arg:{}}],
 [{s:0,di:'Reservoir'}],
 [{s:0,img:'reservoir',mv:IN,fx:'mist'},{s:1,img:'longhouse',mv:[1.24,-5,-4,1.06,0,0],fx:'mist'},{s:2,img:'reservoir',mv:PL,fx:'mist'},{s:3,sc:'bakun',mv:OUT}]],
penang2:[[{s:0,sc:'penang2',mv:PR},{s:1,di:'LongBridge'}],[{s:0,di:'Quake'},{s:1,img:'piers',mv:PL}],[{s:0,di:'Bearing'}],
 [{s:0,img:'rubber',mv:IN,fx:'dust'},{s:2,sc:'penang2',mv:IN}]],
merdeka:[[{s:0,sc:'merdeka',mv:UP,big:'678.9 m',small:'second tallest building in the world',at:3.4},{s:2,di:'Heights',arg:{n:4}}],
 [{s:0,img:'concrete',mv:PL,big:'20,000 m³',small:'of concrete in a raft 4 m thick',at:2},{s:1,di:'MegaCore'}],
 [{s:0,sc:'merdeka',arg:{H:1500,x:1100},mv:[1.1,0,-2,1.16,0,-5]},{s:1,di:'SpireJack'}],
 [{s:0,sc:'merdeka',mv:IN},{s:1,sc:'m57'},{s:3,sc:'merdeka',mv:[1.2,-6,6,1.3,-9,10]}],
 [{s:0,sc:'merdeka',mv:OUT},{s:1,img:'clouds',mv:PL,fx:'mist',big:'Over 500 m',small:'to the observation deck, levels 115 and 116',at:3.5}]],
close:[[{s:0,sc:'skyline',mv:IN},{s:3,sc:'smart',mv:IN}],
 [{s:0,img:'rainforest',mv:PR,fx:'mist'},{s:1,img:'joint',mv:IN,fx:'dust'},{s:2,img:'cave',mv:OUT,fx:'dust'},{s:3,img:'strait',mv:PR},{s:4,img:'helicopter',mv:IN,fx:'mist'},{s:5,sc:'skyline',mv:PL},{s:6,di:'PegJoint',arg:{now:1}},{s:7,di:'Sway',arg:{now:1}},{s:8,di:'Smart',arg:[[0,4]]}],
 [{s:0,sc:'palace',mv:IN},{s:0,o:2.6,sc:'merdeka',mv:UP},{s:1,img:'clouds',mv:OUT,fx:'mist'}],[{s:0,img:'clouds',mv:[1.03,0,0,1.09,0,0],fx:'mist'}]]};
const Ti:any=timing;const TITLE=9,CARD=4.8,CREDITS=17,LEAD=1.2;
export type Item={type:'title'|'card'|'credits'|'beat',start:number,end:number,id?:string,n?:number,beat?:number,vo?:[number,number],cues?:number[]};
function build(gap:number){const out:Item[]=[];let t=0,n=0;for(const c of script as any[]){if(!['open','close'].includes(c.id)){n++;out.push({type:'card',id:c.id,n,start:t,end:t+CARD});t+=CARD}
 c.beats.forEach((_:any,b:number)=>{const ss=Ti[c.id].sents.filter((x:any)=>x.beat===b);const a=ss[0].start,z=Math.min(ss.at(-1).end+.3,Ti[c.id].dur);const lead=t===0?LEAD:gap*.35;const len=lead+(z-a)+gap*.65;out.push({type:'beat',id:c.id,beat:b,start:t,end:t+len,vo:[a,z],cues:ss.map((x:any)=>x.start-a+lead)});t+=len;
  if(c.id==='open'&&b===0){out.push({type:'title',start:t,end:t+TITLE});t+=TITLE}})}
 out.push({type:'credits',start:t,end:t+CREDITS});return {out,total:t+CREDITS}}
let lo=0,hi=6;for(let i=0;i<50;i++){const m=(lo+hi)/2;build(m).total>TOTAL?hi=m:lo=m}
export const GAP=lo;export const PLAN=build(lo).out;export const SCRIPT=script as any[];
