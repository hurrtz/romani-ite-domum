// The pivot is measured from the plot. A sound is measured from the
// pivot, next to the object struck or handled during this batch.
export const layouts={
  shieldmaker:{at:[-3,26],scrape:[3,-16],stitch:[3,-21],hammer:[3,-20]},
  swordsmith:{at:[-3,26],fire:[-18,-15],anvil:[4,-17],sizzle:[23,-6],coins:[38,-15]},
  armourer:{at:[-3,26],coins:[0,-22],hammer:[2,-20],anvil:[7,-20]},
  cordwainer:{at:[-3,26],slice:[0,-16],stitch:[2,-18],mallet:[3,-14]},
  bowyer:{at:[-3,26],scrape:[3,-19],strain:[3,-16],pull:[3,-14],stitch:[10,-20]},
  toolwright:{at:[-3,26],chop:[2,-16],scrape:[3,-17],mallet:[6,-18]},
  mine:{at:[-2,22],granite:[15,-13],winch:[-5,-16],pail:[4,-11],sift:[28,-8]},
  foundry:{at:[-2,26],pour:[1,-17],sizzle:[23,-5],anvil:[32,7]},
  smith:{at:[-3,26],anvil:[4,-16],hammer:[8,-14],planks:[24,-5],second:[42,0]},
  pan:{at:[-3,27],sift:[-15,-16],coins:[24,-14]},
  mint:{at:[-3,26],fire:[-26,-20],hammer:[-4,-16],coins:[18,-16],second:[32,-16]},
  glassworks:{at:[-3,26],breath:[-19,-23],scrape:[3,-16],crystal:[24,-9],second:[30,-5],third:[36,-1]},
  kiln:{at:[-3,26],rake:[-21,-15],sift:[-18,2],planks:[10,-12]},
  curer:{at:[-3,26],slice:[-6,-18],sift:[-9,-22],stitch:[12,-18],cloth:[46,-23]},
  butcher:{at:[-3,26],chop:[-6,-18],scrape:[-9,-22],stitch:[12,-18],cloth:[46,-23]},
  saddler:{at:[-2,27],scrape:[0,-19],stitch:[0,-25],coins:[0,-14],cloth:[42,-27]},
  joiner:{at:[-3,27],saw:[-4,-17],scrape:[3,-18],hammer:[-5,-24],planks:[32,2],second:[12,10]},
  cooper:{at:[-3,27],scrape:[-3,-18],hoop:[-6,-23],hammer:[-4,-26],planks:[32,2],second:[12,10]},
  fitter:{at:[-3,27],anvil:[3,-16],sizzle:[23,-5],coins:[33,7]},
  inn:{at:[-3,28],brew:[-15,-22],ceramic:[12,-10],honey:[6,-14],whisk:[18,-16],toast:[-18,-12]},
  market:{at:[-3,28],cloth:[-29,-22],quill:[18,-14],stamp:[19,-13],coins:[12,-12]},
  pantry:{at:[-3,26],fire:[-26,-8],honey:[-16,-20],sizzle:[-26,-18],slice:[25,-13],cloth:[26,-12]},
  apiary:{at:[-3,26],bees:[-28,-19],cloth:[-27,-26],honey:[19,-19],ceramic:[33,-19]},
  stable:{at:[-4,24],water:[21,-8],sift:[11,-8],cloth:[-45,-16],coins:[-18,-18],hooves:[3,0]},
  ranch:{at:[-3,26],water:[15,-2],sift:[6,-3],cow:[8,-8],cloth:[-45,-15]},
  brew:{at:[-3,30],water:[4,-22],brew:[4,-22],flag:[-15,-7]},
  tanner:{at:[-2,31],water:[-27,-10],scrape:[12,-20],cloth:[12,-10]}
}

export function aprons(){
  const lines=['const BENCHES := {']
  for(const [kind,{at,...pins}] of Object.entries(layouts)){
    const parts=Object.entries({at,...pins}).map(([name,[x,y]])=>'"'+name+'":Vector2('+x+','+y+')')
    lines.push('\t"'+kind+'":{'+parts.join(', ')+'},')
  }
  return lines.join('\n')+'\n}\n'
}
