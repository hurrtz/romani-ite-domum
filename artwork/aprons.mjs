// The pivot is measured from the plot. A sound is measured from the
// pivot, next to the object struck or handled during this batch.
export const layouts={
  shieldmaker:{at:[-3,26],planks:[5,-12],mallet:[5,-13],scrape:[2,-13],chop:[9,-12],stitch:[8,-12],hammer:[8,-13],anvil:[5,-14]},
  swordsmith:{at:[-3,26],fire:[-33,-15],anvil:[9,-16],sizzle:[30,-6],hammer:[18,-14],coins:[45,-18]},
  armourer:{at:[-3,26],coins:[3,-14],anvil:[36,-20],hammer:[36,-20]},
  cordwainer:{at:[-3,26],slice:[9,-12],stitch:[-1,-14],mallet:[0,-18]},
  bowyer:{at:[-3,26],scrape:[-8,-14],strain:[13,-14],stitch:[9,-12],pull:[12,-17]},
  toolwright:{at:[-3,26],chop:[-22,-14],scrape:[15,-12],mallet:[19,-11],planks:[-23,-9]},
  mine:{at:[-2,22],granite:[17,-14],winch:[-33,-20],pail:[-37,-9],sift:[36,7]},
  foundry:{at:[-2,26],fire:[-42,-14],pour:[-44,6],sizzle:[2,6],anvil:[14,-14]},
  smith:{at:[-3,26],fire:[-44,-17],anvil:[7,-17],hammer:[11,-31],sizzle:[3,5]},
  pan:{at:[-3,27],water:[-16,-11],sift:[-12,-15],dig:[16,-2],coins:[43,-15]},
  mint:{at:[-3,26],fire:[-33,-11],hammer:[4,-19],coins:[25,-16]},
  glassworks:{at:[-3,26],fire:[-36,-15],breath:[-9,-23],scrape:[4,-13],crystal:[-2,-18]},
  kiln:{at:[-3,26],fire:[-24,-5],rake:[-20,0],dig:[-10,12],sift:[-29,5],planks:[-24,-4]},
  butcher:{at:[-3,26],chop:[-6,-15],scrape:[-24,-12],stitch:[-12,-18],cloth:[-24,-18]},
  saddler:{at:[-2,27],scrape:[-34,-15],stitch:[8,-12],coins:[9,-15],cloth:[0,-16]},
  joiner:{at:[-3,27],saw:[-11,-15],scrape:[3,-15],hammer:[-3,-6],planks:[32,2],second:[12,10]},
  fitter:{at:[-3,27],fire:[-44,-17],anvil:[33,-16],sizzle:[29,6],coins:[33,-17]},
  inn:{at:[-3,28],brew:[-15,-22],ceramic:[12,-10],honey:[6,-14],whisk:[18,-16],toast:[-18,-12]},
  market:{at:[-3,28],cloth:[-29,-22],quill:[18,-14],stamp:[19,-13],coins:[12,-12]},
  pantry:{at:[-3,26],fire:[-26,-8],water:[-16,-20],sizzle:[-26,-18],slice:[-17,-18],cloth:[22,-12]},
  apiary:{at:[-3,26],bees:[-28,-19],cloth:[-27,-26],honey:[19,-19],ceramic:[33,-19]},
  stable:{at:[-4,24],water:[21,-8],sift:[11,-8],cloth:[-45,-16],coins:[-18,-18],hooves:[3,0]},
  ranch:{at:[-3,26],water:[15,-2],sift:[6,-3],cow:[8,-8],cloth:[-45,-15]},
  brew:{at:[-3,30],water:[4,-22],brew:[4,-22],flag:[-15,-7]},
  fold:{at:[12,39],scrape:[-2,-12],fleece:[-38,-10],cloth:[-2,4]},
  tanner:{at:[-2,31],water:[-27,-10],scrape:[12,-20],cloth:[12,-10]}
}
// Every mine has the winch and the splitting table in the same place.
for(const kind of ['coalpit','goldpit','granitepit'])layouts[kind]=layouts.mine

export function aprons(){
  const lines=['const BENCHES := {']
  for(const [kind,{at,...pins}] of Object.entries(layouts)){
    const parts=Object.entries({at,...pins}).map(([name,[x,y]])=>'"'+name+'":Vector2('+x+','+y+')')
    lines.push('\t"'+kind+'":{'+parts.join(', ')+'},')
  }
  return lines.join('\n')+'\n}\n'
}
