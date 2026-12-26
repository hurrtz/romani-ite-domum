// Somebody who has run until they can run no more: they stop, the knees give, the hands catch the ground, and they lie
// down on their side. Places are [x, h, d] as in falling.mjs: x the way they were going, h up, d towards the viewer.
import {joints} from './falling.mjs'

// The boots stay where the last step has put them; from the knees on they lie on their toes.
const L=[-2,5,-4],R=[-7,5,4],flat=[[0,1,0],[1,0,.15]],flatR=[[0,1,0],[1,0,.35]]
const toes=[[.8,.55,0],[-.5,-.85,.1]],sole=[[.95,.2,.15],[-.2,-.7,.6]]
const keys=[
  {t:0,hips:[1,34,0],pelvis:[[.12,1,0],[.95,0,.3]],chest:[[.26,1,0],[.93,-.2,.35]],head:[[.45,1,0],[.9,-.42,.3]],
    legs:{L:{ankle:L,knee:[1,.15,.1],foot:flat},R:{ankle:R,knee:[1,.15,.3],foot:flatR}},
    arms:{L:{hand:[11,27,-8],el:[-1,-.6,-.3]},R:{hand:[7,25,11],el:[-1,-.6,.4]}}},
  // A hand to the chest, and the head comes up for air.
  {t:.3,hips:[0,32,0],pelvis:[[.05,1,0],[.95,0,.32]],chest:[[.02,1,.04],[.95,-.02,.38]],head:[[-.02,1,.02],[.93,.1,.35]],
    legs:{L:{ankle:L,knee:[1,.15,.1],foot:flat},R:{ankle:R,knee:[1,.15,.3],foot:flatR}},
    arms:{L:{hand:[7,26,-9],el:[-1,-.6,-.3]},R:{hand:[9,45,5],el:[-.3,-1,.9]}}},
  {t:.55,hips:[8,24,0],pelvis:[[.12,1,0],[.95,.05,.3]],chest:[[.4,.92,.03],[.88,-.32,.36]],head:[[.62,.8,.04],[.7,-.62,.34]],
    legs:{L:{ankle:[-2,5.6,-4],knee:[1,.1,.05],foot:[[.3,1,0],[1,-.3,.15]]},R:{ankle:[-7,5.6,4],knee:[1,.1,.2],foot:[[.3,1,0],[1,-.3,.3]]}},
    arms:{L:{hand:[19,24,-9],el:[-.6,-.8,-.4]},R:{hand:[17,32,8],el:[-.4,-1,.7]}}},
  // Both knees on the ground.
  {t:.8,hips:[11,19.5,0],pelvis:[[.16,1,0],[.95,-.05,.3]],chest:[[.58,.82,.02],[.78,-.5,.36]],head:[[.82,.6,.03],[.55,-.78,.34]],
    legs:{L:{ankle:[-3,5,-4],knee:[1,-.2,0],foot:toes},R:{ankle:[-8,5,4],knee:[1,-.2,.15],foot:toes}},
    arms:{L:{hand:[29,16,-9],el:[-.5,-.6,-.6]},R:{hand:[28,18,11],el:[-.5,-.6,.8]}}},
  // The hands catch them.
  {t:1.02,hips:[12,18,0],pelvis:[[.5,.9,0],[.88,-.4,.28]],chest:[[.86,.5,0],[.45,-.84,.34]],head:[[.95,.2,.06],[.2,-.95,.3]],
    legs:{L:{ankle:[-4,4.6,-4],knee:[1,-.2,0],foot:toes},R:{ankle:[-9,4.6,4],knee:[1,-.2,.15],foot:toes}},
    arms:{L:{hand:[39,2.6,-9],el:[-.5,.2,-1]},R:{hand:[37,2.6,12],el:[-.5,.2,1]}}},
  // They give, and the body rolls over onto the shoulder.
  {t:1.25,lying:.4,hips:[13,12.5,0],pelvis:[[.86,.42,-.1],[.35,-.35,.86]],chest:[[.95,.2,-.12],[.18,-.36,.92]],head:[[.95,-.05,-.1],[.1,-.45,.88]],
    legs:{L:{ankle:[-6,4.2,-1],knee:[.8,.1,.6],foot:toes},R:{ankle:[-11,4.6,7],knee:[.7,.2,.8],foot:toes}},
    arms:{L:{hand:[50,2.4,-5],el:[.4,.1,-1]},R:{hand:[41,2.6,18],el:[-.3,.4,1]}}},
  {t:1.45,lying:.9,still:true,hips:[14,7.6,0],pelvis:[[.97,.06,-.14],[.1,.1,1]],chest:[[.97,.08,-.2],[.12,.12,.98]],head:[[.95,-.06,-.24],[.14,.1,.98]],
    legs:{L:{ankle:[-9,3.8,5],knee:[.5,.05,1],foot:sole},R:{ankle:[-13,5,12],knee:[.45,.2,1],foot:sole}},
    arms:{L:{hand:[57,2.4,1],el:[.7,0,-.6]},R:{hand:[43,2.8,20],el:[-.2,.5,1]}}},
  {t:1.7,lying:1,still:true,hips:[14,7,0],pelvis:[[.97,.02,-.18],[.12,.3,.95]],chest:[[.96,.04,-.24],[.16,.34,.92]],head:[[.93,-.04,-.34],[.2,.28,.93]],
    legs:{L:{ankle:[-10,3.6,6],knee:[.45,.05,1],foot:sole},R:{ankle:[-14,4.6,13],knee:[.4,.22,1],foot:sole}},
    arms:{L:{hand:[57,2.4,2],el:[.7,0,-.6]},R:{hand:[41,2.4,21],el:[-.2,.5,1]}}}
]
export const last=keys.at(-1)
// Between two keys everything moves smoothly and never swings past one of them.
const numbers=v=>typeof v==='number'?[v]:Array.isArray(v)?v.flatMap(numbers):Object.values(v).flatMap(numbers)
const filled=(v,list)=>typeof v==='number'?list.shift():Array.isArray(v)?v.map(w=>filled(w,list)):Object.fromEntries(Object.entries(v).map(([a,w])=>[a,filled(w,list)]))
const shape=({hips,pelvis,chest,head,legs,arms})=>({hips,pelvis,chest,head,
  legs:{L:{ankle:legs.L.ankle,knee:legs.L.knee,foot:legs.L.foot},R:{ankle:legs.R.ankle,knee:legs.R.knee,foot:legs.R.foot}},
  arms:{L:{hand:arms.L.hand,el:arms.L.el},R:{hand:arms.R.hand,el:arms.R.el}}})
