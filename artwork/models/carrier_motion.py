"""Bake the same joint solutions used to pose the dressed Blender rig.
Positions are pixels from the foot pivot. Positive Z faces the viewer.
Each frame keeps the torso, pelvis, head and sandal bases for local details.
"""
import json
import os
import sys
import zlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import folk_build as B
from folk_build import F, G, CBD, CA, CB


def capture(s):
    view = s['cam'].T
    def project(p):
        x, y, z = F.mv(view, p)
        return [round(a * F.CELL['S'], 3) for a in (x, -y, z)]

    def axes(m):
        return [project(a) for a in (m[:3], m[3:6], m[6:])]

    frame = {k: project(s[k]) for k in ('hips', 'waist', 'base', 'neck', 'headC')}
    for part in ('Rp', 'Rs', 'Rh'):
        frame[part] = axes(F.tr(s[part]))
    for side in 'LR':
        arm, leg = s['arm' + side], s['leg' + side]
        frame[side] = {k: project(p) for limb in (arm, leg) for k, p in limb.items() if k != 'R'}
        frame[side]['foot'] = axes(F.tr(leg['R']))
    frame['blink'] = bool(s['pose'].get('blink'))
    return frame


def bake(directory, number):
    person = B.P.person(dict(n=0, id=number))
    build = G.build_of(person)
    G.MF.ADAPT.update(build['adapt'])
    body = CBD.Body(build['body'], build['tall'], build['shape'])
    for material, ramp in G.mats(0, person).items():
        CB.MATS[material] = dict(ramp=ramp, spec=0)
    key = 'road-%d' % number
    CA.TRADES[key] = G.trade(0, person)
    kit = CBD.Kit(body, key)
    frames = {}
    with open(os.path.join(directory, 'poses')) as f:
        for line in dict.fromkeys(f):
            r = json.loads(line)
            if r['n'] == 0 and r['id'] == number:
                solved, _, _ = B.apply(kit, r)
                frames[line.strip()] = capture(solved)
    if not any('"pose":"grip"' in k for k in frames):
        raise ValueError('Missing gestures for the rest at the flag')
    for d, angle in enumerate(G.DIRS):
        for clip in G.LADEN:
            for i in range(G.FRAMES[clip]):
                frames[f'{clip}/{d}/{i}'] = capture(kit.pose(G.clip_key(clip, d), i, angle))
    with open(os.path.join(directory, f'{number}.motion'), 'wb') as out:
        out.write(zlib.compress(json.dumps(frames, separators=(',', ':')).encode(), 9))
    print('BAKED', number, len(frames), 'joint poses')


if __name__ == '__main__':
    where, resident = sys.argv[sys.argv.index('--') + 1:]
    bake(where, int(resident))
