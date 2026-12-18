# The skeleton of folk.js, ported line by line, so the Blender figure stands and moves on the same joints
# as the code-drawn one. Plain Python, no Blender: figure space is x across, y up, z toward the front.
import math
import os

TAU = math.pi * 2


def add(a, b): return [a[0] + b[0], a[1] + b[1], a[2] + b[2]]
def sub(a, b): return [a[0] - b[0], a[1] - b[1], a[2] - b[2]]
def mul(a, s): return [a[0] * s, a[1] * s, a[2] * s]
def dot(a, b): return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
def cross(a, b): return [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]
def length(a): return math.sqrt(dot(a, a))


def unit(a):
    l = length(a) or 1.0
    return [a[0] / l, a[1] / l, a[2] / l]


def mix(a, b, t): return [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t]


I3 = [1, 0, 0, 0, 1, 0, 0, 0, 1]


def mm(A, B):
    C = [0.0] * 9
    for r in range(3):
        for c in range(3):
            C[r * 3 + c] = A[r * 3] * B[c] + A[r * 3 + 1] * B[3 + c] + A[r * 3 + 2] * B[6 + c]
    return C


def mv(A, v): return [A[0] * v[0] + A[1] * v[1] + A[2] * v[2], A[3] * v[0] + A[4] * v[1] + A[5] * v[2], A[6] * v[0] + A[7] * v[1] + A[8] * v[2]]
def tr(A): return [A[0], A[3], A[6], A[1], A[4], A[7], A[2], A[5], A[8]]


def rx(a):
    c, s = math.cos(a), math.sin(a)
    return [1, 0, 0, 0, c, -s, 0, s, c]


def ry(a):
    c, s = math.cos(a), math.sin(a)
    return [c, 0, s, 0, 1, 0, -s, 0, c]


def rz(a):
    c, s = math.cos(a), math.sin(a)
    return [c, -s, 0, s, c, 0, 0, 0, 1]


def frame(y, hint):
    y = unit(y)
    z = sub(hint, mul(y, dot(hint, y)))
    if length(z) < 1e-5:
        z = sub([1, 0, 0], mul(y, y[0]))
    z = unit(z)
    x = cross(y, z)
    return [x[0], y[0], z[0], x[1], y[1], z[1], x[2], y[2], z[2]]


def clamp(v, a, b): return a if v < a else b if v > b else v


def smooth(t):
    t = clamp(t, 0, 1)
    return t * t * (3 - 2 * t)


def lerp(a, b, t): return a + (b - a) * t
def jsround(x): return math.floor(x + 0.5)


def key(t, keys, ease=smooth):
    """A value over a looping 0..1 timeline: keys = [[time, value], ...], eased between keys."""
    t -= math.floor(t)
    a = keys[-1]
    at = a[0] - 1
    blend = lambda p, q, u: mix(p, q, u) if isinstance(p, (list, tuple)) else lerp(p, q, u)
    for k in keys:
        if t < k[0]:
            return blend(a[1], k[1], ease((t - at) / ((k[0] - at) or 1)))
        a = k
        at = k[0]
    first = keys[0]
    return blend(a[1], first[1], ease((t - at) / ((first[0] + 1 - at) or 1)))


def ramp(u, keys, ease=smooth):
    """A value over a one-shot 0..1 timeline (no wrap): held before the first key and after the last."""
    if u <= keys[0][0]:
        return keys[0][1]
    for a, b in zip(keys, keys[1:]):
        if u <= b[0]:
            w = ease((u - a[0]) / ((b[0] - a[0]) or 1))
            return mix(a[1], b[1], w) if isinstance(a[1], (list, tuple)) else lerp(a[1], b[1], w)
    return keys[-1][1]


PITCH = math.pi / 6
VIEW = rx(PITCH)
LIGHT_W = unit([-0.44, 0.86, 0.30])
CELL = {'W': 128, 'H': 120, 'ox': 64, 'oy': 90, 'S': 2}
if os.environ.get('FOLK_CELL'):                  # another cell and scale than the prototype page's, e.g. the game's: 96,96,48,86,3.125
    _c = [float(v) for v in os.environ['FOLK_CELL'].split(',')]
    CELL = {'W': int(_c[0]), 'H': int(_c[1]), 'ox': int(_c[2]), 'oy': int(_c[3]), 'S': _c[4]}
