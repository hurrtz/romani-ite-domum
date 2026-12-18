# Puts the carrier's moves on a ready-made character: a Rigify figure such as Jack of the "Body Mechanics Rigs" file.
# His skin and its weights are kept as they are. The control rig is left out: a plain skeleton carrying the names of
# his deform bones takes its place, and every bone is put where folkrig's solved skeleton says (see mech_fit.py).
# Run: Blender -b --factory-startup --disable-autoexec <rig file> -P mech_build.py -- <out .blend> <raw dir> [options]
#   options: clips=stand,walk  dirs=0,1  frames=0,2  pixels=0  straight=0  beauty=stand:0:1,carry:2:1  name=Jack
import bpy, bmesh, sys, os, json, math, time
import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import carrier_render as CR
F, CB = CR.F, CR.CB
import mech_fit as MF

RIG = 'FigureRig'
SIDES = (('L', 1), ('R', -1))
HAND_BONES = ('DEF-hand', 'DEF-palm', 'DEF-f_', 'DEF-thumb')
# What the figure is made of, for the pixel-art finish: name → (base colour, options of folk.js mat()). Skin is the cast's own.
STUFF = {'figShirt': ('#d9d6d0', {}), 'figJeans': ('#2f4f9e', {}), 'figGlove': ('#3a3436', {}), 'figShoe': ('#3a3436', {}), 'figSole': ('#d9d6d0', {})}


def kind(rgb, bone):
    """Which stuff a face is made of, from the colour of the texture under it and the bone that moves it."""
    r, g, b = rgb
    foot = bone.startswith(('DEF-foot', 'DEF-toe'))
    if max(rgb) < 80:
        return 'figShoe' if foot else 'figGlove' if bone.startswith(HAND_BONES + ('DEF-forearm',)) else 'figJeans'
    if b > r + 30:
        return 'figJeans'
    if max(rgb) - min(rgb) < 56 and min(rgb) > 140:
        return 'figSole' if foot else 'figShirt'
    return 'skin1'


def part(bone):
    """→ (group, class): the group decides where lines are drawn, the class what may shade what."""
    side = bone[-1] if bone[-2:] in ('.L', '.R') else bone.split('.')[-2] if bone.count('.') > 1 else ''
    side = 'L' if '.L' in bone else 'R' if '.R' in bone else ''
    if bone == 'DEF-spine.006':
        return 'head', 'head'
    if bone in ('DEF-spine.004', 'DEF-spine.005'):
        return 'neck', 'fig'
    if bone.startswith(('DEF-thigh', 'DEF-shin', 'DEF-foot', 'DEF-toe')):
        return 'leg' + side, 'low'
    if bone.startswith('DEF-pelvis') or bone == 'DEF-spine':
        return 'body', 'low'
    if bone.startswith(HAND_BONES):
        return 'hand' + side, 'fig'
    if bone.startswith(('DEF-upper_arm', 'DEF-forearm')):
        return 'arm' + side, 'fig'
    return 'body', 'fig'


def true_world(ob):
    """Where an object stands, from its own numbers: a character whose collection is switched off (Jill) has a stale matrix_world."""
    m = ob.matrix_basis.copy()
    return true_world(ob.parent) @ ob.matrix_parent_inverse @ m if ob.parent else m


