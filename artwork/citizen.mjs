import {resident} from './identity.mjs'
import {posture} from './posture.mjs'
import {residentPose} from './carriers/road.mjs'
import {request,find,place,SMALL} from './folk.mjs'
export {lineages,poses,complexion} from './identity.mjs'

// Everybody is a picture of a posed model (SPEC.md, pipeline). A scene says who does what: the resident,
// the heading, a pose and frame, and for work at hand a gesture with the places of hands and boots.
// The posture still plans that movement. The library has the picture of it.
// → the near hand in world units from the feet, x towards the heading.
export function citizen(s,nation,id,dir,pose,frame,seated=false,gesture=null){
  const asked=request(nation,id,dir,pose,frame,gesture)
  const found=find(asked)
  s.flip=dir%2?-1:1
  if(!found){
    // Only while scripts/render-folk lists what the scenes ask for: a block where the figure will stand.
    s.rect(-6,-64,12,64,0x8d7f9c)
    return posture(resident(nation,id),dir,pose,frame,gesture).near.hand.map(n=>Math.round(n/2))
  }
  if(!s.roadCrew||!residentPose(s,asked))place(s,...found)
  // A hand that a scene sends to a place counts as being there: what it holds then agrees between people of
  // different builds. Otherwise report where the picture has the hand. Somebody aboard a sheet that keeps its
  // size is smaller there, and so is the reach of the hand.
  const size=s.embed?SMALL:1
  if(gesture&&asked.near)return asked.near.map(n=>Math.round(n/2*size))
  return [Math.round(s.flip*found[1][1]/2*size),Math.round(found[1][2]/2*size)]
}