BODY = {'ankle': 1.4, 'thigh': 2.4, 'shin': 2.4, 'hipW': 2.3, 'hipY': 6.0, 'waist': 2.8, 'belly': 1.0, 'torso': 6.7, 'shoulderW': 4.9, 'shoulderY': 5.2,
        'chest': [4.6, 3.1, 3.6], 'neck': 2.9, 'head': [4.6, 4.3, 4.5], 'upper': 3.2, 'fore': 3.0, 'arm': 1.25, 'leg': 1.75, 'hem': 5.2, 'stance': 2.8}
STEP = math.pi / 24
def quant(a): return jsround(a / STEP) * STEP
GRID_ARM, GRID_LEG = 0.5, 0.5
LOOKS = [0, -3, -4, -1, 0, 1, 4, 3]
PX = 1 / (CELL['S'] * math.cos(PITCH))          # how many units lift a thing by one pixel on screen


def ik(a, c, l1, l2, pole, stretch=None):
    d = sub(c, a)
    L = length(d)
    reach = (l1 + l2) * 0.998
    if L > reach:
        k = min(stretch or 1, L / reach)
        l1 *= k
        l2 *= k
        if L > reach * k:
            d = mul(d, reach * k / L)
            L = reach * k
            c = add(a, d)
    if L < 0.05:
        L = 0.05
    dr = mul(d, 1 / L)
    along = (l1 * l1 - l2 * l2 + L * L) / (2 * L)
    h = math.sqrt(max(0, l1 * l1 - along * along))
    side = sub(pole, mul(dr, dot(pole, dr)))
    side = [0, 0, 1] if length(side) < 1e-5 else unit(side)
    return add(a, add(mul(dr, along), mul(side, h))), c


class Camera:
    """The camera a figure is posed for: joints are moved onto its pixel grid, a parent first."""

    def __init__(self, yaw, S=CELL['S'], snapping=True):
        self.yaw, self.S, self.snapping = yaw, S, snapping
        self.Y = ry(yaw)
        self.T = mm(VIEW, self.Y)
        self.Tt = tr(self.T)

    def snap(self, p, ph=0):
        if not self.snapping:
            return p
        T, Tt, S = self.T, self.Tt, self.S
        x = (T[0] * p[0] + T[1] * p[1] + T[2] * p[2]) * S
        y = (T[3] * p[0] + T[4] * p[1] + T[5] * p[2]) * S
        dx = (jsround(x - ph + 1e-5) + ph - x) / S
        dy = (jsround(y - ph + 1e-5) + ph - y) / S
        return [p[0] + Tt[0] * dx + Tt[1] * dy, p[1] + Tt[3] * dx + Tt[4] * dy, p[2] + Tt[6] * dx + Tt[7] * dy]


