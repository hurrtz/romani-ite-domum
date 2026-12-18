# One of the game's residents, in every pose its scenes ask for (folk_pose.py reads the requests).
# Run: FOLK_CELL=128,128,64,108,3.5 Blender -b --factory-startup --disable-autoexec <rig file> -P folk_build.py -- <raw dir> nation=0 id=7 wanted=<requests.jsonl>
#   options: only=<pose,pose>  limit=<n>  blend=<file to save>
# Writes <raw dir>/<nation>-<id>/<number>.png, four times the game's size, and index.json: [[request, what is seen of hands and head], ...]
import bpy, os, sys, json, time
from mathutils import Matrix
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import folkrig as F
import cast as CA
import cast_build as CBD
import carrier_build as CB
import carrier_render as CR
import mech_build as MB
import game_cast as G
import folk_pose as P


def apply(kit, r):
    """Poses the model for one request. → the solved pose"""
    body = kit.body
    pose, short = P.pose_of(r)
    turn = P.facing(r['dir'], bool(r.get('side')))
    low = int(turn) % 8
    pose['look'] = (F.LOOKS[low] + F.LOOKS[(low + 1) % 8]) / 2 * F.STEP if turn != low else F.LOOKS[low] * F.STEP
    s = F.solve(pose, F.Camera(turn * F.TAU / 8))
    if r.get('near') and r['pose'] != 'greet':        # hands that work hold something
        s['fistL'] = s['fistR'] = 1.0
    MB.apply_pose(body.arm, s, body.R)
    for ob in kit.worn:                               # a long skirt hangs while its wearer stands or walks
        CBD.drape(ob, 0.0 if r['legs'] == 'walk' else CBD.folded(s))
    body.crate.hide_viewport = body.crate.hide_render = True
    kit.head.matrix_world = kit.eyes.matrix_world = Matrix.Translation(CB.B(s['headC'])) @ CB.M3(s['Rh']).to_4x4()
    kit.eyes.hide_viewport = kit.eyes.hide_render = bool(pose.get('blink'))
    for ob in kit.worn:                               # no shield on the arm in a game or at drill
        if ob.name.startswith('Shield'):
            ob.hide_viewport = ob.hide_render = bool(r.get('play'))
    bpy.context.view_layer.update()
    return s, turn, short


if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--') + 1:]
    root = args[0]
    opt = dict(a.split('=', 1) for a in args[1:])
    nation, i = int(opt['nation']), int(opt['id'])
    t0 = time.time()
    person = P.person({'n': nation, 'id': i})
    wanted, seen = [], set()
    for line in open(opt['wanted']):
        line = line.strip()
        if line and line not in seen:
            seen.add(line)
            r = json.loads(line)
            if r['n'] == nation and r['id'] == i and (not opt.get('only') or r['pose'] in opt['only'].split(',')):
                wanted.append((line, r))
    if opt.get('limit'):
        wanted = wanted[:int(opt['limit'])]
    build = G.build_of(person)
    G.MF.ADAPT.update(build['adapt'])
    body = CBD.Body(build['body'], build['tall'], build['shape'])
    for m, ramp in G.mats(nation, person).items():
        CB.MATS[m] = {'ramp': ramp, 'spec': 0}
    key = 'folk-%d-%02d' % (nation, i)
    CA.TRADES[key] = G.trade(nation, person)
    kit = CBD.Kit(body, key)
    out = os.path.join(root, '%d-%02d' % (nation, i))
    os.makedirs(out, exist_ok=True)
    scene = body.scene
    cam, sun = CR.straight_setup(scene)
    scene.render.image_settings.compression = 40      # stored unpacked, a resident's pictures take 600 MB
    index, worst = [], 0.0
    s0 = F.solve(F.stand(), None)                     # where the head is when somebody just stands, heading to the lower right
    head = [round(v, 1) for v in P.seen(P.camera(0), s0['headC'])]
    for n, (line, r) in enumerate(wanted):
        s, turn, short = apply(kit, r)
        worst = max(worst, short)
        CR.straight_aim(cam, sun, turn)
        scene.render.filepath = os.path.join(out, '%05d.png' % n)
        bpy.ops.render.render(write_still=True)
        index.append([line, P.shown(r, s)])
    json.dump(dict(head=head, pictures=index), open(os.path.join(out, 'index.json'), 'w'))
    print('RENDERED', key, G.folk(person), len(index), 'pictures', round(time.time() - t0, 1), 's, a hand at most %.2f short' % worst)
    if opt.get('blend'):
        bpy.ops.wm.save_as_mainfile(filepath=opt['blend'])
