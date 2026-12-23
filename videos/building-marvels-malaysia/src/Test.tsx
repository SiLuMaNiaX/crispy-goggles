import React from 'react';import {Diagrams} from './diagrams';
export const Sheet:React.FC<any>=({name,arg,t,cues})=>{const D=Diagrams[name];return <D t={t} d={14} cues={cues} arg={arg}/>};
