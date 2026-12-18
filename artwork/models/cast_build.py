# The nine trades on Jack and Jill of the "Body Mechanics Rigs" file, as pictures for sprites: Blender's own render of
# every frame and facing, plus where the figure's shadow falls on the ground. cast_pack.mjs shrinks and packs them.
# The body is the file's own skin on the plain skeleton of mech_build.py. Clothes are the skin's own faces in other
# cloth (by body part) and a few added pieces: the skirt of the tunic, belt, apron, hair, headgear. Tools and loads
# are separate things put in the hands for every picture (cast.py says where).
# Run: Blender -b --factory-startup --disable-autoexec <rig file> -P cast_build.py -- <out dir> body=Jack [options]
#   options: trades=carrier,smith (or none)  clips=idle,work  dirs=0,1  frames=0,2  beauty=smith:work:4:1,..  zoom=14  blend=<file to save>
#            carriers=1        the carriers of cast.CARRIERS that are this body, walking with their goods
#            stages=farmer,..  how a figure is put together: the walk of these trades in one facing, a step at a time
import bpy, bmesh, sys, os, json, math, time
import numpy as np
from mathutils import Matrix, Vector
from mathutils.kdtree import KDTree

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import mech_build as MB
CR, F, CB, MF = MB.CR, MB.F, MB.CB, MB.MF
import cast as CA

W, H, OX, OY, S = CR.W, CR.H, CR.OX, CR.OY, CR.S
HEIGHT = {'Jack': 23.0, 'Jill': 22.2}             # Jill is the shorter of the two in the rig file, by the same share
N_ANG = 32
ANG = np.linspace(0, math.tau, N_ANG, endpoint=False)


def region_of(bone):
    if bone == 'DEF-spine.006':
        return 'head'
    if bone in ('DEF-spine.004', 'DEF-spine.005'):
        return 'neck'
    if bone == 'DEF-spine.001':
        return 'belly'
    if bone == 'DEF-spine' or bone.startswith('DEF-pelvis'):
        return 'hips'
    if bone.startswith('DEF-upper_arm'):
        return 'upper'
    if bone.startswith('DEF-forearm'):
        return 'fore'
    if bone.startswith(MB.HAND_BONES):
        return 'hand'
    if bone.startswith('DEF-thigh'):
        return 'thigh'
    if bone.startswith('DEF-shin'):
        return 'shin'
    if bone.startswith(('DEF-foot', 'DEF-toe')):
        return 'foot'
    return 'chest'


