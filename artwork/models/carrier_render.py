# Turns the Blender carrier into the raw material of sprites. For every clip, frame and facing the figure is
# posed, then looked at through the sprite camera one pixel at a time: what was hit (material, part), how far
# away, which way the surface faces, and whether the sun reaches it. A second pass renders the same picture
# with Blender's own renderer ("straight"). finish.mjs turns both into sprite sheets.
# Runs inside Blender: live (import and call) or `Blender -b carrier.blend -P carrier_render.py -- <out dir> [clips]`.
import bpy, os, sys, json, math, time, importlib
import numpy as np
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import folkrig as F
import carrier_build as CB
importlib.reload(F)
importlib.reload(CB)

W, H, OX, OY, S = F.CELL['W'], F.CELL['H'], F.CELL['ox'], F.CELL['oy'], F.CELL['S']
FAR = 80.0
STRAIGHT_ZOOM = 4


def stage(scene):
    """Everything about the built scene that stays the same from picture to picture."""
    CB.window_scene(scene)
    arm = scene.objects['CarrierRig']
    classes = json.loads(scene['folk_classes'])
    meshes = {}
    for ob in scene.objects:
        if ob.type != 'MESH':
            continue
        me = ob.data
        nf = len(me.polygons)
        get = lambda name: (lambda a: (me.attributes[name].data.foreach_get('value', a), a)[1])(np.empty(nf, 'i'))
        tri = np.empty(nf * 3, 'i'); me.polygons.foreach_get('vertices', tri)
        meshes[ob.name] = dict(ob=ob, tri=tri.reshape(-1, 3), mat=get('fmat'), grp=get('fgrp'), cls=get('fcls'), flat=get('fflat'))
    return dict(scene=scene, arm=arm, s0=F.solve(F.rest_pose()), meshes=meshes, names=list(meshes), classes=classes,
                mats=json.loads(scene['folk_mats']), groups=json.loads(scene['folk_groups']))


def pose(st, clip, frame, d, snapping=True):
    s = F.build(clip, frame, d, snapping=snapping)
    CB.apply_pose(st['arm'], s, st['s0'])
    held = bool(s.get('crate'))
    crate, face = st['meshes']['Crate']['ob'], st['meshes'].get('Face')
    crate.hide_viewport = crate.hide_render = not held
    if face:
        face['ob'].hide_viewport = True                         # modelled eyes and mouth are for the straight render only
        face['ob'].hide_render = False
    bpy.context.view_layer.update()
    return s


