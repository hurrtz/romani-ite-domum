# Builds the carrier in Blender: meshes fused from simple solids, a skeleton, skin weights and the five clips.
# Runs inside Blender (live through the MCP add-on, or `Blender -b -P carrier_build.py -- out.blend`).
# The figure is laid out in "figure space" (x across, y up, z toward the front, one unit = two sprite pixels)
# and converted to Blender's axes (z up, the figure looks down -Y) on the way in.
import bpy, bmesh, math, os, sys, json, importlib
import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import folkrig as F
importlib.reload(F)

# The Blender carrier has a build of its own: slimmer than the code-drawn figures (whose measures are folkrig's
# defaults), with legs a little longer. The poses are fitted to it: the crate rides higher, the walk is narrower,
# the squat deeper.
SLIM = dict(body={'hipW': 2.0, 'shoulderW': 4.0, 'chest': [3.6, 2.6, 2.7], 'arm': 1.1, 'leg': 1.45, 'stance': 2.5, 'hipY': 6.4, 'thigh': 2.6, 'shin': 2.6, 'hem': 5.4},
            high=8.7, walk={'width': 2.1}, squat=3.1)
F.reshape(**SLIM)

SCENE = 'Carrier'
CM = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))                 # figure space → Blender space


def B(p): return Vector((p[0], -p[2], p[1]))
def M3(R): return CM @ Matrix((R[0:3], R[3:6], R[6:9])) @ CM.transposed()
def np3(R): return np.array([R[0:3], R[3:6], R[6:9]], dtype=float)
def fig(co): return np.stack([co[:, 0], co[:, 2], -co[:, 1]], 1)   # Blender points (N×3) → figure space


# ---------- materials: the tone ramps of the code-drawn figures ----------
MATS = json.load(open(os.path.join(HERE, 'mats.json')))
MATS['eye'] = {'ramp': [[40, 28, 22]] * 5}
MATS['mouth'] = {'ramp': [[196, 104, 68]] * 5}
MAT_NAMES = []                                                   # index = the number stored on every face


def lin(c): c /= 255.0; return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def material(name):
    """'ochre', or 'cap-1' for the same cloth one tone darker."""
    if name not in MAT_NAMES:
        MAT_NAMES.append(name)
    m = bpy.data.materials.get('folk.' + name)
    if m:
        return m
    base, shift = name, 0
    for tail, d in (('+1', 1), ('-1', -1), ('-2', -2)):
        if name.endswith(tail):
            base, shift = name[:-2], d
    spec = MATS[base]
    rgb = [lin(c) for c in spec['ramp'][max(0, min(4, 2 + shift))]]
    m = bpy.data.materials.new('folk.' + name)
    m.diffuse_color = (*rgb, 1)
    m.roughness = 0.45 if spec.get('spec') else 0.9
    m.metallic = 0.8 if spec.get('spec') else 0.0
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get('Principled BSDF')
    if bsdf:
        bsdf.inputs['Base Color'].default_value = (*rgb, 1)
        bsdf.inputs['Roughness'].default_value = m.roughness
        bsdf.inputs['Metallic'].default_value = m.metallic
    return m


# ---------- solids ----------
def E(c, r, mat, m=None, **o):
    return dict(t='ell', c=list(c), r=list(r) if isinstance(r, (list, tuple)) else [r, r, r], m=m or F.I3, mat=mat, **o)


def T2(a, b, ra, rb, mat, **o):
    return dict(t='cap', a=list(a), b=list(b), ra=ra, rb=rb, round=o.pop('round', True), mat=mat, **o)


def X(c, h, mat, m=None, **o):
    return dict(t='box', c=list(c), r=list(h), m=m or F.I3, mat=mat, **o)


def sd_of(p, Q):
    """How far the points Q (figure space) are outside a solid; negative inside."""
    if p['t'] == 'cap':
        a, b = np.array(p['a'], float), np.array(p['b'], float)
        ab = b - a
        L2 = float(ab @ ab) or 1e-9
        raw = ((Q - a) @ ab) / L2
        t = np.clip(raw, 0, 1)
        r = p['ra'] + (p['rb'] - p['ra']) * t
        if p['round']:
            return np.linalg.norm(Q - (a + t[:, None] * ab), axis=1) - r
        return np.maximum(np.linalg.norm(Q - (a + raw[:, None] * ab), axis=1) - r, np.maximum(-raw, raw - 1) * math.sqrt(L2))
    P = (Q - np.array(p['c'], float)) @ np3(p['m'])
    r = np.array(p['r'], float)
    if p['t'] == 'ell':
        k0 = np.linalg.norm(P / r, axis=1)
        k1 = np.linalg.norm(P / (r * r), axis=1)
        return k0 * (k0 - 1) / np.maximum(k1, 1e-9)
    q = np.abs(P) - r
    return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(axis=1), 0)