def solve(p, cam=None, b=BODY):
    snap = cam.snap if cam else (lambda v, ph=0: v)
    s = {'pose': p, 'cam': cam}
    lean, twist, tilt = p.get('lean') or 0, p.get('twist') or 0, p.get('side') or 0
    hipLean = lean * 0.3 if p.get('hipLean') is None else p['hipLean']
    hipTwist, hipRoll = p.get('hipTwist') or 0, p.get('hipRoll') or 0
    r = p.get('root')
    root = s['root'] = snap([r[0] if r else 0, b['hipY'] + (r[1] if r else 0), r[2] if r else 0])
    Rp = s['Rp'] = mm(ry(hipTwist), mm(rz(hipRoll), rx(hipLean)))
    Rm = s['Rm'] = mm(ry((twist + hipTwist) / 2), mm(rz((tilt + hipRoll) / 2), rx((lean + hipLean) / 2)))
    Rs = s['Rs'] = mm(ry(twist), mm(rz(tilt), rx(lean)))
    s['hips'] = snap(add(root, mv(Rp, [p.get('sway') or 0, 0, 0])))
    s['waist'] = add(root, mv(Rp, [0, b['waist'], 0]))
    base = s['base'] = snap(add(add(s['waist'], mv(Rm, [0, b['belly'], 0])), [0, p.get('breath') or 0, 0]))
    at = s['at'] = lambda v: add(base, mv(Rs, [v[0], v[1] - b['waist'] - b['belly'], v[2]]))
    hd = p.get('head') or [0, 0, 0]
    Rh = s['Rh'] = mm(ry(quant(hd[1] + (p.get('look') or 0))), mm(rz(quant(hd[2])), rx(quant(hd[0]))))
    s['neck'] = at([0, b['torso'] + b['neck'] * 0.4, b.get('neckZ', 0.3)])
    s['headC'] = snap(add(s['neck'], mv(Rh, [0, b['head'][1] * 0.9, b.get('headZ', 0.5)])))
    for side in (1, -1):
        a = (p.get('armL') if side > 0 else p.get('armR')) or {}
        arm = {}
        sh = at([side * b['shoulderW'], b['shoulderY'], b.get('shoulderZ', 0)])
        want = None
        if a.get('reach'):
            want = at(a['reach']) if a.get('space') == 'chest' else a['reach']
        if want:
            d = mv(tr(Rs), unit(sub(want, sh)))
            sh = add(sh, mv(Rs, [-side * 0.9 * clamp(-side * d[0], 0, 1), 0.6 * max(0, d[1]), 0.6 * clamp(d[2], -0.5, 1)]))
        else:
            sh = add(sh, mv(Rs, [0, a.get('shrug') or 0, 1.0 * math.sin(a.get('sw') or 0)]))
        sh = arm['sh'] = snap(sh, GRID_ARM)
        if want:
            mid, end = ik(sh, snap(want, GRID_ARM), b['upper'], b['fore'], mv(Rs, a.get('pole') or [side * 0.7, -0.5, -1]), a.get('stretch') or 1.25)
            arm['el'] = snap(mid, GRID_ARM)
            arm['hand'] = snap(end, GRID_ARM)
        else:
            Ra = mm(Rs, mm(rx(-(a.get('sw') or 0)), rz(side * (0.4 if a.get('ab') is None else a['ab']))))
            e = 0.5 if a.get('el') is None else a['el']
            arm['el'] = snap(add(sh, mv(Ra, [0, -b['upper'], 0])), GRID_ARM)
            arm['hand'] = snap(add(arm['el'], mul(mv(Ra, unit([-side * (0.3 if a.get('turn') is None else a['turn']), -math.cos(e), math.sin(e)])), b['fore'])), GRID_ARM)
        arm['R'] = frame(sub(arm['el'], arm['hand']), mv(Rs, [0, 0, 1]))
        s['armL' if side > 0 else 'armR'] = arm
        f = (p.get('footL') if side > 0 else p.get('footR')) or [side * b['stance'], 0, 0]
        hip = snap(add(s['hips'], mv(Rp, [side * b['hipW'], -0.2, 0])), GRID_LEG)
        mid, end = ik(hip, snap([f[0], b['ankle'] + f[1], f[2]], GRID_LEG), b['thigh'], b['shin'], mv(Rp, [side * 0.25, 0.15, 1]), b.get('legStretch', 1.12))
        yaw = side * b.get('turnout', 0.3) if len(f) < 4 or f[3] is None else f[3]
        s['legL' if side > 0 else 'legR'] = {'hip': hip, 'knee': snap(mid, GRID_LEG), 'ankle': snap(end, GRID_LEG), 'R': mm(ry(yaw), rx(f[4] if len(f) > 4 and f[4] else 0))}
    return s


# ---------- poses ----------
def stand():
    a = FIT['stand']
    return {'armL': dict(a), 'armR': dict(a)}


def rest_pose():
    """The pose the model is built and bound in: arms well off the body so sleeve and trunk do not touch."""
    return {'armL': {'sw': 0, 'ab': 1.0, 'el': 0.15, 'turn': 0}, 'armR': {'sw': 0, 'ab': 1.0, 'el': 0.15, 'turn': 0}}


HEEL, BALL = 1.6, 2.5
# What the poses take from the body they are made for (see reshape). These are the numbers of the code-drawn figures.
FIT = {'walk': {}, 'squat': 2.7, 'stand': {'sw': 0.05, 'ab': 0.18, 'el': 0.5, 'turn': 0.2}, 'stretch': 1.4,
       'squatFeet': [3.4, 0.3, 0.35], 'free': [5.2, 7.4, 0.4], 'back': 1.2, 'lean': [-0.04, 0.66, -0.1], 'hipLean': [0.32, -0.04], 'nod': [0.2, -0.12],
       'grip': [3.2, -0.4, 0], 'carryLean': 0.03}