def build(name='Jack', height=23.0):
    scene = bpy.context.scene
    skin, rig = bpy.data.objects[name], bpy.data.objects[name + ' Controls']
    rw = true_world(rig)
    J = {b.name: {'head': list(rw @ b.head_local), 'tail': list(rw @ b.tail_local)} for b in rig.data.bones if b.use_deform}
    M = MF.measure(J, height)
    scene['figure_joints'] = json.dumps(J)
    MF.apply(M)
    k, y0 = M['k'], M['y0']
    S = Matrix.Translation((0, -k * y0, 0)) @ Matrix.Scale(k, 4)   # the rig file's space → Blender's, at the size of a sprite figure
    world = true_world(skin)
    # the skin alone: everything else of the file goes (controls, widgets, the other character, its scripts)
    for ob in list(bpy.data.objects):
        if ob != skin:
            bpy.data.objects.remove(ob, do_unlink=True)
    for t in list(bpy.data.texts):
        bpy.data.texts.remove(t)
    for c in list(skin.users_collection):
        c.objects.unlink(skin)
    scene.collection.objects.link(skin)
    for c in list(bpy.data.collections):
        bpy.data.collections.remove(c)
    skin.parent = None
    skin.modifiers.clear()
    skin.hide_viewport = skin.hide_render = False
    skin.hide_set(False)
    me = skin.data
    me.transform(S @ world)
    skin.matrix_world = Matrix.Identity(4)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bm.to_mesh(me)
    bm.free()
    me.update()
    # what every face is made of and which part it belongs to
    img = me.materials[0].node_tree.nodes['Image Texture'].image if 'Image Texture' in me.materials[0].node_tree.nodes else next(n.image for n in me.materials[0].node_tree.nodes if n.type == 'TEX_IMAGE')
    w, h = img.size
    px = np.empty(w * h * 4, 'f'); img.pixels.foreach_get(px)
    px = px.reshape(h, w, 4)
    to8 = lambda c: [int(round(255 * (12.92 * v if v <= 0.0031308 else 1.055 * v ** (1 / 2.4) - 0.055))) for v in c] if img.colorspace_settings.name != 'sRGB' else [int(round(255 * v)) for v in c]
    uv = me.uv_layers.active.data
    groups = {g.index: g.name for g in skin.vertex_groups}
    nf = len(me.polygons)
    fmat, fgrp, fcls, counts = np.zeros(nf, 'i'), np.zeros(nf, 'i'), np.zeros(nf, 'i'), {}
    for p in me.polygons:
        u = np.mean([uv[li].uv for li in p.loop_indices], axis=0)
        rgb = to8(px[min(h - 1, int(u[1] % 1 * h)), min(w - 1, int(u[0] % 1 * w)), :3])
        wts = {}
        for vi in p.vertices:
            for g in me.vertices[vi].groups:
                wts[groups[g.group]] = wts.get(groups[g.group], 0) + g.weight
        bone = max(wts, key=wts.get)
        stuff = kind(rgb, bone)
        if stuff not in CB.MAT_NAMES:
            CB.MAT_NAMES.append(stuff)
        grp, cls = part(bone)
        fmat[p.index], fgrp[p.index], fcls[p.index] = CB.MAT_NAMES.index(stuff), CB.GROUPS.index(grp), CB.CLASSES.index(cls)
        counts[stuff] = counts.get(stuff, 0) + 1
    for nm, arr in (('fmat', fmat), ('fgrp', fgrp), ('fcls', fcls), ('fflat', np.zeros(nf, 'i'))):
        a = me.attributes.get(nm) or me.attributes.new(nm, 'INT', 'FACE')
        a.data.foreach_set('value', arr)
    # the skeleton: his deform bones, each on its own
    rest = {n: {'head': M['P'](b['head']), 'tail': M['P'](b['tail'])} for n, b in J.items()}
    arm_data = bpy.data.armatures.new(RIG)
    arm = bpy.data.objects.new(RIG, arm_data)
    scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    for n, b in list(rest.items()) + [('crate', {'head': F.GROUND, 'tail': F.add(F.GROUND, [0, 2.0, 0])})]:
        eb = arm_data.edit_bones.new(n)
        eb.head, eb.tail = CB.B(b['head']), CB.B(b['tail'])
        eb.roll = 0
    bpy.ops.object.mode_set(mode='OBJECT')
    arm_data.display_type = 'STICK'
    skin.modifiers.new('Armature', 'ARMATURE').object = arm
    crate = CB.make_object(scene, 'Crate', [CB.X(F.GROUND, F.CRATE, 'crate', bones={'crate': 1}, grp='load', cls='load', pat=CB.boards,
                                                 cuts_x=[-0.84, -0.5, -0.38, -0.07, 0.07, 0.38, 0.5, 0.84], cuts_y=[-0.7, 0.7])])
    crate.modifiers.new('Armature', 'ARMATURE').object = arm
    scene.name = name
    CB.SCENE = scene.name
    scene['folk_mats'] = json.dumps(CB.MAT_NAMES)
    scene['folk_groups'] = json.dumps(CB.GROUPS)
    scene['folk_classes'] = json.dumps(CB.CLASSES)
    R = dict(rest=rest, real=M['real'], body=dict(F.BODY))
    scene['figure_rest'] = json.dumps(R)
    # the clips on the timeline, as in the carrier's own file
    for pb in arm.pose.bones:
        pb.rotation_mode = 'QUATERNION'
    arm.animation_data_create()
    arm.animation_data.action = bpy.data.actions.new(name + 'Clips')
    scene.timeline_markers.clear()
    last = 1
    for clip in F.ORDER:
        scene.timeline_markers.new(clip, frame=CB.FIRST[clip])
        for f in range(F.CLIPS[clip]['frames']):
            apply_pose(arm, F.build(clip, f), R)
            for pb in arm.pose.bones:
                for path in ('location', 'rotation_quaternion', 'scale'):
                    pb.keyframe_insert(path, frame=CB.FIRST[clip] + f)
            last = CB.FIRST[clip] + f
    scene.frame_start, scene.frame_end = 1, last
    scene.render.fps = 8
    scene.frame_set(1)
    return dict(scale=round(k, 4), faces=nf, stuff=counts, bones=len(arm.pose.bones), frames=last, texts=len(bpy.data.texts))