def local_of(p, Q):
    """Points in the solid's own unit space: a ball of radius one, a cube from -1 to 1, or (how far along a stick, 0, 0)."""
    if p['t'] == 'cap':
        a, b = np.array(p['a'], float), np.array(p['b'], float)
        ab = b - a
        t = np.clip(((Q - a) @ ab) / (float(ab @ ab) or 1e-9), 0, 1)
        return np.stack([t, np.zeros_like(t), np.zeros_like(t)], 1)
    return ((Q - np.array(p['c'], float)) @ np3(p['m'])) / np.array(p['r'], float)


def prim_matrix(p):
    r = p['r']
    return Matrix.Translation(B(p['c'])) @ (M3(p['m']) @ Matrix.Diagonal((r[0], r[2], r[1]))).to_4x4()


def unit_fig(v): return (v.x, v.z, -v.y)                         # a point of a unit solid, Blender axes → figure axes


def add_prim(bm, p, k, layers):
    lv, lf = layers
    # What this solid adds is told by its mark, not by its place in the list: Blender reuses the slots of deleted
    # faces (a cut hairline, the open underside of a cap), so new faces do not always come last. 0 = not yet marked.
    fresh_f = lambda: [f for f in bm.faces if f[lf] == 0]
    fresh_v = lambda: [v for v in bm.verts if v[lv] == 0]
    seg = p.get('seg', 48)
    if p['t'] == 'ell':
        mat = prim_matrix(p)
        bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=seg // 2, radius=1.0, matrix=mat)
    elif p['t'] == 'box':
        mat = prim_matrix(p)
        bmesh.ops.create_cube(bm, size=2.0, matrix=mat)
        inv = mat.inverted()
        for axis, cuts in (('x', p.get('cuts_x', [])), ('y', p.get('cuts_y', []))):
            for c in cuts:
                bm.verts.ensure_lookup_table(); bm.edges.ensure_lookup_table(); bm.faces.ensure_lookup_table()
                faces = fresh_f()
                geom = faces + list({e for f in faces for e in f.edges}) + list({v for f in faces for v in f.verts})
                co = mat @ (Vector((c, 0, 0)) if axis == 'x' else Vector((0, 0, c)))
                no = (mat.to_3x3() @ (Vector((1, 0, 0)) if axis == 'x' else Vector((0, 0, 1)))).normalized()
                bmesh.ops.bisect_plane(bm, geom=geom, dist=1e-5, plane_co=co, plane_no=no, clear_inner=False, clear_outer=False)
    else:
        a, b = B(p['a']), B(p['b'])
        d = b - a
        L = d.length or 1e-6
        rot = Vector((0, 0, 1)).rotation_difference(d / L).to_matrix().to_4x4()
        bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=seg, radius1=p['ra'], radius2=p['rb'], depth=L, matrix=Matrix.Translation((a + b) / 2) @ rot)
        if p['round']:
            bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=seg // 2, radius=p['ra'], matrix=Matrix.Translation(a) @ rot)
            bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=seg // 2, radius=p['rb'], matrix=Matrix.Translation(b) @ rot)
    bm.verts.ensure_lookup_table(); bm.faces.ensure_lookup_table()
    if p['t'] != 'cap':
        inv = prim_matrix(p).inverted()
        if p.get('shape'):                                       # reshape in unit space (the lobes of the cap)
            mat = prim_matrix(p)
            for v in fresh_v():
                x, y, z = p['shape'](*unit_fig(inv @ v.co))
                v.co = mat @ Vector((x, -z, y))
        if p.get('hole'):                                        # cut away part of the shell (the hairline, the underside of the cap)
            gone = [f for f in fresh_f() if p['hole'](*unit_fig(inv @ f.calc_center_median()))]
            bmesh.ops.delete(bm, geom=gone, context='FACES')
            bm.verts.ensure_lookup_table(); bm.faces.ensure_lookup_table()
    for v in fresh_v():
        v[lv] = k + 1
    for f in fresh_f():
        f[lf] = k + 1


