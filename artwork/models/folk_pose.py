# From what the game's scenes ask of a figure to a pose of the model.
# The game's art build (artwork/folk.mjs there) names a figure by what is seen of it: which way it heads, how its legs
# stand or step, and where in the picture its hands are. Here that becomes a pose in the round for folkrig.solve:
# a hand is put on its line of sight at the side of the body it belongs to, and the trunk follows a hand out of reach.
# No bpy: python3 folk_pose.py check <wanted.jsonl> prints how well the requests can be met.
import os, sys, json, math
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import folkrig as F
import game_cast as G
from folkrig import add, sub, mul, dot, length, unit, clamp

S = F.CELL['S']
UP = 1 / (S * math.cos(F.PITCH))        # figure units that lift something by one pixel in the picture
HAND, FOOT = 2.0, 1.6                   # how far from the middle of the body a hand works and a foot stands
FORCE_SIDE = bool(os.environ.get('FOLK_SIDE'))
BASE = ('walk', 'laden', 'idle', 'strike', 'stir', 'tow', 'greet')


def facing(d, side=False):
    """→ which way a figure is turned, in eighths of a turn from facing the camera. A figure in the open heads along
    the map's roads (1, 7, 3, 5). At a workplace drawn from the side it is turned half a step further towards that side,
    since what it reaches for lies along the picture and not down a road."""
    return [1.5, 6.5, 2.5, 5.5][d] if side else G.DIRS[d]


def camera(d, side=False, snapping=False):
    return F.Camera(facing(d, side) * F.TAU / 8, snapping=snapping)


def lift(cam, X, Y, a):
    """→ the point at the side a (figure space: x across) that is seen X pixels right of and Y below the foot point."""
    T = cam.T
    z = (X / S - T[0] * a) / T[2]
    y = (-Y / S - T[3] * a - T[5] * z) / T[4]
    return [a, y, z]


def seen(cam, p):
    """→ where a point is in the picture: pixels right of and below the foot point."""
    T = cam.T
    return [(T[0] * p[0] + T[1] * p[1] + T[2] * p[2]) * S, -(T[3] * p[0] + T[4] * p[1] + T[5] * p[2]) * S]


