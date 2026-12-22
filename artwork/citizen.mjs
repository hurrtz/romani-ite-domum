import {appendFileSync} from 'node:fs'
import {resident,wearer} from './identity.mjs'
import {posture} from './posture.mjs'
import {residentPose,grips} from './carriers/road.mjs'
import {request,key,SMALL} from './folk.mjs'
export {poses,complexion} from './identity.mjs'

// Everybody is a posed body in the clothes of their people (SPEC.md, pipeline). A scene says who does what: the
// resident, the heading, a pose and frame, and for work at hand a gesture with the places of hands and boots.
// The posture plans that movement, scripts/pose-carriers bends a body to it and the renderer dresses the body.
// → the near hand in world units from the feet, x towards the heading.
export function citizen(s,nation,id,dir,pose,frame,seated=false,gesture=null){
  const asked=request(wearer(nation),id,dir,pose,frame,gesture)
  s.flip=dir%2?-1:1
  // ALDER_FOLK_WANTED=<file> lists the movements the scenes ask for, while scripts/pose-carriers collects them:
  // a block stands where the figure will be.
  if(process.env.ALDER_FOLK_WANTED){
    appendFileSync(process.env.ALDER_FOLK_WANTED,key(asked)+'\n')
    s.rect(-6,-64,12,64,0x8d7f9c)
    return posture(resident(nation,id),dir,pose,frame,gesture).near.hand.map(n=>Math.round(n/2))
  }
  residentPose(s,asked,s.trade)
  // A hand that a scene sends to a place counts as being there: what it holds then agrees between people of
  // different builds. Otherwise report where the picture has the hand. Somebody aboard a sheet that keeps its
  // size is smaller there, and so is the reach of the hand.
  const size=s.embed?SMALL:1
  if(gesture&&asked.near)return asked.near.map(n=>Math.round(n/2*size))
  const [x,y]=grips(asked)
  return [Math.round(s.flip*x/2*size),Math.round(y/2*size)]
}

// Where the picture shows the near hand of a plain pose, in world units from the feet: [x, y], x to the right.
export function palm(nation,id,dir,pose,frame){
  if(process.env.ALDER_FOLK_WANTED)return [0,0]
  return grips(request(nation,id,dir,pose,frame,null)).slice(0,2).map(n=>Math.round(n)/2)
}