def window_scene(scene):
    win = bpy.context.window or bpy.context.window_manager.windows[0]
    if win.scene != scene:
        win.scene = scene
    return win


def make_object(scene, name, prims, fuse=None, sharp=3.0):
    """One mesh from a list of solids. fuse = (voxel size, smoothing rounds) welds them into a single skin."""
    bm = bmesh.new()
    layers = (bm.verts.layers.int.new('prim_v'), bm.faces.layers.int.new('prim_f'))
    for k, p in enumerate(prims):
        add_prim(bm, p, k, layers)
    if not fuse:
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    scene.collection.objects.link(ob)
    if fuse:
        m1 = ob.modifiers.new('Remesh', 'REMESH'); m1.mode = 'VOXEL'; m1.voxel_size = fuse[0]; m1.adaptivity = 0.0; m1.use_smooth_shade = True
        m2 = ob.modifiers.new('Smooth', 'SMOOTH'); m2.factor = 0.5; m2.iterations = fuse[1]
        ob.modifiers.new('Tri', 'TRIANGULATE')
        bpy.context.view_layer.update()
        dg = bpy.context.evaluated_depsgraph_get()
        welded = bpy.data.meshes.new_from_object(ob.evaluated_get(dg), depsgraph=dg)
        ob.modifiers.clear()
        ob.data = welded
        bpy.data.meshes.remove(me)
        me = welded
        me.name = name
    nv, nf = len(me.vertices), len(me.polygons)
    co = np.empty(nv * 3, 'f'); me.vertices.foreach_get('co', co)
    V = fig(co.reshape(-1, 3).astype(float))
    fv = np.empty(nf * 3, 'i'); me.polygons.foreach_get('vertices', fv)
    FC = V[fv.reshape(-1, 3)].mean(axis=1)
    if fuse:
        owner_f = np.stack([sd_of(p, FC) for p in prims], 1).argmin(1)
        W = np.exp(-sharp * np.maximum(np.stack([sd_of(p, V) for p in prims], 1), 0))
        W /= W.sum(1, keepdims=True)
    else:
        owner_f = np.empty(nf, 'i'); me.attributes['prim_f'].data.foreach_get('value', owner_f)
        owner_v = np.empty(nv, 'i'); me.attributes['prim_v'].data.foreach_get('value', owner_v)
        owner_f -= 1; owner_v -= 1
        W = np.zeros((nv, len(prims))); W[np.arange(nv), owner_v] = 1
    # what every face is made of, which part it belongs to, and how it is lit
    names, fmat, fgrp, fcls, fflat = [], np.zeros(nf, 'i'), np.zeros(nf, 'i'), np.zeros(nf, 'i'), np.zeros(nf, 'i')
    for k, p in enumerate(prims):
        sel = np.nonzero(owner_f == k)[0]
        if not len(sel):
            continue
        local = local_of(p, FC[sel])
        for i, at in enumerate(sel):
            name = (p['pat'](*local[i]) if p.get('pat') else None) or p['mat']
            material(name)
            if name not in names:
                names.append(name)
            fmat[at] = MAT_NAMES.index(name)
        fgrp[sel] = GROUPS.index(p.get('grp', 'body'))
        fcls[sel] = CLASSES.index(p.get('cls', 'fig'))
        fflat[sel] = 1 if p['t'] == 'box' else 0
    for nm in names:
        me.materials.append(material(nm))
    slot = {MAT_NAMES.index(nm): i for i, nm in enumerate(names)}
    me.polygons.foreach_set('material_index', np.array([slot[m] for m in fmat], 'i'))
    for nm, arr in (('fmat', fmat), ('fgrp', fgrp), ('fcls', fcls), ('fflat', fflat)):
        a = me.attributes.get(nm) or me.attributes.new(nm, 'INT', 'FACE')
        a.data.foreach_set('value', arr)
    me.polygons.foreach_set('use_smooth', (fflat == 0))
    # skin weights: every solid names its bones; on a fused skin they blend where solids run into each other
    weights = {}
    for k, p in enumerate(prims):
        bones = p['bones'](local_of(p, V)[:, 0]) if callable(p['bones']) else p['bones']
        for bone, w in bones.items():
            weights[bone] = weights.get(bone, 0) + W[:, k] * w
    for bone, w in weights.items():
        vg = ob.vertex_groups.new(name=bone)
        for i in np.nonzero(w > 0.004)[0]:
            vg.add([int(i)], float(w[i]), 'REPLACE')
    me.update()
    return ob