# ---------- posing ----------
def bone_poses(s, R):
    """For every bone: where its head goes, how it is turned from the bind pose, and how far it is stretched along itself."""
    H0, real, b = {n: v['head'] for n, v in R['rest'].items()}, R['real'], R['body']
    out = {}
    hips0 = [0, b['hipY'], 0]
    waist0 = [0, b['hipY'] + b['waist'], 0]
    base0 = [0, b['hipY'] + b['waist'] + b['belly'], 0]
    neck0 = [0, b['hipY'] + b['torso'], b['neckZ']]
    headC0 = F.add(neck0, [0, b['head'][1] * 0.9, b['headZ']])

    def follow(names, at, at0, D, k=1, axis=None, own=False):
        for n in names:
            off = F.sub(H0[n], at0)
            if axis and k != 1:
                off = F.add(off, F.mul(axis, F.dot(off, axis) * (k - 1)))
            out[n] = (F.add(at, F.mv(D, off)), D, k if own else 1)

    def link(n, at, D, to0, to):
        """A bone whose head rides on a frame and whose tail end is held by another joint."""
        u0, u1 = F.sub(to0, H0[n]), F.sub(to, at)
        out[n] = (at, F.mm(CB.swing(F.mv(D, F.unit(u0)), F.unit(u1)), D), F.length(u1) / F.length(u0))

    follow(['DEF-spine', 'DEF-pelvis.L', 'DEF-pelvis.R'], s['hips'], hips0, s['Rp'])
    follow(['DEF-spine.001'], s['waist'], waist0, s['Rm'])
    follow(['DEF-spine.002', 'DEF-spine.003', 'DEF-spine.004'], s['base'], base0, s['Rs'])
    follow(['DEF-spine.006'], s['headC'], headC0, s['Rh'])
    link('DEF-spine.005', F.add(s['base'], F.mv(s['Rs'], F.sub(H0['DEF-spine.005'], base0))), s['Rs'], H0['DEF-spine.006'], out['DEF-spine.006'][0])
    for S, side in SIDES:
        A, L = s['arm' + S], s['leg' + S]
        mirror = lambda p: [side * p[0], p[1], p[2]]
        sh0, el0, palm0, hip0, knee0, ankle0 = (mirror(real[key]) for key in ('sh', 'el', 'hand', 'hip', 'knee', 'ankle'))
        clav = 'DEF-shoulder.' + S
        link(clav, F.add(s['base'], F.mv(s['Rs'], F.sub(H0[clav], base0))), s['Rs'], sh0, A['sh'])
        for base, a, m, e, a0, m0, e0, first, second in (
                (s['Rs'], A['sh'], A['el'], A['hand'], sh0, el0, palm0, ['DEF-upper_arm.%s', 'DEF-upper_arm.%s.001'], ['DEF-forearm.%s', 'DEF-forearm.%s.001']),
                (s['Rp'], L['hip'], L['knee'], L['ankle'], hip0, knee0, ankle0, ['DEF-thigh.%s', 'DEF-thigh.%s.001'], ['DEF-shin.%s', 'DEF-shin.%s.001'])):
            u0, v0, u1, v1 = F.sub(m0, a0), F.sub(e0, m0), F.sub(m, a), F.sub(e, m)
            D1 = F.mm(CB.swing(F.mv(base, F.unit(u0)), F.unit(u1)), base)
            D2 = F.mm(CB.swing(F.mv(D1, F.unit(v0)), F.unit(v1)), D1)
            k1, k2 = F.length(u1) / F.length(u0), F.length(v1) / F.length(v0)
            follow([n % S for n in first], a, a0, D1, k1, F.unit(u0), own=True)
            follow([n % S for n in second], m, m0, D2, k2, F.unit(v0), own=True)
            if first[0].startswith('DEF-upper'):                 # the hand is one piece with the forearm: palms turn inward as the arms come down
                hand = [n for n in H0 if n.startswith(HAND_BONES) and n.endswith('.' + S)]
                follow([n for n in hand if 'thumb' not in n], m, m0, D2, k2, F.unit(v0))
                # the thumb is modelled spread wide; a hand at rest keeps it by the forefinger
                T0, pivot = R['rest']['DEF-thumb.03.' + S]['tail'], H0['DEF-thumb.01.' + S]
                t0, along = F.unit(F.sub(T0, pivot)), F.unit(F.sub(R['rest']['DEF-f_index.03.' + S]['tail'], H0['DEF-f_index.01.' + S]))
                fold = max(0.0, math.acos(F.clamp(F.dot(t0, along), -1, 1)) - 0.3)
                axis = F.unit(F.cross(t0, along))
                Rt = CB.swing(t0, F.unit(F.add(F.mul(t0, math.cos(fold)), F.mul(F.cross(axis, t0), math.sin(fold)))))
                for n in hand:
                    if 'thumb' in n:
                        off = F.sub(F.add(pivot, F.mv(Rt, F.sub(H0[n], pivot))), m0)
                        out[n] = (F.add(m, F.mv(D2, off)), F.mm(D2, Rt), 1)
                close = s.get('fist' + S)
                if close:                                        # a hand that holds something: the fingers come round to the palm
                    axis0 = F.unit(v0)
                    knuckles = F.sub(H0['DEF-f_pinky.01.' + S], H0['DEF-f_index.01.' + S])
                    for finger in ('index', 'middle', 'ring', 'pinky'):
                        names = ['DEF-f_%s.%02d.%s' % (finger, i, S) for i in (1, 2, 3)]
                        d = F.unit(F.sub(H0[names[1]], H0[names[0]]))
                        palm = F.cross(d, knuckles)
                        palm = F.unit(F.sub(palm, F.mul(d, F.dot(palm, d))))
                        if palm[1] > 0:                          # the model rests with its palms down
                            palm = F.mul(palm, -1)
                        turned, at = F.I3, H0[names[0]]
                        for i, n in enumerate(names):
                            a = close * (1.25, 1.4, 0.8)[i]
                            turned = F.mm(CB.swing(d, F.add(F.mul(d, math.cos(a)), F.mul(palm, math.sin(a)))), turned)
                            off = F.sub(at, m0)
                            if k2 != 1:
                                off = F.add(off, F.mul(axis0, F.dot(off, axis0) * (k2 - 1)))
                            out[n] = (F.add(m, F.mv(D2, off)), F.mm(D2, turned), 1)
                            if i < 2:
                                at = F.add(at, F.mv(turned, F.sub(H0[names[i + 1]], H0[n])))
                        if finger == 'index':                    # and the thumb lies over them
                            a = close * 0.9
                            over = F.mm(CB.swing(along, F.unit(F.add(F.mul(along, math.cos(a)), F.mul(palm, math.sin(a))))), Rt)
                            for n in hand:
                                if 'thumb' in n:
                                    off = F.sub(F.add(pivot, F.mv(over, F.sub(H0[n], pivot))), m0)
                                    out[n] = (F.add(m, F.mv(D2, off)), F.mm(D2, over), 1)
            else:
                follow(['DEF-foot.' + S, 'DEF-toe.' + S], e, e0, L['R'])
    if s.get('crate'):
        out['crate'] = (s['crate']['c'], s['crate']['R'], 1)
    else:
        out['crate'] = ([0, -6, 0], F.I3, 0.001)
    return out