def pose_of(r):
    """→ the pose, and how far the hands stay short of where they are asked to be (figure units)."""
    d, b = r['dir'], F.BODY
    base = r['pose'] in BASE
    bench = bool(r.get('side')) or (FORCE_SIDE and not base)
    cam = camera(d % 2 if base else d, bench)    # a plain pose is the same movement from every side: read as seen from the front
    sight = [cam.T[6], cam.T[7], cam.T[8]]
    flip = -1 if d % 2 else 1
    near = 1 if d % 2 else -1                    # the side of the arm towards the camera (+1 is the left)
    legs, t = r['legs'], r.get('f', 0) / 8
    if legs == 'walk':
        pose = F.walk(t)
    elif r['pose'] == 'idle':
        pose = G.idle(t)
    else:
        pose = F.stand()
    root = list(pose.get('root') or [0, 0, 0])
    drop = r.get('drop', 0)
    root[1] -= (max(0, drop) if legs == 'walk' else max(-2, drop)) * UP
    reach_leg = (b['thigh'] + b['shin']) * 0.985

    def lower_for(feet):
        """Hips no higher than both legs reach."""
        for side, f in feet:
            h = math.hypot(f[0] - side * b['hipW'] - root[0], f[2] - root[2])
            top = f[1] + b['ankle'] + math.sqrt(max(0.5, reach_leg ** 2 - h * h)) + 0.2
            root[1] = min(root[1], top - b['hipY'])

    if legs == 'sit':
        root[2] -= 0.8
        pose['footL'], pose['footR'] = [FOOT, 0, 3.0, 0.1], [-FOOT, 0, 3.0, -0.1]
    elif legs == 'wide':
        feet = [(side, [side * (FOOT + 0.3), 0, -3.0 if side == near else 3.0, side * 0.35]) for side in (1, -1)]
        lower_for(feet)
        pose['footL'], pose['footR'] = feet[0][1], feet[1][1]
    elif legs == 'boots':
        feet = []
        for i, side in ((0, near), (1, -near)):
            x, y, toe = r['boots'][i]
            p = lift(cam, flip * x, y, side * FOOT)
            if p[1] < 1.2:
                p[1] = 0.0
            feet.append((side, [p[0], p[1], p[2], side * 0.2, -0.5 * toe]))
        lower_for(feet)
        for side, f in feet:
            pose['footL' if side > 0 else 'footR'] = f
    elif legs == 'stand' and drop > 0:
        root[2] -= 0.3 * drop * UP                # somebody who squats sits back
    pose['root'] = root
    lean = (pose.get('lean') or 0) + math.asin(clamp(r.get('lean', 0) / (S * b['torso'] * 1.05), -0.5, 0.75))
    pose['lean'] = lean
    if r.get('nod'):
        pose['head'] = [clamp(r['nod'] * 0.12, -0.45, 0.6), 0, 0]
    want = {}
    for name, side in (('near', near), ('far', -near)):
        h = r.get(name)
        if h:
            want['armL' if side > 0 else 'armR'] = (side, lift(cam, flip * h[0], h[1], side * HAND))
    if len(want) == 2:
        pose['twist'] = clamp(0.06 * (want['armR'][1][2] - want['armL'][1][2]), -0.4, 0.4)
    short = 0.0
    if want:
        arm = (b['upper'] + b['fore']) * 1.03
        first = root[1]
        # How far the body may give way to a hand. At a bench, on a ladder, with a tool, or where the scene itself
        # bends the figure down, it bends and squats as far as it takes. Somebody who just stands or walks in the
        # open keeps their bearing: the scenes were drawn for a body whose hands hang lower, and a hand that is
        # asked a little too low stays that little short instead.
        # Nobody walks in a crouch, and nobody leans back to reach behind.
        free = not base and not bench and legs in ('walk', 'stand') and r.get('drop', 0) < 3 and abs(r.get('lean', 0)) < 4
        deep = (0.5 if base else 0.6 if free else 1.8) if legs == 'walk' else 0.8 if free else 3.4
        bow = pose['lean'] + 0.3 if free else 1.05
        upright = pose['lean'] - 0.12

        def place(sh, p, side):
            """Along its line of sight a hand may go where the arm reaches: it stays where it is in the picture.
            → the point nearest to p that the arm reaches from the shoulder sh, on the hand's own side of the body,
            and by how much the arm is too short for the whole line."""
            lo, hi = -6.0, 6.0
            if abs(sight[0]) > 1e-6:
                t1, t2 = (side * 0.3 - p[0]) / sight[0], (side * 5.5 - p[0]) / sight[0]
                lo, hi = max(lo, min(t1, t2)), min(hi, max(t1, t2))
            d = sub(p, sh)
            along = dot(d, sight)
            inside = along * along - (dot(d, d) - arm * arm)
            if inside >= 0:
                a, z = max(lo, -along - math.sqrt(inside)), min(hi, -along + math.sqrt(inside))
                if a <= z:
                    return add(p, mul(sight, clamp(0.0, a, z))), 0.0
            q = add(p, mul(sight, clamp(-along, lo, hi)))
            return q, length(sub(q, sh)) - arm

        for k, (side, p) in want.items():
            pose[k] = {'reach': list(p), 'pole': [side * 0.7, -0.5, -1], 'stretch': 1.06}
        for turn in range(12):
            s = F.solve(pose, None)
            short, moved = 0.0, False
            for k, (side, p) in want.items():
                sh = s[k]['sh']
                q, over = place(sh, p, side)
                pose[k]['reach'] = q
                if over <= 0.05 or turn == 11:               # the last turn only puts the hands where the body now lets them be
                    short = max(short, over)
                    continue
                short = max(short, over)
                to = unit(sub(q, sh))
                dz, dy = to[2] * over, to[1] * over
                # somebody reaches down and ahead by bending over, the hips going back a little, and only then by the knees
                ahead = dy < 0 and to[2] > 0.25 and legs != 'sit'
                bend = dz + (0.8 * -dy if ahead else 0)
                new_lean = clamp(pose['lean'] + clamp(bend / b['torso'], -0.25, 0.3), min(upright, -0.1), bow)
                spent = ahead and new_lean < 1.0
                new_y = root[1] + ((0.2 if spent else 0.8) * dy if dy < 0 else min(dy, 0.3))
                new_y = clamp(new_y, first - deep, first + 0.6) if legs != 'sit' else root[1]
                new_z = root[2]
                if legs == 'stand':
                    back = 0.22 * b['torso'] * (math.sin(max(0, new_lean)) - math.sin(max(0, pose['lean'])))
                    new_z = clamp(root[2] + (0 if ahead else 0.25 * dz) - back, -1.8, 1.6)
                if (new_lean, new_y, new_z) != (pose['lean'], root[1], root[2]):
                    pose['lean'], root[1], root[2] = new_lean, new_y, new_z
                    moved = True
            if not moved:
                break
        if legs == 'wide':
            lower_for(feet)
    return pose, short