def look(st, d, s, prop):
    """One picture as arrays over the sprite cell."""
    scene, dg = st['scene'], bpy.context.evaluated_depsgraph_get()
    cam = F.Camera(d * F.TAU / 8)
    T = cam.T
    right, up, back = CB.B(T[0:3]), CB.B(T[3:6]), CB.B(T[6:9])
    view = -back
    sun = CB.B(F.mv(F.tr(cam.Y), F.LIGHT_W))                    # toward the light: fixed to the camera, not to the figure
    C = st['classes']
    FIG, LOW, HEAD, LOAD, LIT, FACE = (C.index(k) for k in ('fig', 'low', 'head', 'load', 'lit', 'face'))
    PROP = len(C)                                               # a crate standing in the world
    index = {name: k for k, name in enumerate(st['names'])}
    cls_of = [st['meshes'][n]['cls'] for n in st['names']]
    crate_k = index['Crate']
    obj = np.full((H, W), -1, 'i'); face = np.zeros((H, W), 'i')
    P = np.zeros((H, W, 3)); N = np.zeros((H, W, 3))
    ground = np.zeros((H, W), 'u1')
    cast = scene.ray_cast
    klass = lambda k, f: PROP if (k == crate_k and prop) else int(cls_of[k][f])
    for j in range(H):
        row = up * ((OY - (j + 0.5)) / S) + back * FAR
        for i in range(W):
            o = row + right * ((i + 0.5 - OX) / S)
            hit, loc, nor, idx, ob, _m = cast(dg, o, view)
            if hit:
                obj[j, i] = index[ob.name]; face[j, i] = idx; P[j, i] = loc; N[j, i] = nor
            elif view.z < -1e-6:                                # the ground under this pixel: does anything stand between it and the sun?
                g = o + view * (-o.z / view.z)
                g.z = 0.03
                bits = 0
                for _ in range(12):
                    h2, l2, _n, i2, o2, _m = cast(dg, g, sun)
                    if not h2:
                        break
                    bits |= 2 if klass(index[o2.name], i2) == PROP else 1
                    g = l2 + sun * 0.02
                ground[j, i] = bits
    mat = np.zeros((H, W), 'u1'); grp = np.zeros((H, W), 'u1'); cls = np.zeros((H, W), 'u1'); flat = np.zeros((H, W), bool)
    for name, k in index.items():
        sel = obj == k
        if not sel.any():
            continue
        m = st['meshes'][name]
        f = face[sel]
        mat[sel] = m['mat'][f] + 1; grp[sel] = m['grp'][f]; flat[sel] = m['flat'][f] > 0
        cls[sel] = PROP if (k == crate_k and prop) else m['cls'][f]
        ev = m['ob'].evaluated_get(dg)
        me = ev.to_mesh()
        nv = len(me.vertices)
        co = np.empty(nv * 3, 'f'); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3).astype(float)
        vn = np.empty(nv * 3, 'f'); me.vertex_normals.foreach_get('vector', vn); vn = vn.reshape(-1, 3).astype(float)
        ev.to_mesh_clear()
        t = m['tri'][f]
        a, b, c = co[t[:, 0]], co[t[:, 1]], co[t[:, 2]]
        v0, v1, v2 = b - a, c - a, P[sel] - a
        d00, d01, d11 = (v0 * v0).sum(1), (v0 * v1).sum(1), (v1 * v1).sum(1)
        d20, d21 = (v2 * v0).sum(1), (v2 * v1).sum(1)
        den = d00 * d11 - d01 * d01
        den[np.abs(den) < 1e-12] = 1e-12
        v = (d11 * d20 - d01 * d21) / den
        w = (d00 * d21 - d01 * d20) / den
        n = vn[t[:, 0]] * (1 - v - w)[:, None] + vn[t[:, 1]] * v[:, None] + vn[t[:, 2]] * w[:, None]
        keep = flat[sel]
        n[keep] = N[sel][keep]
        N[sel] = n
    hitm = obj >= 0
    ln = np.linalg.norm(N, axis=2); ln[ln < 1e-9] = 1
    N /= ln[:, :, None]
    away = (N @ np.array(view)) > 0                             # a shell seen from inside
    N[away] *= -1
    # does the sun reach it? A part is shaded only by its own kind, as in folk.js: the head by the head, legs and
    # skirt by each other, the trunk and arms by anything but the head. A turning head then never flickers the chest.
    shade = np.zeros((H, W), 'u1')
    for j, i in zip(*np.nonzero(hitm)):
        r = int(cls[j, i])
        if r == LIT:
            continue
        o = Vector(P[j, i]) + Vector(N[j, i]) * 0.65 + sun * 0.3
        for _ in range(8):
            h2, l2, _n, i2, o2, _m = cast(dg, o, sun)
            if not h2:
                break
            c2 = klass(index[o2.name], i2)
            if (c2 == HEAD) if r == HEAD else (c2 in (LOW, LIT)) if r == LOW else (c2 == PROP) if r == PROP else (c2 not in (PROP, HEAD, FACE)):
                shade[j, i] = 1
                break
            o = l2 + sun * 0.02
    Pf = np.stack([P[:, :, 0], P[:, :, 2], -P[:, :, 1]], 2)     # back to figure space, then into the camera's
    Nf = np.stack([N[:, :, 0], N[:, :, 2], -N[:, :, 1]], 2)
    Tn = np.array([T[0:3], T[3:6], T[6:9]])
    zb = np.where(hitm, (Pf @ Tn[2]) * S, -1e9).astype('f4')
    nv_ = np.clip(np.rint((Nf @ Tn.T) * 127), -127, 127).astype('i1')
    nv_[~hitm] = 0
    return dict(zb=zb, mat=mat, grp=grp, cls=cls, shade=shade, ground=ground, n=nv_)


# ---------- Blender's own render of the same picture ----------
def straight_setup(scene):
    cam = scene.objects.get('SpriteCamera')
    if not cam:
        cam = bpy.data.objects.new('SpriteCamera', bpy.data.cameras.new('SpriteCamera'))
        scene.collection.objects.link(cam)
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = W / S
    cam.data.clip_start, cam.data.clip_end = 1, 400
    scene.camera = cam
    sun = scene.objects.get('SpriteSun')
    if not sun:
        sun = bpy.data.objects.new('SpriteSun', bpy.data.lights.new('SpriteSun', 'SUN'))
        scene.collection.objects.link(sun)
    sun.data.energy = 4.2
    sun.data.angle = math.radians(3)
    world = scene.world or bpy.data.worlds.new('CarrierWorld')
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get('Background')
    if bg:
        bg.inputs[0].default_value = (0.78, 0.84, 1.0, 1)
        bg.inputs[1].default_value = 0.38
    r = scene.render
    r.engine = 'BLENDER_EEVEE'
    r.resolution_x, r.resolution_y, r.resolution_percentage = W * STRAIGHT_ZOOM, H * STRAIGHT_ZOOM, 100
    r.film_transparent = True
    r.image_settings.file_format = 'PNG'
    r.image_settings.color_mode = 'RGBA'
    r.image_settings.color_depth = '8'
    scene.view_settings.view_transform = 'Standard'
    scene.view_settings.look = 'None'
    try:
        scene.eevee.taa_render_samples = 16
        scene.eevee.use_shadows = True
        scene.eevee.use_gtao = True
    except Exception:
        pass
    return cam, sun