def apply_pose(arm, s, R):
    done = bone_poses(s, R)
    for name, (p, D, k) in done.items():
        pb = arm.pose.bones[name]
        rest = pb.bone.matrix_local
        scale = Matrix.Diagonal((k, k, k)) if name == 'crate' else Matrix.Diagonal((1, k, 1))
        pb.matrix_basis = rest.inverted() @ (Matrix.Translation(CB.B(p)) @ (CB.M3(D) @ rest.to_3x3() @ scale).to_4x4())
    return done


# ---------- the render, with the carrier's own machinery ----------
def stage(scene):
    arm = scene.objects[RIG]
    meshes = {}
    for ob in scene.objects:
        if ob.type != 'MESH':
            continue
        me = ob.data
        nf = len(me.polygons)
        get = lambda nm: (lambda a: (me.attributes[nm].data.foreach_get('value', a), a)[1])(np.empty(nf, 'i'))
        tri = np.empty(nf * 3, 'i'); me.polygons.foreach_get('vertices', tri)
        meshes[ob.name] = dict(ob=ob, tri=tri.reshape(-1, 3), mat=get('fmat'), grp=get('fgrp'), cls=get('fcls'), flat=get('fflat'))
    return dict(scene=scene, arm=arm, R=json.loads(scene['figure_rest']), meshes=meshes, names=list(meshes), classes=json.loads(scene['folk_classes']),
                mats=json.loads(scene['folk_mats']), groups=json.loads(scene['folk_groups']))


