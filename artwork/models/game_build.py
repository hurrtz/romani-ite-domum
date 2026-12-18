# The game's carriers as pictures: every one of game_cast.people() that is this body, in the game's eight directions,
# walking, standing, carrying in both arms, setting down, carrying one end of a pole, lowering it. Blender's own render
# at four times the game's cell; game_pack.mjs shrinks and packs them. A load is drawn by the game, so for the laden
# pictures a second picture says which part of the figure is in front of the load (the arm on the camera's side).
# Every person has a build of their own (height, girth, arms: game_cast.BUILDS), so one run makes one person.
# Run: FOLK_CELL=96,96,48,86,3.5 Blender -b --factory-startup --disable-autoexec <rig file> -P game_build.py -- <out dir> slot=3
#   options: nation=0  clips=walk,carry  dirs=0,2  frames=0,4  blend=<file to save>      (scripts/render-folk runs all twelve for each community)
import bpy, sys, os, json, time
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import cast_build as CBD
import game_cast as G
MB, CR, F, CB, CA = CBD.MB, CBD.CR, CBD.F, CBD.CB, CBD.CA


def near_groups(body):
    """Two vertex groups on the skin: forearm and hand of the left and of the right arm. A mask on one of them leaves
    just that arm in the picture."""
    skin = body.skin
    for S, sign in (('L', 1), ('R', -1)):
        faces = [i for i, r in enumerate(body.face_region) if r in ('fore', 'hand') and body.FC[i][0] * sign > 0]
        verts = sorted(set(int(v) for v in body.tri[faces].reshape(-1)))
        g = skin.vertex_groups.new(name='near' + S)
        g.add(verts, 1.0, 'REPLACE')
    m = skin.modifiers.new('Near', 'MASK')
    m.show_viewport = m.show_render = False
    return m


def render(body, kit, mask, out, clips=None, dirs=None, frames=None):
    scene, T = body.scene, kit.T
    os.makedirs(out, exist_ok=True)
    cam, sun = CR.straight_setup(scene)
    n_pic = 0
    for d in (dirs if dirs is not None else range(len(G.DIRS))):
        facing = G.DIRS[d]
        for clip in clips or G.CLIPS:
            key = G.clip_key(clip, d)
            for f in range(G.FRAMES[clip]):
                if frames is not None and f not in frames:
                    continue
                kit.pose(key, f, facing)
                CR.straight_aim(cam, sun, facing)
                scene.render.filepath = os.path.join(out, '%s-%d-%d.png' % (clip, d, f))
                bpy.ops.render.render(write_still=True)
                n_pic += 1
                # in front of the load: the near arm. Seen from behind, somebody who carries in both arms hides the load
                # with the whole body, which needs no second picture.
                if clip in G.LADEN and (clip in G.ONE_HAND or d not in (2, 3, 7)):
                    hidden = [ob for ob in kit.col.objects if not ob.hide_render]
                    for ob in hidden:
                        ob.hide_render = ob.hide_viewport = True
                    mask.vertex_group = 'near' + G.NEAR[d]
                    mask.show_viewport = mask.show_render = True
                    bpy.context.view_layer.update()
                    scene.render.filepath = os.path.join(out, '%s-%d-%d.near.png' % (clip, d, f))
                    bpy.ops.render.render(write_still=True)
                    mask.show_viewport = mask.show_render = False
                    for ob in hidden:
                        ob.hide_render = ob.hide_viewport = False
                    n_pic += 1
    return n_pic


if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--') + 1:]
    root = args[0]
    opt = dict(a.split('=', 1) for a in args[1:])
    nums = lambda key: [int(v) for v in opt[key].split(',')] if opt.get(key) else None
    nation, slot = int(opt.get('nation', 0)), int(opt['slot'])
    t0 = time.time()
    person = [p for p in G.people(nation) if p['slot'] == slot][0]
    build = G.build_of(person)
    name = build['body']
    G.MF.ADAPT.update(build['adapt'])
    body = CBD.Body(name, build['tall'], build['shape'])
    mask = near_groups(body)
    print('BODY', name, G.folk(person), 'cell', F.CELL, round(time.time() - t0, 1))
    first = None
    for p in [person]:
        t1 = time.time()
        for m, ramp in G.mats(nation, p).items():
            CB.MATS[m] = {'ramp': ramp, 'spec': 0}
        key = G.name_of(nation, p)
        CA.TRADES[key] = G.trade(nation, p)
        kit = CBD.Kit(body, key)
        first = first or kit
        n = render(body, kit, mask, os.path.join(root, key), clips=opt['clips'].split(',') if opt.get('clips') else G.LADEN, dirs=nums('dirs'), frames=nums('frames'))
        kit.show(False)
        print('RENDERED', key, n, 'pictures', round(time.time() - t1, 1))
    if opt.get('blend') and first:
        first.show(True)
        body.paint(CA.painter(first.w, body.ctx))
        first.pose('idle', 0, None)
        bpy.ops.wm.save_as_mainfile(filepath=opt['blend'])
        print('SAVED', opt['blend'])