const rows=keys.map(k=>[...numbers(shape(k)),k.lying??0])
const slopes=rows.map((row,i)=>row.map((v,j)=>{
  if(!i||i===rows.length-1)return 0
  const l=(v-rows[i-1][j])/(keys[i].t-keys[i-1].t),r=(rows[i+1][j]-v)/(keys[i+1].t-keys[i].t)
  return l*r<=0?0:2*l*r/(l+r)
}))
function pose(t){
  t=Math.min(t,last.t)
  let i=0
  while(i<keys.length-2&&t>=keys[i+1].t)i++
  const w=keys[i+1].t-keys[i].t,u=(t-keys[i].t)/w,u2=u*u,u3=u2*u
  const list=rows[i].map((a,j)=>(2*u3-3*u2+1)*a+(u3-2*u2+u)*slopes[i][j]*w+(3*u2-2*u3)*rows[i+1][j]+(u3-u2)*slopes[i+1][j]*w)
  const lying=list.pop()
  return {...filled(shape(keys[0]),list),lying:lying<.02?0:lying,still:t>=1.4}
}

// Legs differ in length. The hips come up until knees and shoulders lie on the ground and not in it, or down until the boots
// reach their places.
export function fitted(id,t){
  const k=pose(t)
  for(let i=0;i<20;i++){
    const {p}=joints(id,k),deep=2.1-Math.min(...['L','R'].flatMap(s=>[p[s].knee[1],p[s].sh[1],p[s].el[1]+.8]))
    const miss=Math.max(...['L','R'].map(s=>Math.hypot(...p[s].ankle.map((v,j)=>v-k.legs[s].ankle[j]))))
    if(deep>.05)k.hips[1]+=Math.max(.2,deep*.6)
    else if(miss>.5)k.hips[1]-=Math.max(.2,miss*.6)
    else break
  }
  return k
}