def pose(st, clip, frame, d, snapping=True):
    s = F.build(clip, frame, d, snapping=snapping)
    apply_pose(st['arm'], s, st['R'])
    crate = st['meshes']['Crate']['ob']
    crate.hide_viewport = crate.hide_render = not s.get('crate')
    bpy.context.view_layer.update()
    return s


CR.stage, CR.pose = stage, pose

if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--') + 1:]
    opt = dict(a.split('=', 1) for a in args[2:])
    nums = lambda key: [int(v) for v in opt[key].split(',')] if opt.get(key) else None
    t0 = time.time()
    info = build(opt.get('name', 'Jack'))
    print('BUILT', json.dumps(info), round(time.time() - t0, 1))
    bpy.ops.wm.save_as_mainfile(filepath=args[0])
    out = args[1]
    os.makedirs(out, exist_ok=True)
    if opt.get('beauty'):
        shots = [(c, int(f), int(d)) for c, f, d in (x.split(':') for x in opt['beauty'].split(','))]
        print('BEAUTY', CR.beauty(out, shots, zoom=int(opt.get('zoom', 8))))
    if opt.get('pixels', '1') != '0' or opt.get('straight', '1') != '0':
        took = CR.render(out, clips=opt['clips'].split(',') if opt.get('clips') else None, frames=nums('frames'), dirs=nums('dirs'),
                         straight=opt.get('straight', '1') != '0', pixels=opt.get('pixels', '1') != '0')
        meta_path = os.path.join(out, 'meta.json')
        meta = json.load(open(meta_path))
        meta['newmats'] = {k: list(v) for k, v in STUFF.items()}
        meta['head'] = F.BODY['head']
        meta['face'] = {'eye': 0.6, 'w': 1, 'h': 2, 'mouth': 0}      # a head six pixels wide: eyes of one pixel by two, no mouth
        meta['shadow'] = 'thin'
        meta['headbox'] = [4, -5, 4]
        json.dump(meta, open(meta_path, 'w'))
        print('RENDERED', json.dumps(took))
        bpy.ops.wm.save_as_mainfile(filepath=args[0])           # once more, now with the sprite camera and its sun in the file