GROUPS = ['body', 'armL', 'armR', 'handL', 'handR', 'legL', 'legR', 'belt', 'buckle', 'neck', 'head', 'hair', 'hat', 'load', 'prop', 'face', 'strap', 'pouch']
CREASE = {'armL': 0.7, 'armR': 0.7, 'handL': 0.5, 'handR': 0.5, 'belt': 3.0, 'buckle': 0.25, 'pouch': 3.0, 'strap': 3.0}      # sprite pixels of depth before a line is drawn
CLASSES = ['fig', 'low', 'head', 'load', 'lit', 'face']


# ---------- the lines of hair and cap, as in folk.js ----------
HAIRLINE = [[0, 0.56], [0.7, 0.5], [1.0, 0.16], [1.35, -0.28], [1.9, -0.42], [3.15, -0.48]]
TEETH = 3.0
def saw(v): return abs((v % 1 + 1) % 1 - 0.5) * 4 - 1
def fringe(az): return 0.11 * saw(az * TEETH + 0.25) if abs(az) < 0.7 else 0.07 * saw(az * TEETH + 0.25) if abs(az) > 2.1 else 0


def rim_at(keys, az):
    a = keys[0]
    for k in keys:
        if az <= k[0]:
            return F.lerp(a[1], k[1], F.smooth((az - a[0]) / ((k[0] - a[0]) or 1)))
        a = k
    return a[1]


def below_hairline(x, y, z):
    el = math.asin(F.clamp(y, -1, 1))
    return el < rim_at(HAIRLINE, abs(math.atan2(x, z))) + fringe(math.atan2(x, z))


TILT, FACE = 0.42, 0.42
SEAMS, SEAM_TURN = 7, 0.35


def on_seam(x, y, z):
    a = (math.atan2(x, z) + SEAM_TURN) * SEAMS / F.TAU
    return abs(a - round(a)) * F.TAU / SEAMS * math.sqrt(max(0, 1 - y * y)) < 0.05


def cap_shape(x, y, z):                                          # a soft cap is gathered into lobes between its seams
    k = 1 - 0.035 * math.cos((math.atan2(x, z) + SEAM_TURN) * SEAMS) * F.clamp((0.85 - y) / 0.6, 0, 1) * F.clamp((y + 0.35) / 0.3, 0, 1)
    return x * k, y, z * k


def boards(x, y, z):
    if abs(y) > 0.7 or abs(x) > 0.84:
        return 'crate+1'
    if abs(x) < 0.07 or abs(abs(x) - 0.44) < 0.06:
        return 'crate-1'
    return None


def on_head(s, az, el, lift=0):
    el += FACE
    h = F.BODY['head']
    d = [math.sin(az) * math.cos(el), math.sin(el), math.cos(az) * math.cos(el)]
    return F.add(s['headC'], F.mv(s['Rh'], [d[0] * (h[0] + lift), d[1] * (h[1] + lift), d[2] * (h[2] + lift)])), F.mv(s['Rh'], d)


# ---------- the body ----------
def hug(solids, c, u, w, n=28, clear=0.12, far=7.0):
    """A band laid round a body: n points in the plane through c spanned by u and w, each just clear of every solid."""
    r = np.arange(far, 0, -0.02)
    dirs, out = [], []
    for k in range(n):
        th = F.TAU * k / n
        d = np.array(F.unit(F.add(F.mul(u, math.cos(th)), F.mul(w, math.sin(th)))))
        sd = np.min(np.stack([sd_of(p, np.array(c, float)[None, :] + r[:, None] * d[None, :]) for p in solids], 1), 1)
        inside = np.nonzero(sd <= clear)[0]
        dirs.append(d)
        out.append(r[inside[0]] if len(inside) else 0.0)
    out = np.array(out)
    even = out
    for _ in range(3):                                           # the band runs evenly over the dents where two solids meet
        even = 0.25 * np.roll(even, 1) + 0.5 * even + 0.25 * np.roll(even, -1)
    out = np.maximum(even, out - 0.12)
    return [(np.array(c, float) + d * k).tolist() for d, k in zip(dirs, out)]