class Body:
    """The built body and what the clothes need to know of it."""

    def __init__(self, name, tall=1.0, shape=None):
        """tall: this person's height against the character's own; shape: their build (see shapes.reshape)."""
        self.name, self.sex = name, 'f' if name == 'Jill' else 'm'
        self.info = MB.build(name, HEIGHT.get(name, 23.0) * tall)
        self.scene = scene = bpy.context.scene
        self.skin, self.arm = scene.objects[name], scene.objects[MB.RIG]
        self.arm.animation_data_clear()
        self.R = json.loads(scene['figure_rest'])
        self.crate = scene.objects['Crate']
        me = self.skin.data
        nv, nf = len(me.vertices), len(me.polygons)
        if shape:
            import shapes
            co0 = np.empty(nv * 3, 'f'); me.vertices.foreach_get('co', co0)
            names = [g.name for g in self.skin.vertex_groups]
            W0 = np.zeros((nv, len(names)))
            for v in me.vertices:
                for g in v.groups:
                    W0[v.index, g.group] = g.weight
            W0 = W0 / np.maximum(W0.sum(1, keepdims=True), 1e-9)
            V1 = shapes.reshape(CB.fig(co0.reshape(-1, 3).astype(float)), W0, [region_of(n) for n in names], self.R['real'], self.R['body'], shape)
            me.vertices.foreach_set('co', np.stack([V1[:, 0], -V1[:, 2], V1[:, 1]], 1).astype('f').reshape(-1))
            me.update()
        own = np.empty(nf, 'i'); me.polygons.foreach_get('material_index', own)
        self.own = (list(me.materials), own)             # the skin as the rig file has it
        for m in self.own[0]:
            m.use_fake_user = True
        co = np.empty(nv * 3, 'f'); me.vertices.foreach_get('co', co)
        self.co = co.reshape(-1, 3).astype(float)
        self.V = CB.fig(self.co)
        self.groups = [g.name for g in self.skin.vertex_groups]
        Wt = np.zeros((nv, len(self.groups)))
        for v in me.vertices:
            for g in v.groups:
                Wt[v.index, g.group] = g.weight
        self.Wt = Wt / np.maximum(Wt.sum(1, keepdims=True), 1e-9)
        tri = np.empty(nf * 3, 'i'); me.polygons.foreach_get('vertices', tri)
        self.tri = tri.reshape(-1, 3)
        dom_v = [region_of(self.groups[k]) for k in self.Wt.argmax(1)]
        dom_f = [self.groups[k] for k in self.Wt[self.tri].sum(1).argmax(1)]
        self.face_region = [region_of(b) for b in dom_f]
        self.FC = self.V[self.tri].mean(1)
        # a sole is told by the texture (the pale faces of a foot)
        stuff = np.empty(nf, 'i'); me.attributes['fmat'].data.foreach_get('value', stuff)
        if 'figSole' in CB.MAT_NAMES:
            k = CB.MAT_NAMES.index('figSole')
            self.face_region = ['sole' if stuff[i] == k and r == 'foot' else r for i, r in enumerate(self.face_region)]
        real = self.R['real']
        limb = {'upper': (real['sh'], real['el']), 'fore': (real['el'], real['wrist']), 'thigh': (real['hip'], real['knee']), 'shin': (real['knee'], real['ankle'])}
        self.face_t = np.zeros(nf)
        for i, r in enumerate(self.face_region):
            if r in limb:
                a, b = limb[r]
                c = [abs(self.FC[i][0]), self.FC[i][1], self.FC[i][2]]
                d = F.sub(b, a)
                self.face_t[i] = F.clamp(F.dot(F.sub(c, a), d) / F.dot(d, d), 0, 1)
        head = self.V[[i for i, r in enumerate(dom_v) if r == 'head']]
        lo, hi = head.min(0), head.max(0)
        b = self.R['body']
        neck0 = [0, b['hipY'] + b['torso'], b['neckZ']]
        self.headC0 = F.add(neck0, [0, b['head'][1] * 0.9, b['headZ']])
        hx = float(np.abs(head[:, 0]).max())
        self.head = dict(c=F.sub([0, (lo[1] + hi[1]) / 2, (lo[2] + hi[2]) / 2], self.headC0), r=[hx, (hi[1] - lo[1]) / 2, (hi[2] - lo[2]) / 2])
        self.trunk = self.V[[i for i, r in enumerate(dom_v) if r in ('hips', 'belly', 'chest', 'thigh', 'shin')]]
        self.kd = KDTree(nv)
        for i, c in enumerate(self.co):
            self.kd.insert(Vector(c), i)
        self.kd.balance()
        # the waist: where the trunk is narrowest between hip joint and ribs
        ys = np.arange(b['hipY'] + 0.6, b['hipY'] + b['waist'] + b['belly'] + 0.6, 0.2)
        self.belt = float(ys[int(np.argmin([self.support(y)[N_ANG // 4] for y in ys]))])
        self.ctx = dict(b=b, real=real, head=self.head, sex=self.sex, belt=self.belt)

    def support(self, y, h=0.45):
        """How far the trunk and legs reach in every bearing round the body, in the slice at height y."""
        T = self.trunk
        while True:
            P = T[np.abs(T[:, 1] - y) < h]
            if len(P) >= 8 or h > 3:
                break
            h *= 1.5
        if not len(P):
            return np.zeros(N_ANG)
        return (P[:, 0:1] * np.sin(ANG)[None, :] + P[:, 2:3] * np.cos(ANG)[None, :]).max(0)

    def weights_at(self, p, n=3):
        """The skin weights of the body under a point (figure space) → {bone: weight}."""
        out = {}
        hits = self.kd.find_n(CB.B(p), n)
        tot = sum(1 / (d + 0.05) for _c, _i, d in hits)
        for _c, i, d in hits:
            for k in np.nonzero(self.Wt[i] > 0.01)[0]:
                out[self.groups[k]] = out.get(self.groups[k], 0) + self.Wt[i, k] / (d + 0.05) / tot
        return out

    def paint(self, stuff):
        """Gives every face of the skin its cloth: stuff(region, how far along the limb, where) → material name."""
        me = self.skin.data
        names = [stuff(r, float(self.face_t[i]), self.FC[i]) for i, r in enumerate(self.face_region)]
        used = sorted(set(names))
        me.materials.clear()
        for nm in used:
            me.materials.append(CB.material(nm))
        me.polygons.foreach_set('material_index', np.array([used.index(nm) for nm in names], 'i'))
        me.update()

    def cover(self, hidden=None):
        """Leaves out the skin that cloth covers for good: hidden(region, how far along the limb) → bool. Legs that move
        inside a long skirt can then never show through it. Without hidden: all of the skin again."""
        me, skin = self.skin.data, self.skin
        gone, keep = set(), set()
        for i, poly in enumerate(me.polygons):
            (gone if hidden and hidden(self.face_region[i], float(self.face_t[i])) else keep).update(poly.vertices)
        group = skin.vertex_groups.get('Covered') or skin.vertex_groups.new(name='Covered')
        group.remove(list(range(len(me.vertices))))
        only = sorted(gone - keep)
        if only:
            group.add(only, 1.0, 'REPLACE')
        mask = skin.modifiers.get('Covered') or skin.modifiers.new('Covered', 'MASK')
        mask.vertex_group, mask.invert_vertex_group = 'Covered', True
        mask.show_viewport = mask.show_render = bool(only)

    def undress(self):
        """The skin as it came in the rig file."""
        me = self.skin.data
        me.materials.clear()
        for m in self.own[0]:
            me.materials.append(m)
        me.polygons.foreach_set('material_index', self.own[1])
        me.update()


# ---------- added pieces ----------
DRAPES = {}                                           # object name → the two ways its cloth follows the body (see drape)


def finish_mesh(body, name, bm, face_mat, weights=None, col=None, smooth=True, hanging=None):
    """bmesh → object. face_mat: face → material name; weights: vertex (figure space) → {bone: weight}.
    hanging: a second set of weights for cloth that hangs from the hips while the legs stay under it (see drape)."""
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    names = [face_mat(f) for f in bm.faces]
    used = sorted(set(names))
    for f, nm in zip(bm.faces, names):
        f.material_index = used.index(nm)
        f.smooth = smooth
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for nm in used:
        me.materials.append(CB.material(nm))
    ob = bpy.data.objects.new(name, me)
    (col or body.scene.collection).objects.link(ob)
    if weights:
        for v in me.vertices:
            for bone, w in weights([v.co.x, v.co.z, -v.co.y]).items():
                if w > 0.004:
                    (ob.vertex_groups.get(bone) or ob.vertex_groups.new(name=bone)).add([v.index], float(w), 'REPLACE')
        ob.modifiers.new('Armature', 'ARMATURE').object = body.arm
        if hanging:
            at = lambda v: [v.co.x, v.co.z, -v.co.y]
            DRAPES[ob.name] = dict(k=1.0, lying=[weights(at(v)) for v in me.vertices], hanging=[hanging(at(v)) for v in me.vertices])
    return ob


def drape(ob, k):
    """How a long skirt goes with the legs: k = 0 it hangs from the hips and the legs move inside it (somebody stands or
    walks), k = 1 it lies on the thighs (somebody sits, kneels or squats). In between it is a mix of the two."""
    tab = DRAPES.get(ob.name)
    k = round(float(k), 2)
    if not tab or tab['k'] == k:
        return
    for i, (a, b) in enumerate(zip(tab['hanging'], tab['lying'])):
        for bone in set(a) | set(b):
            w = a.get(bone, 0) * (1 - k) + b.get(bone, 0) * k
            group = ob.vertex_groups.get(bone) or ob.vertex_groups.new(name=bone)
            if w > 0.004:
                group.add([i], float(w), 'REPLACE')
            else:
                group.remove([i])
    tab['k'] = k
    ob.data.update()


def folded(s):
    """→ 0…1: how far the legs of a solved pose are folded at the hip, 0 while somebody stands or walks."""
    worst = 0.0
    for leg in (s['legL'], s['legR']):
        v = F.sub(leg['knee'], leg['hip'])
        worst = max(worst, math.acos(F.clamp(-v[1] / (math.sqrt(F.dot(v, v)) or 1), -1, 1)))
    return F.smooth((worst - 0.87) / 0.35)            # a stride opens the hip by at most 50 degrees


def tube(body, name, ys, radii, mat, weights, col, arc=None, hanging=None):
    """A tube round the body: a ring of N_ANG points at each height ys[i], radii[i][k] out from the axis at bearing ANG[k].
    arc = (first, last) bearing index for a piece that does not go all the way round (an apron). mat(u, bearing) → material."""
    bm = bmesh.new()
    ks = list(range(N_ANG)) if arc is None else [k % N_ANG for k in range(arc[0], arc[1] + 1)]
    grid = [[bm.verts.new(CB.B([radii[i][k] * math.sin(ANG[k]), y, radii[i][k] * math.cos(ANG[k])])) for k in ks] for i, y in enumerate(ys)]
    info = {}
    n = len(ks)
    for i in range(len(ys) - 1):
        for j in range(n if arc is None else n - 1):
            j2 = (j + 1) % n
            f = bm.faces.new((grid[i][j], grid[i][j2], grid[i + 1][j2], grid[i + 1][j]))
            a = ANG[ks[j]] + math.pi / N_ANG
            info[f] = ((i + 0.5) / (len(ys) - 1), a - math.tau if a > math.pi else a)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    # triangulate makes new faces: find each one's place again from its middle
    def where(f):
        c = f.calc_center_median()
        x, y, z = c.x, c.z, -c.y
        u = F.clamp((ys[0] - y) / ((ys[0] - ys[-1]) or 1), 0, 1)
        return u, math.atan2(x, z)
    return finish_mesh(body, name, bm, lambda f: mat(*where(f)), weights, col, hanging=hanging)


def clothes(body, w, col):
    """The pieces added to the painted skin for one trade → list of objects."""
    b, real, yb = body.ctx['b'], body.ctx['real'], body.belt
    out = []
    hipj, knee, ankle = real['hip'], real['knee'], real['ankle']
    long = w.get('hem') == 'long'
    hem = knee[1] - 0.42 * b['shin'] if long else knee[1] + (0.3 if w.get('strips') else 0.48) * b['thigh']
    flare = 0.11 if long else 0.1

    def hug(ys, margin):
        """Rings that clear the body at every height and never narrow on the way down."""
        rows, run = [], np.zeros(N_ANG)
        for y in ys:
            run = np.maximum(run, body.support(y) + margin)
            rows.append(run + flare * (ys[0] - y))
        return rows

    def legs(p):
        x, y, z = p
        down = F.smooth((hipj[1] + 0.8 - y) / 2.6)
        left = F.smooth((x / (1.3 * hipj[0]) + 1) / 2)
        sh = 0.45 * F.smooth((knee[1] + 0.3 - y) / 2.2)
        out_ = {k: v * (1 - down) for k, v in body.weights_at(p).items()}
        for bone, v in (('DEF-thigh.L', down * left * (1 - sh)), ('DEF-thigh.R', down * (1 - left) * (1 - sh)), ('DEF-shin.L', down * left * sh), ('DEF-shin.R', down * (1 - left) * sh)):
            out_[bone] = out_.get(bone, 0) + v
        return out_

    def hangs(p):
        """A long skirt on somebody who stands or walks: it hangs from the hips and the legs move inside it. Only towards
        the hem does a leg take the cloth along, and never all the way: the skirt keeps the shape it has at rest."""
        x, y, z = p
        down = F.smooth((hipj[1] + 0.8 - y) / 2.6)
        left = F.smooth((x / (1.3 * hipj[0]) + 1) / 2)
        sh = 0.45 * F.smooth((knee[1] + 0.3 - y) / 2.2)
        pull = min(down, 0.42 * F.clamp((hipj[1] - y) / max(0.1, hipj[1] - hem), 0, 1) ** 1.3)
        out_ = {k: v * (1 - down) for k, v in body.weights_at(p).items()}
        out_['DEF-spine'] = out_.get('DEF-spine', 0) + down - pull
        for bone, v in (('DEF-thigh.L', pull * left * (1 - sh)), ('DEF-thigh.R', pull * (1 - left) * (1 - sh)), ('DEF-shin.L', pull * left * sh), ('DEF-shin.R', pull * (1 - left) * sh)):
            out_[bone] = out_.get(bone, 0) + v
        return out_

    n = max(4, int(round((yb - hem) / 0.7)))
    ys = [yb + 0.25 - (yb + 0.25 - hem) * i / n for i in range(n + 1)]
    rows = hug(ys, 0.3)
    tunic = w['tunic']

    def skirt_mat(u, a):
        if w.get('strips'):
            if u > 0.86:
                return tunic
            return ('leather' if int(math.floor((a + math.pi) * 3.5)) % 2 else 'bronze') if u > 0.2 else tunic
        if w.get('trim') and u > 0.84:
            return w['trim']
        return tunic
    out.append(tube(body, 'Skirt', ys, rows, skirt_mat, legs, col, hanging=hangs if long else None))
    if w.get('apron'):
        hem2 = hem + 0.7 if long else knee[1] + 0.12 * b['thigh']
        n2 = max(4, int(round((yb - hem2) / 0.7)))
        ys2 = [yb - 0.2 - (yb - 0.2 - hem2) * i / n2 for i in range(n2 + 1)]
        k = int(round(0.85 / (math.tau / N_ANG)))
        out.append(tube(body, 'Apron', ys2, hug(ys2, 0.44), lambda u, a: w['apron'], legs, col, arc=(-k, k), hanging=hangs if long else None))
    belt = w.get('belt')
    if belt:
        ysb = [yb + 0.4, yb + 0.2, yb - 0.2, yb - 0.4]
        base = np.maximum(body.support(yb + 0.4), body.support(yb - 0.4)) + 0.5
        # a belt keeps its shape: it rides on the body under it as one piece (and buckle and pouch ride with it)
        # Every bearing of the belt moves as the body under it does, the same from its upper edge to its lower one,
        # so the belt stays on the waist when the body bends and is not wrung out of shape.
        ring = [body.weights_at([float(base[k] - 0.5) * math.sin(ANG[k]), yb, float(base[k] - 0.5) * math.cos(ANG[k])], 6) for k in range(N_ANG)]
        on_belt = lambda p: ring[int(round((math.atan2(p[0], p[2]) % math.tau) / (math.tau / N_ANG))) % N_ANG]
        rigid = lambda anchor: (lambda wts: (lambda p: wts))(body.weights_at(anchor))
        out.append(tube(body, 'Belt', ysb, [base - 0.1, base, base, base - 0.1], lambda u, a: belt, on_belt, col))
        front = float(base[0])
        if w.get('buckle'):
            out.append(make(body, 'Buckle', [CA.X([0, yb, front + 0.05], [0.42, 0.42, 0.12], w['buckle'])], col, on_belt))
        if w.get('pouch'):
            side = float(base[N_ANG * 3 // 4])
            out.append(make(body, 'Pouch', [CA.E([-side * 0.92, yb - 0.95, 0.5], [0.6, 0.8, 0.75], w['pouch'], seg=12)], col, on_belt))
    rigid = lambda anchor: (lambda wts: (lambda p: wts))(body.weights_at(anchor))
    if w.get('pauldron'):
        sh = real['sh']
        for sx in (-1, 1):
            out.append(make(body, 'Pauldron' + 'RxL'[sx + 1], [CA.E([sx * (sh[0] + 0.3), sh[1] + 0.35, sh[2]], [1.3, 0.75, 1.35], w['pauldron'], seg=14, hole=lambda x, y, z: y < -0.35)], col,
                            rigid([sx * (sh[0] + 0.6), sh[1], sh[2]])))
    if w.get('cape'):                              # hangs from the shoulders down the back and follows the spine
        sh, top = real['sh'], b['hipY'] + b['torso'] + 0.2
        low = knee[1] + 0.25 * b['thigh']
        back = float(body.support(b['hipY'] + b['torso'] * 0.6, 0.6)[N_ANG // 2])
        spine = lambda p: body.weights_at([p[0] * 0.25, min(p[1], yb + 0.3), -0.4 * back], 6)
        mid = (top + low) / 2
        out.append(make(body, 'Cape', [CA.E([0, mid, -back - 0.15], [sh[0] + 0.55, (top - low) / 2, 0.75], w['cape'], seg=14, hole=lambda x, y, z: z > 0.25),
                                       CA.E([0, top - 0.1, -0.1], [sh[0] + 0.75, 0.6, back + 0.75], w['cape'], seg=16, hole=lambda x, y, z: y < -0.2)], col, spine))
    if w.get('shield'):                            # on the left forearm
        el, wr = real['el'], real['wrist']
        kind, face, edge = w['shield']
        mid = F.mix(el, wr, 0.5)
        up = F.unit(F.sub(el, wr))                                   # along the forearm, towards the elbow
        away = F.unit(F.sub([1, 0, 0], F.mul(up, up[0])))            # out from the body, square to the forearm
        fwd = F.cross(away, up)
        M = [away[0], up[0], fwd[0], away[1], up[1], fwd[1], away[2], up[2], fwd[2]]   # the shield's own x, y, z in figure space
        at = lambda d: F.add(mid, F.mul(away, d))
        arm = body.weights_at(mid, 1)
        solid = [CA.E(at(0.8), [0.28, 3.3, 3.3], edge, m=M, seg=18), CA.E(at(0.95), [0.28, 2.8, 2.8], face, m=M, seg=18), CA.E(at(1.15), [0.36, 0.8, 0.8], edge, m=M, seg=10)] if kind == 'round' else \
                [CA.X(at(0.8), [0.2, 3.7, 2.4], edge, m=M), CA.X(at(0.95), [0.2, 3.35, 2.05], face, m=M), CA.E(at(1.15), [0.36, 0.8, 0.8], edge, m=M, seg=10)]
        out.append(make(body, 'Shield', solid, col, lambda p: arm))
    if w.get('scarf'):
        ny = b['hipY'] + b['torso'] - 0.15
        r = body.support(ny, 0.3)
        out.append(make(body, 'Scarf', [CA.E([0, ny, (r[0] - r[N_ANG // 2]) / 2], [float(r[N_ANG // 4]) + 0.3, 0.5, float(r[0] + r[N_ANG // 2]) / 2 + 0.3], w['scarf'], seg=16)], col, rigid([0, ny, 0])))
    return out


def make(body, name, prims, col, weights=None):
    """Solids → one object in the trade's collection; weights: vertex → {bone: weight} for a piece worn on the body."""
    ob = CB.make_object(body.scene, name, prims)
    body.scene.collection.objects.unlink(ob)
    col.objects.link(ob)
    if weights:
        for v in ob.data.vertices:
            for bone, wt in weights([v.co.x, v.co.z, -v.co.y]).items():
                if wt > 0.004:
                    (ob.vertex_groups.get(bone) or ob.vertex_groups.new(name=bone)).add([v.index], float(wt), 'REPLACE')
        ob.modifiers.new('Armature', 'ARMATURE').object = body.arm
    return ob


class Kit:
    """Everything one trade adds to the body: clothes, head gear, things in the hands, things standing about."""

    STEPS = ['body', 'cloth', 'pieces', 'all']             # how far a figure has been put together

    def __init__(self, body, trade, person=None):
        """person: one of cast.CARRIERS, for the carrier's kit on somebody else with other goods."""
        self.body, self.trade, self.T = body, trade, CA.carrier_with(person) if person else CA.TRADES[trade]
        self.id = trade + ('-' + person['id'] if person else '')
        self.person, self.step = person, 'all'
        self.col = bpy.data.collections.new(self.id)
        body.scene.collection.children.link(self.col)
        self.w = CA.dressed(trade, body.sex, person and person['who'])
        self.free = {k: make(body, k, prims, self.col) for k, prims in self.T['free'](body.ctx).items()}   # also fixes where the work stands
        body.paint(CA.painter(self.w, body.ctx))
        self.worn = clothes(body, self.w, self.col)
        self.head = make(body, 'Head', CA.head_gear(self.w, body.ctx), self.col)
        self.eyes = make(body, 'Eyes', CA.eyes(body.ctx), self.col)
        self.cover()

    def cover(self):
        """Under a long skirt the legs are left out down to a little above the hem (see Body.cover)."""
        long = self.w.get('hem') == 'long' and self.step not in ('body', 'cloth')
        want = (self.id, long)
        if getattr(self.body, 'covered', None) != want:
            self.body.cover((lambda region, t: region == 'thigh' or region == 'shin' and t < 0.3) if long else None)
            self.body.covered = want

    def show(self, on):
        for ob in self.col.objects:
            ob.hide_viewport = ob.hide_render = not on

    def upto(self, step):
        """Shows the figure only as far as it has been put together: the rig's body, cloth on it, the added pieces, all."""
        self.step = step
        if step == 'body':
            self.body.undress()
        else:
            self.body.paint(CA.painter(self.w, self.body.ctx))

    def pose(self, clip, f, d, snapping=True):
        T, body = self.T, self.body
        n = T['frames'][clip]
        pose = T[clip](f / n)
        cam = None
        if d is not None:
            pose['look'] = F.LOOKS[d] * F.STEP
            cam = F.Camera(d * F.TAU / 8, snapping=snapping)
        s = F.solve(pose, cam)
        crate = pose.get('crate')
        if crate == 'held':
            s['crate'] = {'c': s['at'](F.HELD), 'R': s['Rs']}
        elif crate:
            s['crate'] = {'c': list(crate[1]), 'R': F.I3}
        MB.apply_pose(body.arm, s, body.R)
        self.cover()
        for ob in self.worn:                                 # a long skirt hangs until the legs fold under it
            drape(ob, folded(s))
        body.crate.hide_viewport = body.crate.hide_render = not s.get('crate')
        self.head.matrix_world = self.eyes.matrix_world = Matrix.Translation(CB.B(s['headC'])) @ CB.M3(s['Rh']).to_4x4()
        bare = self.step in ('body', 'cloth')                # not yet dressed: no added pieces, no hair, no eyes
        for ob in self.worn + [self.head]:
            ob.hide_viewport = ob.hide_render = bare
        self.eyes.hide_viewport = self.eyes.hide_render = bare or bool(pose.get('blink'))
        placed = T['place'](s, clip, f, n)
        for key, ob in self.free.items():
            at = placed.get(key)
            ob.hide_viewport = ob.hide_render = at is None or self.step != 'all'
            if at is not None:
                k = at[2] if len(at) > 2 else [1, 1, 1]
                ob.matrix_world = Matrix.Translation(CB.B(at[0])) @ CB.M3(at[1]).to_4x4() @ Matrix.Diagonal((k[0], k[2], k[1], 1))
        if self.step != 'all':
            body.crate.hide_viewport = body.crate.hide_render = True
        bpy.context.view_layer.update()
        return s


# ---------- pictures ----------
GROUND = {}


def ground_mask(scene, d):
    """Which pixels of the cell show ground that the sun does not reach."""
    cam = F.Camera(d * F.TAU / 8)
    T = cam.T
    right, up, back = CB.B(T[0:3]), CB.B(T[3:6]), CB.B(T[6:9])
    view = -back
    sun = CB.B(F.mv(F.tr(cam.Y), F.LIGHT_W))
    if d not in GROUND:
        pts = []
        for j in range(H):
            row = up * ((OY - (j + 0.5)) / S) + back * CR.FAR
            for i in range(W):
                o = row + right * ((i + 0.5 - OX) / S)
                g = o + view * (-o.z / view.z)
                g.z = 0.03
                pts.append(g)
        GROUND[d] = pts
    dg = bpy.context.evaluated_depsgraph_get()
    cast = scene.ray_cast
    return np.array([1 if cast(dg, g, sun)[0] else 0 for g in GROUND[d]], 'u1').reshape(H, W)


def render(body, kit, out, clips=None, frames=None, dirs=None, **more):
    scene, T = body.scene, kit.T
    os.makedirs(os.path.join(out, 'straight'), exist_ok=True)
    cam, sun = CR.straight_setup(scene)
    meta = dict(cell=F.CELL, zoom=CR.STRAIGHT_ZOOM, body=body.name, trade=kit.trade, name=T['name'], note=T['note'], pace=T['pace'], clips={},
                dirs=list(dirs or range(8)), cycle=CA.cycle_of(T), **more)
    took = {}
    for clip in clips or [c for c in ('idle', 'walk', 'work') if c in T['frames']]:
        t0 = time.time()
        n = T['frames'][clip]
        ground = np.zeros((n, 8, H, W), 'u1')
        for f in (frames or range(n)):
            if f >= n:
                continue
            for d in (dirs or range(8)):
                kit.pose(clip, f, d)
                # thin things in the hands throw no shadow (cast.trade says which): out of sight while the shadow is taken
                thin = [kit.free[k] for k in T['noshade'] if not kit.free[k].hide_viewport]
                for ob in thin:
                    ob.hide_viewport = True
                if thin:
                    bpy.context.view_layer.update()
                ground[f, d] = ground_mask(scene, d)
                for ob in thin:
                    ob.hide_viewport = False
                if thin:
                    bpy.context.view_layer.update()
                CR.straight_aim(cam, sun, d)
                scene.render.filepath = os.path.join(out, 'straight', '%s-%d-%d.png' % (clip, f, d))
                bpy.ops.render.render(write_still=True)
        ground.tofile(os.path.join(out, clip + '.ground'))
        meta['clips'][clip] = n
        took[clip] = round(time.time() - t0, 1)
    json.dump(meta, open(os.path.join(out, 'meta.json'), 'w'))
    return took


def beauty(body, kit, out, shots, zoom):
    scene = body.scene
    cam, sun = CR.straight_setup(scene)
    scene.render.resolution_x, scene.render.resolution_y = W * zoom, H * zoom
    os.makedirs(out, exist_ok=True)
    for clip, f, d in shots:
        kit.pose(clip, f, d, snapping=False)
        CR.straight_aim(cam, sun, d)
        scene.render.filepath = os.path.join(out, '%s-%s-%s-%d-%d.png' % (body.name.lower(), kit.trade, clip, f, d))
        bpy.ops.render.render(write_still=True)
    scene.render.resolution_x, scene.render.resolution_y = W * CR.STRAIGHT_ZOOM, H * CR.STRAIGHT_ZOOM


if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--') + 1:]
    root = args[0]
    opt = dict(a.split('=', 1) for a in args[1:])
    nums = lambda key: [int(v) for v in opt[key].split(',')] if opt.get(key) else None
    name = opt.get('body', 'Jack')
    t0 = time.time()
    body = Body(name)
    joints = os.path.join(HERE, name.lower() + '-joints.json')
    if not os.path.exists(joints):                       # the deform bones, for checks outside Blender (python3 cast.py jill)
        open(joints, 'w').write(body.scene['figure_joints'])
    print('BODY', name, json.dumps(dict(body.info, head=body.head, belt=round(body.belt, 2), hipY=round(body.ctx['b']['hipY'], 2))), round(time.time() - t0, 1))
    shots = {}
    for x in (opt['beauty'].split(',') if opt.get('beauty') else []):
        tr, clip, f, d = x.split(':')
        shots.setdefault(tr, []).append((clip, int(f), int(d)))
    kits = {}
    for tr in ([] if opt.get('trades') == 'none' else opt['trades'].split(',') if opt.get('trades') else CA.ORDER):
        t1 = time.time()
        kit = kits[tr] = Kit(body, tr)
        if tr in shots:
            beauty(body, kit, os.path.join(root, 'look'), shots[tr], int(opt.get('zoom', 12)))
        if opt.get('render', '1') != '0':
            took = render(body, kit, os.path.join(root, name.lower() + '-' + tr), clips=opt['clips'].split(',') if opt.get('clips') else None, frames=nums('frames'), dirs=nums('dirs'))
            print('RENDERED', name, tr, json.dumps(took))
        kit.show(False)
        print('KIT', tr, round(time.time() - t1, 1))
    if opt.get('carriers'):
        for v in CA.CARRIERS:
            if v['body'] != name or v['load'] == 'crate':
                continue
            t1 = time.time()
            kit = Kit(body, 'carrier', v)
            if 'carrier' in shots:
                beauty(body, kit, os.path.join(root, 'look', v['id']), shots['carrier'], int(opt.get('zoom', 12)))
            if opt.get('render', '1') != '0':
                took = render(body, kit, os.path.join(root, name.lower() + '-carrier-' + v['id']), clips=['walk'], frames=nums('frames'), dirs=nums('dirs'), kind='carrier', person=v['id'], label=v['label'])
                print('RENDERED', name, kit.id, json.dumps(took))
            kit.show(False)
            print('KIT', kit.id, round(time.time() - t1, 1))
    for tr in (opt['stages'].split(',') if opt.get('stages') else []):
        kit = Kit(body, tr)
        for k, step in enumerate(Kit.STEPS):
            kit.upto(step)
            if tr in shots:
                beauty(body, kit, os.path.join(root, 'look', 'step%d' % k), shots[tr], int(opt.get('zoom', 12)))
            if opt.get('render', '1') != '0':
                render(body, kit, os.path.join(root, '%s-%s-step%d' % (name.lower(), tr, k)), clips=['walk'], dirs=nums('dirs') or [1], kind='step', step=k)
        kit.upto('all')
        kit.show(False)
        print('STAGES', name, tr)
    if opt.get('blend'):
        first = next(iter(kits.values()))
        first.show(True)
        body.paint(CA.painter(first.w, body.ctx))
        first.pose('idle', 0, None)
        bpy.ops.wm.save_as_mainfile(filepath=opt['blend'])
        print('SAVED', opt['blend'])
