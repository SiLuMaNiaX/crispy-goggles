import React from 'react';
import {Easing, interpolate} from 'remotion';
import '@fontsource-variable/fraunces';
import '@fontsource-variable/inter';
export const C={ink:'#0d1714',ink2:'#14231e',line:'#2c443b',cream:'#f3ead9',mute:'#a9b8ae',gold:'#eaa83f',teal:'#62b9a6',red:'#dc5b43',blue:'#5a9fd4',stone:'#8d9a90',earth:'#6b5640'};
export const SERIF="'Fraunces Variable', serif", SANS="'Inter Variable', sans-serif";
/** eased 0..1 progress starting at `s` seconds for `d` seconds */
export const ez=(t:number,s=0,d=1)=>interpolate(t,[s,s+d],[0,1],{extrapolateLeft:'clamp',extrapolateRight:'clamp',easing:Easing.inOut(Easing.cubic)});
export const mix=(a:number,b:number,p:number)=>a+(b-a)*p;
export const T:React.FC<any>=({x,y,size=30,fill=C.cream,anchor='start',o=1,serif,w=500,children,...r})=>
 <text x={x} y={y} fontSize={size} fill={fill} textAnchor={anchor} opacity={o} fontFamily={serif?SERIF:SANS} fontWeight={w} {...r}>{children}</text>;
/** line that draws itself */
export const L:React.FC<any>=({x1,y1,x2,y2,p=1,stroke=C.cream,sw=3,...r})=>p<=0?null:
 <line x1={x1} y1={y1} x2={mix(x1,x2,p)} y2={mix(y1,y2,p)} stroke={stroke} strokeWidth={sw} strokeLinecap="round" {...r}/>;
export const Arrow:React.FC<any>=({x1,y1,x2,y2,p=1,stroke=C.gold,sw=5})=>{ if(p<=0.02)return null;
 const a=Math.atan2(y2-y1,x2-x1),x=mix(x1,x2,p),y=mix(y1,y2,p),h=18;
 return <g opacity={Math.min(1,p*3)}><line x1={x1} y1={y1} x2={x-Math.cos(a)*h*.7} y2={y-Math.sin(a)*h*.7} stroke={stroke} strokeWidth={sw}/>
 <path d={`M${x} ${y}L${x-h*Math.cos(a-.45)} ${y-h*Math.sin(a-.45)}L${x-h*Math.cos(a+.45)} ${y-h*Math.sin(a+.45)}Z`} fill={stroke}/></g>;};
/** dimension line with label */
export const Dim:React.FC<any>=({x1,y1,x2,y2,p=1,label,side=1,size=30,fill=C.gold})=>{const v=Math.abs(x1-x2)<1;const mx=(x1+x2)/2,my=(y1+y2)/2;
 return <g><L {...{x1,y1,x2,y2,p}} stroke={fill} sw={2.5}/>{[[x1,y1],[x2,y2]].map(([x,y],i)=><line key={i} x1={v?x-10:x} x2={v?x+10:x} y1={v?y:y-10} y2={v?y:y+10} stroke={fill} strokeWidth={2.5} opacity={i?ez(p,.9,.1):Math.min(1,p*5)}/>)}
 <T x={v?mx+22*side:mx} y={v?my+10:my+(side>0?44:-20)} anchor={v?(side>0?'start':'end'):'middle'} size={size} fill={fill} w={650} o={ez(p,.5,.5)}>{label}</T></g>;};
export const Frame:React.FC<any>=({title,t=9,children})=><svg viewBox="0 0 1920 1080" width="1920" height="1080" style={{position:'absolute',inset:0}}>
 <defs><radialGradient id="bg" cx="50%" cy="42%" r="75%"><stop offset="0" stopColor="#1a2f28"/><stop offset="1" stopColor={C.ink}/></radialGradient>
 <pattern id="gr" width="60" height="60" patternUnits="userSpaceOnUse"><path d="M60 0H0V60" fill="none" stroke="#fff" strokeOpacity=".035" strokeWidth="1.5"/></pattern></defs>
 <rect width="1920" height="1080" fill="url(#bg)"/><rect width="1920" height="1080" fill="url(#gr)"/>
 {title&&<T x={120} y={130} size={46} serif w={500} o={ez(t,.1,.8)}>{title}</T>}{children}</svg>;