def body_parts(s):
    """Every mesh of the figure as a list of solids, laid out on the skeleton s (the bind pose)."""
    b, at = F.BODY, s['at']
    parts = {}
    cx, cy, cz = b['chest']
    # the tunic: a chest that narrows to the belt, a skirt that flares from it; an open neck over a cream shirt
    neck = lambda x, y, z: 'cream' if z > 0 and y > 0.1 and abs(x) < (y - 0.1) * 0.55 else None
    trunk = [
        E(at([0, 5.0, 0]), b['chest'], 'ochre', bones={'chest': 1}, pat=neck),
        E(F.mix(s['waist'], s['base'], 0.5), [cx - 0.45, 1.8, cz - 0.25], 'ochre', bones={'belly': 1}),
        E(F.add(s['hips'], [0, 1.3, 0]), [b['hipW'] + 1.75, 2.3, cz + 0.2], 'ochre', bones={'pelvis': 1}, cls='low'),
    ]
    long = b['hipY'] - 0.2 - b['hem']
    drape = lambda L: [F.add(L['hip'], [0, 0.8, 0]), F.add(L['hip'], F.mul(F.sub(L['knee'], L['hip']), long / b['thigh']))]
    dl, dr = drape(s['legL']), drape(s['legR'])
    hem = lambda u, y, z: 'ochre-1' if u > 0.5 else None
    for k in range(5):                                           # the skirt: cloth stretched round both thighs, a darker band along its hem
        u = k / 4
        trunk.append(T2(F.mix(dr[0], dl[0], u), F.mix(dr[1], dl[1], u), 1.9, 2.15, 'ochre', round=False, bones={'thigh.L': u, 'thigh.R': 1 - u}, cls='low', pat=hem))
    tunic = list(trunk)
    for side, S in ((1, 'L'), (-1, 'R')):
        A, g = s['arm' + S], 'arm' + S
        mid = F.mix(A['sh'], A['el'], 0.6)
        tunic += [
            E(A['sh'], 1.4, 'ochre', bones={'shoulder.' + S: 1}, grp=g),
            T2(A['sh'], mid, 1.4, 1.4, 'ochre', round=False, bones={'upper_arm.' + S: 1}, grp=g),
            T2(mid, A['el'], 1.42, 1.48, 'cream', round=False, bones={'upper_arm.' + S: 1}, grp=g),
            E(A['el'], 1.58, 'cream', bones={'elbow.' + S: 1}, grp=g),         # the sleeve rolled up into a thick cuff
        ]
        wrist = F.add(A['hand'], F.mul(F.unit(F.sub(A['el'], A['hand'])), 1.25))
        parts['Arm.' + S] = dict(prims=[
            T2(A['el'], wrist, b['arm'] + 0.1, b['arm'] - 0.1, 'skin1', bones={'forearm.' + S: 1}, grp=g),
            E(A['hand'], [1.38, 1.42, 1.38], 'skin1', m=A['R'], bones={'hand.' + S: 1}, grp='hand' + S),
        ])
        L, g = s['leg' + S], 'leg' + S
        sole = lambda x, y, z: 'boot-1' if y < -0.6 else 'boot+1' if y > 0.25 and z > 0.1 else None
        top, low = F.mix(L['knee'], L['ankle'], 0.08), F.mix(L['knee'], L['ankle'], 0.34)
        parts['Leg.' + S] = dict(fuse=(0.09, 3), prims=[
            T2(L['hip'], L['knee'], b['leg'] + 0.2, b['leg'], 'trousers', bones={'thigh.' + S: 1}, grp=g, cls='low'),
            T2(L['knee'], L['ankle'], b['leg'], b['leg'] - 0.08, 'trousers', bones={'shin.' + S: 1}, grp=g, cls='lit', pat=lambda u, y, z: 'boot' if u > 0.12 else None),      # boots to just under the knee
            T2(top, low, b['leg'] + 0.3, b['leg'] + 0.22, 'boot+1', round=False, bones={'shin.' + S: 1}, grp=g, cls='lit'),      # the boot's turned-down top
            E(F.add(L['ankle'], F.mv(L['R'], [0, -0.3, 0.75])), [1.9, 1.08, 2.4], 'boot', m=L['R'], bones={'foot.' + S: 1}, grp=g, cls='lit', pat=sole),
        ])
    parts['Tunic'] = dict(fuse=(0.1, 4), prims=tunic)
    o = F.add(s['waist'], [0, 0.7, 0])
    parts['Belt'] = dict(prims=[
        E(o, [cx - 0.18, 0.66, cz + 0.05], 'darkLeather', bones={'belly': 1}, grp='belt'),
        X(F.add(o, [0, 0, cz + 0.22]), [0.95, 0.88, 0.32], 'steel', bones={'belly': 1}, grp='buckle', cuts_x=[-0.4, 0.4], cuts_y=[-0.4, 0.4],
          pat=lambda x, y, z: 'darkLeather' if abs(x) < 0.4 and abs(y) < 0.4 else None),
    ])
    # a strap from the left shoulder to the right hip, where a pouch hangs in front
    ring = hug(trunk, at([-0.3, 4.6, 0]), F.unit([0.77, 0.64, 0]), [0, 0, 1], n=40)
    wy, by, hy = s['waist'][1], s['base'][1], s['hips'][1]
    strap = []
    for k in range(len(ring)):
        p0, p1 = ring[k], ring[(k + 1) % len(ring)]
        y = (p0[1] + p1[1]) / 2
        hi, lo = F.clamp((y - wy) / (by - wy), 0, 1), F.clamp((y - hy) / (wy - hy), 0, 1)
        bones = {'chest': hi, 'belly': 1 - hi} if y >= wy else {'belly': lo, 'pelvis': 1 - lo}
        strap.append(T2(p0, p1, 0.4, 0.4, 'darkLeather', bones=bones, grp='strap', seg=12))
    parts['Strap'] = dict(fuse=(0.07, 2), prims=strap)
    flap = lambda x, y, z: 'leather' if y > 0.1 else None
    parts['Pouch'] = dict(prims=[E(F.add(o, [-2.6, -1.6, 2.25]), [0.9, 0.95, 0.55], 'sack', m=F.ry(-0.67), bones={'belly': 0.5, 'pelvis': 0.5}, grp='pouch', cls='lit', seg=32, pat=flap)])
    parts['Neck'] = dict(prims=[T2(at([0, b['torso'] - 0.8, 0.2]), s['headC'], 1.35, 1.35, 'skin1', bones=lambda t: {'chest': 1 - t, 'head': t}, grp='neck')])
    h, c = b['head'], s['headC']
    hd = dict(bones={'head': 1}, cls='head')
    parts['Head'] = dict(prims=[
        E(c, h, 'skin1', grp='head', seg=64, **hd),
        E(F.add(c, [h[0] - 0.15, -0.3, 0.3]), [0.95, 1.3, 1.1], 'skin1', grp='head', **hd),
        E(F.add(c, [-h[0] + 0.15, -0.3, 0.3]), [0.95, 1.3, 1.1], 'skin1', grp='head', **hd),
    ])
    tuft = lambda x, y, z, r: E(F.add(c, [x, y, z]), r, 'hairBrown', grp='hair', **hd)
    parts['Hair'] = dict(prims=[                                  # under a cap the hair lies flat
        E(F.add(c, [0, 0, -0.1]), [h[0] + 0.4, h[1] + 0.4, h[2] + 0.4], 'hairBrown', grp='hair', seg=160, hole=below_hairline, **hd),
        tuft(h[0] - 0.3, -0.6, -0.4, [1.3, 1.8, 1.9]), tuft(-h[0] + 0.3, -0.6, -0.4, [1.3, 1.8, 1.9]),
        tuft(h[0] - 1.6, -0.4, -2.6, [1.6, 1.6, 1.8]), tuft(-h[0] + 1.6, -0.4, -2.6, [1.6, 1.6, 1.8]),
    ])
    Rc = F.rx(-TILT)                                             # the soft cap leans back with the face
    parts['Cap'] = dict(prims=[E(F.add(c, F.mv(Rc, [0, 2.5, -0.6])), [5.9, 3.2, 5.6], 'cap', m=Rc, grp='hat', seg=160, shape=cap_shape,
                                 hole=lambda x, y, z: y < -0.3, pat=lambda x, y, z: 'cap-1' if y < -0.02 or (y < 0.8 and on_seam(x, y, z)) else None, **hd)])
    face = []                                                    # modelled eyes and mouth: only the plain Blender render shows them
    for az, el, r, m in ((0.36, -0.29, [0.52, 1.02, 0.3], 'eye'), (-0.36, -0.29, [0.52, 1.02, 0.3], 'eye'), (0, -0.74, [1.0, 0.3, 0.3], 'mouth')):
        p, n = on_head(s, az, el, 0.05)
        up = F.unit(F.sub([0, 1, 0], F.mul(n, n[1])))
        x = F.cross(up, n)
        face.append(E(p, r, m, m=[x[0], up[0], n[0], x[1], up[1], n[1], x[2], up[2], n[2]], bones={'head': 1}, grp='face', cls='face', seg=24))
    parts['Face'] = dict(prims=face)
    parts['Crate'] = dict(prims=[X(F.GROUND, F.CRATE, 'crate', bones={'crate': 1}, grp='load', cls='load', pat=boards,
                                   cuts_x=[-0.84, -0.5, -0.38, -0.07, 0.07, 0.38, 0.5, 0.84], cuts_y=[-0.7, 0.7])])
    return parts


