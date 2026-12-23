import {reseed} from './pixels.mjs'
import {elevation,local,proportion,measured,measures,picture,row} from './elevation.mjs'
import {shopBack} from './shopbacks.mjs'
import {shores} from './identity.mjs'
import {lucerna} from './lucerna.mjs'
import {bench} from './posticum.mjs'

export const villagePlots=new Set()
export {local,proportion,measured}
export function points(rows,key){
  const vectors=rows.map(home=>'Vector2('+local(home,home[key]).join(', ')+')')
  return '['+vectors.join(', ')+']'
}

// A group of shops shares one atlas and one shore. Link a name to its
// numbered frame and to measurements in its native image. Reseed per site
// so a change in one garden does not move scatter on an adjacent plot.
// The stage names the community (s.culture); n is the look it wears.
export function street(s,n,turf,window,smoke,pennant,folder){
  const culture=s.culture??n
  return function place(id,kind,size,radius,variants){
    villagePlots.add(kind)
    const source=picture(folder,kind,culture)
    const home=proportion(kind,{size,radius,...row(folder,kind,variants,culture)})
    if(measures[source])Object.assign(home,measures[source])
    const [x,y]=home.pivot
    if(!Number.isInteger(x+y)||x<=0||y<=0||x>=home.size[0]||y>=home.size[1])
      throw Error('Bad pivot for '+kind+' '+shores[culture])
    reseed(299*id)
    const fit=elevation(s,id,n,turf,window,smoke,source,home)
    if(s.rear&&fit&&!home.back){
      // Only the weavers hang their cloth out at the back.
      if(culture&&kind==='loom')shopBack(s,fit.door,fit.width,n,fit.slope,kind)
      else bench(s,fit.door,fit.width,fit.slope,culture)
    }
    if(culture===0&&!s.rear&&home.door&&!home.glass?.length&&!home.fire?.length&&!home.lanterns?.length)lucerna(s,home,window)
    for(const mast of home.masts??[])pennant(...local(home,mast).map(Math.round))
    return home
  }
}