def straight_aim(cam, sun, d):
    c = F.Camera(d * F.TAU / 8)
    T = c.T
    right, up, back = CB.B(T[0:3]), CB.B(T[3:6]), CB.B(T[6:9])
    rot = Matrix((right, up, back)).transposed()                # columns: the camera's x, y and z (it looks down -z)
    cam.matrix_world = Matrix.Translation(up * ((OY - H / 2) / S) + back * FAR) @ rot.to_4x4()
    light = CB.B(F.mv(F.tr(c.Y), F.LIGHT_W))
    sun.matrix_world = Vector((0, 0, 1)).rotation_difference(light).to_matrix().to_4x4()


CHANNELS = (('zb', 'f4', 1), ('mat', 'u1', 1), ('grp', 'u1', 1), ('cls', 'u1', 1), ('shade', 'u1', 1), ('ground', 'u1', 1), ('n', 'i1', 3))


def render(out, clips=None, frames=None, dirs=None, straight=True, pixels=True, snapping=True):
    scene = bpy.data.scenes[CB.SCENE]
    st = stage(scene)
    os.makedirs(out, exist_ok=True)
    if straight:
        cam, sun = straight_setup(scene)
        os.makedirs(os.path.join(out, 'straight'), exist_ok=True)
    meta_path = os.path.join(out, 'meta.json')
    meta = json.load(open(meta_path)) if os.path.exists(meta_path) else {}
    meta.update(dict(cell=F.CELL, mats=st['mats'], groups=st['groups'], crease=CB.CREASE, classes=st['classes'] + ['prop'], zoom=STRAIGHT_ZOOM,
                     channels=[[n, t, k] for n, t, k in CHANNELS], clips=meta.get('clips', {})))
    took = {}
    # Blender's renderer re-reads the keyed timeline before every picture, which would undo a pose set by hand
    # (the pose made for one facing: joints on its pixel grid, the head turned a little to the viewer). So the
    # keys are set aside while the pictures are made and put back afterwards.
    anim = st['arm'].animation_data
    action, slot = (anim.action, getattr(anim, 'action_slot', None)) if anim else (None, None)
    if anim:
        anim.action = None
    for clip in clips or F.ORDER:
        t0 = time.time()
        n = F.CLIPS[clip]['frames']
        fr, dr = list(frames or range(n)), list(dirs or range(8))
        data = {name: np.zeros((n, 8, H, W) + ((k,) if k > 1 else ()), t) for name, t, k in CHANNELS}
        pictures = [[None] * 8 for _ in range(n)]
        for f in fr:
            for d in dr:
                s = pose(st, clip, f, d, snapping)
                if pixels:
                    got = look(st, d, s, s['prop'])
                    for name, _t, _k in CHANNELS:
                        data[name][f, d] = got[name]
                pictures[f][d] = dict(headC=s['headC'], Rh=s['Rh'], blink=bool(s['pose'].get('blink')))
                if straight:
                    straight_aim(cam, sun, d)
                    scene.render.filepath = os.path.join(out, 'straight', '%s-%d-%d.png' % (clip, f, d))
                    bpy.ops.render.render(write_still=True)
        if pixels:
            with open(os.path.join(out, clip + '.bin'), 'wb') as fh:
                for name, _t, _k in CHANNELS:
                    data[name].tofile(fh)
        meta['clips'][clip] = dict(frames=n, done=[fr, dr], pictures=pictures)
        took[clip] = round(time.time() - t0, 1)
    json.dump(meta, open(meta_path, 'w'))
    if anim and action:
        anim.action = action
        if slot is not None and anim.action_slot != slot:
            anim.action_slot = slot
    crate = st['meshes']['Crate']['ob']
    crate.hide_viewport = crate.hide_render = False
    if st['meshes'].get('Face'):
        st['meshes']['Face']['ob'].hide_viewport = False
    scene.frame_set(scene.frame_current)                        # back to the keyed pose of the timeline
    return took


def beauty(out, shots, zoom=8):
    """Large pictures of the model through the sprite camera, to show what Blender holds: shots = [(clip, frame, facing), ...]."""
    scene = bpy.data.scenes[CB.SCENE]
    st = stage(scene)
    cam, sun = straight_setup(scene)
    anim = st['arm'].animation_data
    action, slot = (anim.action, getattr(anim, 'action_slot', None)) if anim else (None, None)
    if anim:
        anim.action = None
    scene.render.resolution_x, scene.render.resolution_y = W * zoom, H * zoom
    files = []
    for clip, f, d in shots:
        pose(st, clip, f, d, snapping=False)
        straight_aim(cam, sun, d)
        scene.render.filepath = os.path.join(out, 'model-%s-%d-%d.png' % (clip, f, d))
        bpy.ops.render.render(write_still=True)
        files.append(scene.render.filepath)
    scene.render.resolution_x, scene.render.resolution_y = W * STRAIGHT_ZOOM, H * STRAIGHT_ZOOM
    if anim and action:
        anim.action = action
        if slot is not None and anim.action_slot != slot:
            anim.action_slot = slot
    crate = st['meshes']['Crate']['ob']
    crate.hide_viewport = crate.hide_render = False
    if st['meshes'].get('Face'):
        st['meshes']['Face']['ob'].hide_viewport = False
    scene.frame_set(scene.frame_current)
    return files

if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    print('RENDERED', json.dumps(render(args[0], clips=args[1].split(',') if len(args) > 1 else None)))
