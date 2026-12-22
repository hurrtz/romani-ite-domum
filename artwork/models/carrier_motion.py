"""Bake the same joint solutions used to pose the dressed Blender rig.
Positions are pixels from the foot pivot. Positive Z faces the viewer.
Each frame keeps the torso, pelvis, head and sandal bases for local details.
"""
import json
import os
import sys
import zlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import folkrig as F
import folk_pose as P
import game_cast as G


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


def solve(request):
    pose, _ = P.pose_of(request)
    turn = P.facing(request['dir'], bool(request.get('side')))
    low = int(turn) % 8
    look = F.LOOKS[low]
    if turn != low:
        look = (look + F.LOOKS[(low + 1) % 8]) / 2
    pose['look'] = look * F.STEP
    return capture(F.solve(pose, F.Camera(turn * F.TAU / 8)))


def loads(clips):
    frames = {}
    moves = G.moves()
    for d, angle in enumerate(G.DIRS):
        for clip in clips:
            count = G.FRAMES[clip]
            for i in range(count):
                pose = moves[G.clip_key(clip, d)](i / count)
                pose['look'] = F.LOOKS[angle] * F.STEP
                frames[f'{clip}/{d}/{i}'] = capture(F.solve(pose, F.Camera(angle * F.TAU / 8)))
    return frames


def bake(directory):
    actors = [{} for _ in range(24)]
    with open(os.path.join(directory, 'poses')) as f:
        for line in sorted(set(f)):
            r = json.loads(line)
            actors[r['id']][line.strip()] = r
    for i, frames in enumerate(actors):
        if not frames:
            raise ValueError(f'No requests for actor {i}')
        G.fit(P.person(dict(n=0, id=i)))
        frames = {name: solve(r) for name, r in frames.items()}
        # Everybody brings what they made to the flag in both arms. A crew of
        # porters also shares a pole.
        porter = i in (0, 1, 2, 3, 4, 5, 12, 13, 14, 15, 16, 17)
        frames.update(loads(G.LADEN if porter else ('carry', 'lift')))
        with open(os.path.join(directory, f'{i}.motion'), 'wb') as out:
            out.write(zlib.compress(json.dumps(frames, separators=(',', ':')).encode(), 9))
        print('BAKED', i, len(frames), 'joint poses')


if __name__ == '__main__':
    bake(sys.argv[1])