# ---------- the skeleton ----------
def bone_table(s):
    """name → (head, tail) in figure space, for the bind pose s."""
    t = {'pelvis': (s['hips'], F.add(s['hips'], [0, 1.6, 0])), 'belly': (s['waist'], F.add(s['waist'], [0, 1.0, 0])),
         'chest': (s['base'], F.add(s['base'], [0, 2.6, 0])), 'head': (s['headC'], F.add(s['headC'], [0, 3.0, 0])),
         'crate': (F.GROUND, F.add(F.GROUND, [0, 2.0, 0]))}
    for S in 'LR':
        A, L = s['arm' + S], s['leg' + S]
        along = F.unit(F.sub(A['hand'], A['el']))
        t['shoulder.' + S] = (A['sh'], F.add(A['sh'], [0, 1.0, 0]))
        t['upper_arm.' + S] = (A['sh'], A['el'])
        t['elbow.' + S] = (A['el'], F.add(A['el'], F.mul(along, 0.8)))
        t['forearm.' + S] = (A['el'], A['hand'])
        t['hand.' + S] = (A['hand'], F.add(A['hand'], F.mul(along, 1.2)))
        t['thigh.' + S] = (L['hip'], L['knee'])
        t['shin.' + S] = (L['knee'], L['ankle'])
        t['foot.' + S] = (L['ankle'], F.add(L['ankle'], F.mv(L['R'], [0, 0, 2.4])))
    return t


