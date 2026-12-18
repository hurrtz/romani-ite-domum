# Fits the carrier's skeleton and poses (folkrig) to a Rigify character: its measures, its bind pose, and the numbers
# the poses need for a body of such proportions. Plain Python; used inside Blender (mech_build.py) and outside (checks).
import copy, json, math, os
import folkrig as F

HERE = os.path.dirname(os.path.abspath(__file__))


def joints(name='jack'):
    """Deform bones of the character {bone: {head, tail}}, in Blender axes (z up, the figure looks down -y)."""
    return json.load(open(os.path.join(HERE, name + '-joints.json')))


def measure(J, height=23.0):
    """→ k (scale to figure units), y0 (the hips' place front to back), P (Blender point → figure point), body (entries of BODY), bind (the bind pose)."""
    k = height / J['DEF-spine.006']['tail'][2]
    y0 = J['DEF-thigh.L']['head'][1]
    P = lambda v: [k * v[0], k * v[2], -k * (v[1] - y0)]
    hip, knee, ankle = P(J['DEF-thigh.L']['head']), P(J['DEF-shin.L']['head']), P(J['DEF-foot.L']['head'])
    sh, el, wr = P(J['DEF-upper_arm.L']['head']), P(J['DEF-forearm.L']['head']), P(J['DEF-hand.L']['head'])
    palm = F.add(wr, F.mul(F.unit(F.sub(P(J['DEF-hand.L']['tail']), wr)), 0.6 * k))      # the middle of the palm: where a hand takes hold
    hipY = hip[1] + 0.2
    neck = P(J['DEF-spine.006']['head'])
    head = k * (J['DEF-spine.006']['tail'][2] - J['DEF-spine.006']['head'][2])
    body = {'ankle': ankle[1], 'thigh': F.length(F.sub(knee, hip)), 'shin': F.length(F.sub(ankle, knee)), 'hipW': hip[0], 'hipY': hipY,
            'waist': k * J['DEF-spine.001']['head'][2] - hipY, 'belly': k * (J['DEF-spine.002']['head'][2] - J['DEF-spine.001']['head'][2]),
            'torso': neck[1] - hipY, 'neck': 0.0, 'neckZ': neck[2], 'shoulderW': sh[0], 'shoulderY': sh[1] - hipY, 'shoulderZ': sh[2],
            'head': [0.4 * head, head / 1.8, 0.43 * head], 'headZ': 0.2, 'upper': F.length(F.sub(el, sh)), 'fore': F.length(F.sub(palm, el)),
            'stance': ankle[0], 'legStretch': 1.0, 'turnout': 0.14}
    u = F.unit(F.sub(el, sh))
    ab = math.atan2(u[0], -u[1])
    w = F.mv(F.tr(F.rz(ab)), F.unit(F.sub(palm, el)))
    arm = {'sw': 0, 'ab': ab, 'el': math.atan2(w[2], -w[1]), 'turn': -w[0] / math.hypot(w[1], w[2])}
    bind = {'armL': dict(arm), 'armR': dict(arm), 'footL': [ankle[0], 0, ankle[2], 0, 0], 'footR': [-ankle[0], 0, ankle[2], 0, 0]}
    real = {'hip': hip, 'knee': knee, 'ankle': ankle, 'sh': sh, 'el': el, 'hand': palm, 'wrist': wr, 'neck': neck}
    return dict(k=k, y0=y0, P=P, body=body, bind=bind, real=real)


# How the carrier's moves are done by a body of these proportions (legs half the height, a short trunk, no stretching limbs).
POSES = dict(
    stand={'sw': 0.04, 'ab': 0.1, 'el': 0.3, 'turn': 0.12},
    walk={'stride': 3.8, 'width': 1.15, 'lift': 1.2, 'swing': 0.8, 'bob': 1, 'lean': 0.06, 'sway': 0.25, 'drop': 0.6, 'ab': 0.12, 'turn': 0.12},
    stretch=1.0, squat=6.7, back=1.7, lean=[-0.02, 1.24, -0.1], hipLean=[0.6, -0.04], nod=[0.55, -0.05],
    squatFeet=[1.9, 0.6, 0.3], free=[2.5, 11.2, 0.6], grip=[3.2, -0.9, 0], carryLean=0.02,
)
HELD, GROUND, HEEL, BALL = [0, 3.3, 4.2], [0, 2.25, 6.0], 0.6, 1.9


