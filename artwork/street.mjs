import {reseed} from './pixels.mjs'
import {elevation} from './elevation.mjs'
import {shopBack} from './shopbacks.mjs'

export const villagePlots=new Set()
const shores=['aur','saffron','fjord','jade']
export function local(home,point){
  return point.map((v,i)=>(v-home.pivot[i])*.5)
}
export function points(rows,key){
  const vectors=rows.map(home=>'Vector2('+local(home,home[key]).join(', ')+')')
  return '['+vectors.join(', ')+']'
}

// A group of shops shares one atlas and one shore. Link a name to its
// numbered frame and to measurements in its native image. Reseed per site
// so a change in one garden does not move scatter on an adjacent plot.
export function street(s,n,turf,window,smoke,pennant,folder){
  return function place(id,kind,size,radius,variants){
    villagePlots.add(kind)
    const home={size,radius,...variants[n]}
    const [x,y]=home.pivot
    if(!Number.isInteger(x+y)||x<=0||y<=0||x>=home.size[0]||y>=home.size[1])
      throw Error('Bad pivot for '+kind+' '+shores[n])
    reseed(299*id)
    const source=folder+'/'+kind+'-'+shores[n]+'.png'
    const fit=elevation(s,id,n,turf,window,smoke,source,home)
    if(s.rear&&fit&&!home.back)shopBack(s,fit.door,fit.width,n,fit.slope,kind)
    for(const mast of home.masts??[])pennant(...local(home,mast).map(Math.round))
    return home
  }
}