def swing(u0, u1):
    """The smallest turn that carries direction u0 onto u1 (no twist about the limb)."""
    axis = F.cross(u0, u1)
    sn, cs = F.length(axis), F.dot(u0, u1)
    if sn < 1e-8:
        return F.I3
    x, y, z = F.mul(axis, 1 / sn)
    c1 = 1 - cs
    return [cs + x * x * c1, x * y * c1 - z * sn, x * z * c1 + y * sn, y * x * c1 + z * sn, cs + y * y * c1, y * z * c1 - x * sn, z * x * c1 - y * sn, z * y * c1 + x * sn, cs + z * z * c1]


def bone_poses(s, s0):
    """For every bone: where its head is, how it is turned from the bind pose, and how far it is stretched."""
    out = {'pelvis': (s['hips'], s['Rp'], 1), 'belly': (s['waist'], s['Rm'], 1), 'chest': (s['base'], s['Rs'], 1), 'head': (s['headC'], s['Rh'], 1)}
    for S in 'LR':
        A, A0, L, L0 = s['arm' + S], s0['arm' + S], s['leg' + S], s0['leg' + S]
        for base, a, m, e, a0, m0, e0, names in ((s['Rs'], A['sh'], A['el'], A['hand'], A0['sh'], A0['el'], A0['hand'], ('upper_arm.', 'forearm.')),
                                                 (s['Rp'], L['hip'], L['knee'], L['ankle'], L0['hip'], L0['knee'], L0['ankle'], ('thigh.', 'shin.'))):
            u0, v0 = F.sub(m0, a0), F.sub(e0, m0)
            u1, v1 = F.sub(m, a), F.sub(e, m)
            D1 = F.mm(swing(F.mv(base, F.unit(u0)), F.unit(u1)), base)
            D2 = F.mm(swing(F.mv(D1, F.unit(v0)), F.unit(v1)), D1)
            out[names[0] + S] = (a, D1, F.length(u1) / F.length(u0))
            out[names[1] + S] = (m, D2, F.length(v1) / F.length(v0))
            if names[0] == 'upper_arm.':
                out['elbow.' + S] = (m, D2, 1)
        out['shoulder.' + S] = (A['sh'], s['Rs'], 1)
        out['hand.' + S] = (A['hand'], F.mm(A['R'], F.tr(A0['R'])), 1)
        out['foot.' + S] = (L['ankle'], F.mm(L['R'], F.tr(L0['R'])), 1)
    if s.get('crate'):
        out['crate'] = (s['crate']['c'], s['crate']['R'], 1)
    else:
        out['crate'] = ([0, -6, 0], F.I3, 0.001)                 # no crate in this picture: shrunk away under the ground
    return out


