# Builds of a body: the same character made shorter or taller, stouter or leaner, with stronger arms. The skin is
# reshaped where it stands at rest, before anything is fitted to it, so clothes, belt, hair and eyes follow by themselves
# and every picture of a person shows the same build. numpy only.
import numpy as np

TRUNK = ('hips', 'belly', 'chest')
LIMBS = {'upper': ('sh', 'el'), 'fore': ('el', 'wrist'), 'thigh': ('hip', 'knee'), 'shin': ('knee', 'ankle')}


def reshape(V, Wt, regions, real, b, spec):
    """V: the skin's points at rest (N×3, figure space: x across, y up, z ahead). Wt: their weights per bone (N×B),
    regions: the body part of each bone. real: the character's joints, b: its measures.
    spec: girth (trunk, 1 = as it is), arms, legs (how thick), chest (how broad), head (size), jaw (how wide the face).
    → the reshaped points."""
    girth, arms, legs = spec.get('girth', 1.0), spec.get('arms', 1.0), spec.get('legs', 1.0)
    chest, head, jaw = spec.get('chest', 1.0), spec.get('head', 1.0), spec.get('jaw', 1.0)
    V = np.array(V, dtype=float)
    names = sorted(set(regions))
    R = {r: Wt[:, [i for i, x in enumerate(regions) if x == r]].sum(1) for r in names}
    w = lambda r: R.get(r, np.zeros(len(V)))
    g = girth - 1
    # the trunk: wider all round, and more so in front of the spine than behind it
    across = 1 + w('belly') * g + w('hips') * 0.75 * g + w('chest') * (0.5 * g + (chest - 1))
    deep = 1 + w('belly') * g + w('hips') * 0.7 * g + w('chest') * (0.45 * g + 0.5 * (chest - 1))
    t = np.clip((V[:, 1] - b['hipY']) / b['torso'], 0, 1)
    zc = b['neckZ'] * t * t
    dz = V[:, 2] - zc
    front = np.where(dz > 0, 1 + (deep - 1) * 1.3, 1 + (deep - 1) * 0.7)
    out = V.copy()
    out[:, 0] = V[:, 0] * across
    out[:, 2] = zc + dz * front
    # the limbs: thicker round their own bone
    thick = {'upper': arms * (1 + 0.5 * g), 'fore': (1 + 0.7 * (arms - 1)) * (1 + 0.35 * g),
             'thigh': legs * (1 + 0.55 * g), 'shin': (1 + 0.7 * (legs - 1)) * (1 + 0.3 * g)}
    side = np.where(V[:, 0] >= 0, 1.0, -1.0)
    for r, (ja, jb) in LIMBS.items():
        k = w(r)
        if not k.any() or abs(thick[r] - 1) < 1e-6:
            continue
        a, c = np.array(real[ja], float), np.array(real[jb], float)
        A = np.stack([side * a[0], np.full(len(V), a[1]), np.full(len(V), a[2])], 1)
        D = np.stack([side * (c[0] - a[0]), np.full(len(V), c[1] - a[1]), np.full(len(V), c[2] - a[2])], 1)
        u = np.clip(((V - A) * D).sum(1) / (D * D).sum(1), 0, 1)[:, None]
        Q = A + D * u
        out += (V - Q) * ((thick[r] - 1) * k)[:, None]
    # the neck goes with trunk and arms; the head keeps its own size when the body is scaled, and a full face is wider
    neck_top = np.array([0, b['hipY'] + b['torso'], b['neckZ']])
    kn = w('neck')
    nf = 1 + kn * (0.45 * g + 0.35 * (arms - 1))
    out[:, 0] = np.where(kn > 0, out[:, 0] * nf, out[:, 0])
    out[:, 2] = np.where(kn > 0, neck_top[2] + (out[:, 2] - neck_top[2]) * nf, out[:, 2])
    kh = w('head')[:, None]
    grown = neck_top + (out - neck_top) * head
    grown[:, 0] *= jaw
    out = out + (grown - out) * kh
    return out
