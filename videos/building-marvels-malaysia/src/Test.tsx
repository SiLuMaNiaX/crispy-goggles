import React from 'react';import {Diagrams} from './diagrams';import {Scenes} from './scenes';
export const Sheet:React.FC<any>=({name,arg,t,cues})=>{const D=Diagrams[name]||Scenes[name];return <D t={t} d={14} cues={cues} arg={arg}/>};