def step_at(ph, side, o):
    A, stride = BODY['ankle'], o['stride']

    def on_heel(z0, al):
        c, s = math.cos(al), math.sin(al)
        return [A * c + HEEL * s - A, z0 - HEEL + HEEL * c - A * s, -al]

    def on_ball(z0, be):
        c, s = math.cos(be), math.sin(be)
        return [A * c + BALL * s - A, z0 + BALL + A * s - BALL * c, be]

    ph -= math.floor(ph)
    if ph < 0.5:                                   # on the ground, carried back under the body
        u = ph * 2
        z0 = stride * (1 - 2 * u)
        f = on_heel(z0, 0.4 * (1 - u / 0.25)) if u < 0.25 else on_ball(z0, 0.75 * smooth((u - 0.55) / 0.45)) if u > 0.55 else [0, z0, 0]
    else:                                          # in the air
        v = (ph - 0.5) * 2
        a, b = on_ball(-stride, 0.75), on_heel(stride, 0.4)
        f = [lerp(a[0], b[0], v) + o['lift'] * math.sin(math.pi * math.pow(v, 0.85)), lerp(a[1], b[1], 0.6 * smooth(v) + 0.4 * v), lerp(a[2], b[2], smooth(clamp(v * 1.25, 0, 1)))]
    return [side * o['width'], f[0], f[1], side * 0.16, f[2]]


def walk(t, **over):
    o = {'stride': 3.0, 'width': 2.4, 'lift': 1.4, 'swing': 1, 'bob': 1, 'lean': 0.1, 'sway': 0.45, 'drop': 0, 'ab': 0.2, 'turn': 0.18}
    o.update(FIT['walk'])
    o.update(over)
    a = t * TAU
    c, late = math.cos(a), math.cos(a - 0.6)
    arm = lambda k, l: {'sw': 0.5 * o['swing'] * k + 0.05, 'ab': o['ab'], 'turn': o['turn'], 'el': 0.5 + 0.4 * o['swing'] * (0.5 + 0.5 * l)}
    return {'root': [0, -PX * o['bob'] * math.sin(2 * a) - o['drop'], 0], 'sway': o['sway'] * math.sin(a), 'lean': o['lean'],
            'footL': step_at(t, 1, o), 'footR': step_at(t + 0.5, -1, o), 'armR': arm(c, late), 'armL': arm(-c, -late)}


HELD = [0, 2.3, 5.9]            # where a load rides, in chest space
CRATE = [3.0, 2.2, 2.2]         # half size of the crate
GRASP = 3.2


def holding():
    w = GRASP
    return {'armL': {'reach': [w, HELD[1] - 0.9, HELD[2]], 'space': 'chest', 'pole': [0.9, -0.3, -0.5], 'stretch': FIT['stretch']},
            'armR': {'reach': [-w, HELD[1] - 0.9, HELD[2]], 'space': 'chest', 'pole': [-0.9, -0.3, -0.5], 'stretch': FIT['stretch']}}


def idle(t, load=False):
    pose = stand()
    if load:
        pose.update(holding())
    f = jsround(t * 4) % 4
    if f == 1:
        pose['breath'] = PX
    if f == 3:
        pose['blink'] = True
    if load:
        pose['crate'] = 'held'
    return pose


def walking(t):
    return walk(t)


def carrying(t):
    pose = walk(t, lean=FIT['carryLean'])
    pose.update(holding())
    pose['crate'] = 'held'
    return pose


HIGH, GROUND = [0, 8.3, 5.9], [0, 2.25, 6.5]


def handling(down, free, held):
    """Somebody squatting over a crate: down = how far the squat has gone, free = how far the hands have left the crate."""
    c = mix(HIGH, GROUND, down)
    g, fr, ft, ln, hl, nod = FIT['grip'], FIT['free'], FIT['squatFeet'], FIT['lean'], FIT['hipLean'], FIT['nod']
    hand = lambda side: mix(add(c, [side * g[0], g[1], g[2]]), [side * fr[0], fr[1], fr[2]], free)
    return {'lean': ln[0] + ln[1] * down + ln[2] * free, 'hipLean': hl[0] * down + hl[1] * free, 'root': [0, -FIT['squat'] * down, -FIT['back'] * down], 'head': [nod[0] * down + nod[1] * free, 0, 0],
            'footL': [ft[0], 0, ft[1], ft[2]], 'footR': [-ft[0], 0, ft[1], -ft[2]],
            'armL': {'reach': hand(1), 'pole': [0.9, -0.2, -0.6], 'stretch': FIT['stretch']}, 'armR': {'reach': hand(-1), 'pole': [-0.9, -0.2, -0.6], 'stretch': FIT['stretch']},
            'crate': ('at', c) if held else ('at', GROUND), 'prop': not held}