# One person's own build, set before apply (and so before mech_build.build): scale = their height against the
# character's own, ab = how much further the arms hang off a wider trunk, wide = how much further apart the feet go.
ADAPT = dict(scale=1.0, ab=0.0, wide=1.0)


def apply(M):
    """Sets folkrig up for the measured character M. Returns the bind skeleton."""
    s, ab, wide = ADAPT['scale'], ADAPT['ab'], ADAPT['wide']
    P = copy.deepcopy(POSES)
    for k in ('stand', 'walk'):
        P[k]['ab'] += ab
    P['walk'].update(width=P['walk']['width'] * wide, lift=P['walk']['lift'] * s, drop=P['walk']['drop'] * s)
    P['squat'], P['back'] = P['squat'] * s, P['back'] * s
    P['squatFeet'] = [P['squatFeet'][0] * s * wide, P['squatFeet'][1] * s, P['squatFeet'][2]]
    P['free'] = [P['free'][0] * s + 6 * ab, P['free'][1] * s, P['free'][2] * s]
    body = dict(M['body'], stance=M['body']['stance'] * wide)
    F.reshape(body=body, **P)
    F.HELD[:] = HELD
    F.GROUND[:] = GROUND
    F.HIGH[:] = [0, M['body']['hipY'] + HELD[1], HELD[2]]
    F.HEEL, F.BALL = HEEL * s, BALL * s
    return F.solve(dict(M['bind']))


def report():
    M = measure(joints())
    s0 = apply(M)
    b, R = F.BODY, M['real']
    print('scale', round(M['k'], 3), 'body', {k: (round(v, 2) if not isinstance(v, list) else [round(x, 2) for x in v]) for k, v in b.items() if k in M['body']})
    got = {'hip': s0['legL']['hip'], 'knee': s0['legL']['knee'], 'ankle': s0['legL']['ankle'], 'sh': s0['armL']['sh'], 'el': s0['armL']['el'], 'hand': s0['armL']['hand'], 'neck': s0['neck']}
    print('bind skeleton against the character, distance per joint:', {k: round(F.length(F.sub(got[k], R[k])), 2) for k in got})
    for clip in F.ORDER:
        n = F.CLIPS[clip]['frames']
        rows = []
        for f in range(n):
            s = F.build(clip, f)
            p = s['pose']
            miss = 0
            for S in 'LR':
                a = p.get('arm' + S) or {}
                if a.get('reach'):
                    want = s['at'](a['reach']) if a.get('space') == 'chest' else a['reach']
                    miss = max(miss, F.length(F.sub(want, s['arm' + S]['hand'])))
            leg = max((F.length(F.sub(s['leg' + S]['knee'], s['leg' + S]['hip'])) + F.length(F.sub(s['leg' + S]['ankle'], s['leg' + S]['knee']))) / (b['thigh'] + b['shin']) for S in 'LR')
            foot = 0
            for S, side in (('L', 1), ('R', -1)):
                ft = p.get('foot' + S) or [side * b['stance'], 0, 0]
                foot = max(foot, F.length(F.sub([ft[0], b['ankle'] + ft[1], ft[2]], s['leg' + S]['ankle'])))
            knee = min(math.degrees(math.acos(F.clamp(F.dot(F.unit(F.sub(s['leg' + S]['hip'], s['leg' + S]['knee'])), F.unit(F.sub(s['leg' + S]['ankle'], s['leg' + S]['knee']))), -1, 1))) for S in 'LR')
            elbow = min(math.degrees(math.acos(F.clamp(F.dot(F.unit(F.sub(s['arm' + S]['sh'], s['arm' + S]['el'])), F.unit(F.sub(s['arm' + S]['hand'], s['arm' + S]['el']))), -1, 1))) for S in 'LR')
            rows.append('%d: hand short %.2f, foot short %.2f, knee %3.0f°, elbow %3.0f°, hips %.1f, shoulder %s, head %s' % (f, miss, foot, knee, elbow, s['hips'][1], [round(v, 1) for v in s['armL']['sh']], [round(v, 1) for v in s['headC']]))
        print(clip); print('  ' + '\n  '.join(rows))


if __name__ == '__main__':
    report()
