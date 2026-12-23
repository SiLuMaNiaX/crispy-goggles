import React from 'react';import {registerRoot,Composition} from 'remotion';import {Sheet} from './Test';
registerRoot(()=><><Composition id="sheet" component={Sheet as any} width={1920} height={1080} fps={30} durationInFrames={1} defaultProps={{name:'MapSea',t:8,cues:[0,1,2,3,4,5,6]} as any}/></>);