def reshape(body=None, high=None, walk=None, squat=None, **fit):
    """Fits the poses to a body of other measures than the code-drawn one (whose numbers are the defaults above):
    body = changed entries of BODY, high = how high a crate rides when the figure stands and holds it,
    walk = changed entries of the walk, squat = how far the hips sink over a crate; any other entry of FIT by name."""
    if body:
        BODY.update(body)
    if high is not None:
        HIGH[1] = high
    if walk:
        FIT['walk'] = dict(walk)
    if squat is not None:
        FIT['squat'] = squat
    for k, v in fit.items():
        assert k in FIT, k
        FIT[k] = v


def putting_down(t, n=8):
    """One shot, played once: stands with the crate, squats, sets it down, lets go and straightens."""
    u = t * n / (n - 1)
    down = ramp(u, [[0, 0], [0.42, 1], [0.6, 1], [1, 0]])
    free = ramp(u, [[0.5, 0], [1, 1]])
    return handling(down, free, u < 0.5)


def picking_up(t, n=8):
    """One shot: stands empty-handed over the crate, squats, takes hold, lifts and stands with it."""
    u = t * n / (n - 1)
    down = ramp(u, [[0, 0], [0.4, 1], [0.58, 1], [1, 0]])
    free = ramp(u, [[0, 1], [0.5, 0]])
    return handling(down, free, u >= 0.5)


def working(t):
    """The code-drawn carrier's own work cycle (trades.js), kept for checking the port."""
    down = key(t, [[0, 0], [0.25, 1], [0.34, 1], [0.5, 0], [0.6, 0], [0.75, 1], [0.8, 1]])
    free = key(t, [[0, 0], [0.34, 0], [0.5, 1], [0.6, 1], [0.75, 0]])
    return handling(down, free, t < 0.3 or t >= 0.74)


CLIPS = {
    'stand': {'frames': 4, 'pose': idle},
    'walk': {'frames': 8, 'pose': walking},
    'carry': {'frames': 8, 'pose': carrying},
    'pickup': {'frames': 8, 'pose': picking_up},
    'putdown': {'frames': 8, 'pose': putting_down},
}
ORDER = ['stand', 'walk', 'carry', 'pickup', 'putdown']


def build(clip, frame, dir=None, snapping=True):
    """The solved skeleton of one picture: a clip, a frame of it, and (for a sprite) one of the eight facings."""
    c = CLIPS[clip]
    pose = c['pose'](frame / c['frames'])
    cam = None
    if dir is not None:
        pose['look'] = LOOKS[dir] * STEP
        cam = Camera(dir * TAU / 8, snapping=snapping)
    s = solve(pose, cam)
    crate = pose.get('crate')
    if crate == 'held':
        s['crate'] = {'c': s['at'](HELD), 'R': s['Rs']}
    elif crate:
        s['crate'] = {'c': list(crate[1]), 'R': I3}
    s['prop'] = bool(pose.get('prop'))
    return s


if __name__ == '__main__':                       # python3 folkrig.py → joints of a few pictures, to compare with folk.js
    import json
    out = {}
    for name, fn, n in [('walk', walking, 8), ('work', working, 12), ('idle', idle, 4), ('pickup', picking_up, 8), ('putdown', putting_down, 8)]:
        for f in range(n):
            for d in (None, 1, 6):
                pose = fn(f / n)
                cam = None
                if d is not None:
                    pose['look'] = LOOKS[d] * STEP
                    cam = Camera(d * TAU / 8)
                s = solve(pose, cam)
                out['%s/%d/%s' % (name, f, d)] = [s['root'], s['hips'], s['base'], s['headC'], s['armL']['sh'], s['armL']['el'], s['armL']['hand'], s['armR']['hand'],
                                                  s['legL']['hip'], s['legL']['knee'], s['legL']['ankle'], s['legR']['knee'], s['legR']['ankle'], s['Rh'][:3], s['legL']['R'][:3]]
    print(json.dumps(out))