def apply_pose(arm, s, s0):
    """Poses the armature on a solved skeleton. Bones have no parents, so each is simply put where it belongs."""
    for name, (p, D, k) in bone_poses(s, s0).items():
        pb = arm.pose.bones[name]
        rest = pb.bone.matrix_local
        scale = Matrix.Diagonal((k, k, k)) if name == 'crate' else Matrix.Diagonal((1, k, 1))
        want = Matrix.Translation(B(p)) @ (M3(D) @ rest.to_3x3() @ scale).to_4x4()
        pb.matrix_basis = rest.inverted() @ want


FIRST = {'stand': 1, 'walk': 11, 'carry': 21, 'pickup': 31, 'putdown': 41}     # where each clip starts on the timeline


def build():
    scene = bpy.data.scenes.get(SCENE)
    if scene:                                                    # rebuild from nothing; only this scene's own data is removed
        for ob in list(scene.objects):
            data = ob.data
            bpy.data.objects.remove(ob)
            if data and data.users == 0:
                (bpy.data.meshes if isinstance(data, bpy.types.Mesh) else bpy.data.armatures if isinstance(data, bpy.types.Armature) else
                 bpy.data.cameras if isinstance(data, bpy.types.Camera) else bpy.data.lights).remove(data)
    else:
        scene = bpy.data.scenes.new(SCENE)
    window_scene(scene)
    for a in [a for a in bpy.data.actions if a.name.startswith('CarrierClips')]:
        bpy.data.actions.remove(a)
    s0 = F.solve(F.rest_pose())
    # skeleton
    arm_data = bpy.data.armatures.new('CarrierRig')
    arm = bpy.data.objects.new('CarrierRig', arm_data)
    scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    for name, (head, tail) in bone_table(s0).items():
        eb = arm_data.edit_bones.new(name)
        eb.head, eb.tail = B(head), B(tail)
        eb.roll = 0
    bpy.ops.object.mode_set(mode='OBJECT')
    arm_data.display_type = 'STICK'
    arm.show_in_front = True
    # meshes
    counts = {}
    for name, spec in body_parts(s0).items():
        ob = make_object(scene, name, spec['prims'], spec.get('fuse'))
        mod = ob.modifiers.new('Armature', 'ARMATURE')
        mod.object = arm
        counts[name] = len(ob.data.polygons)
    scene['folk_mats'] = json.dumps(MAT_NAMES)
    scene['folk_groups'] = json.dumps(GROUPS)
    scene['folk_classes'] = json.dumps(CLASSES)
    # the clips, one picture per frame, laid out one after another on the timeline
    for pb in arm.pose.bones:
        pb.rotation_mode = 'QUATERNION'
    arm.animation_data_create()
    arm.animation_data.action = bpy.data.actions.new('CarrierClips')
    scene.timeline_markers.clear()
    last = 1
    for clip in F.ORDER:
        n = F.CLIPS[clip]['frames']
        scene.timeline_markers.new(clip, frame=FIRST[clip])
        for f in range(n):
            apply_pose(arm, F.build(clip, f), s0)
            for pb in arm.pose.bones:
                for path in ('location', 'rotation_quaternion', 'scale'):
                    pb.keyframe_insert(path, frame=FIRST[clip] + f)
            last = FIRST[clip] + f
    scene.frame_start, scene.frame_end = 1, last
    scene.render.fps = 8
    scene.frame_set(1)
    return {'objects': counts, 'bones': len(arm.pose.bones), 'materials': MAT_NAMES, 'frames': last}


if __name__ == '__main__':
    info = build()
    print('BUILT', json.dumps(info))
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    if args:
        bpy.ops.wm.save_as_mainfile(filepath=args[0])
        print('SAVED', args[0])