def shown(r, s):
    """→ [near hand x, y, far hand x, y, head x, y] of a solved pose as the picture shows them (pixels from the foot point)."""
    cam = camera(r['dir'], bool(r.get('side')))
    near = 'armL' if r['dir'] % 2 else 'armR'
    far = 'armR' if r['dir'] % 2 else 'armL'
    out = []
    for p in (s[near]['hand'], s[far]['hand'], s['headC']):
        out += [round(v) for v in seen(cam, p)]
    return out


def person(r):
    return [p for p in G.LOOKS[r['n']]['people'] if p['id'] == r['id']][0]


def heads():
    """→ for every resident the middle of the head of somebody who just stands, heading to the lower right: pixels from
    the foot point. Scenes that bring something to the mouth read these (artwork/folk.mjs, head)."""
    out = []
    for nation in range(len(G.LOOKS)):
        row = []
        for p in sorted(G.LOOKS[nation]['people'], key=lambda p: p['id']):
            G.fit(p)
            row.append([round(v, 1) for v in seen(camera(0), F.solve(F.stand(), None)['headC'])])
        out.append(row)
    return out


if __name__ == '__main__':
    mode, path = sys.argv[1], sys.argv[2]
    if mode == 'heads':
        json.dump(heads(), open(path, 'w'))
        sys.exit()
    by = {}
    for line in open(path):
        if line.strip():
            r = json.loads(line)
            by.setdefault((r['n'], r['id']), {})[line.strip()] = r
    worst, n, bad, shorts = {}, 0, 0, []
    for (nation, i), rs in sorted(by.items()):
        if len(sys.argv) > 3 and nation != int(sys.argv[3]):
            continue
        G.fit(person({'n': nation, 'id': i}))
        for r in rs.values():
            pose, short = pose_of(r)
            n += 1
            shorts.append(short)
            if short > 0.4:
                bad += 1
                k = (r['pose'], r['legs'], r['dir'] >= 2)
                if short > worst.get(k, (0,))[0]:
                    worst[k] = (short, r)
    print(n, 'requests,', bad, 'with a hand more than 0.4 units short')
    print('  by how much:', ' '.join('>%.1f: %d' % (lim, sum(1 for v in shorts if v > lim)) for lim in (0.4, 0.8, 1.5, 2.5, 4)))
    for k, (short, r) in sorted(worst.items(), key=lambda kv: -kv[1][0]):
        print('%-22s %.2f  %s' % (k, short, json.dumps(r)[:170]))
