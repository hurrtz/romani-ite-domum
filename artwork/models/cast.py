# The nine trades on a ready-made body (Jack or Jill of the "Body Mechanics Rigs" file): what each wears, what it
# carries, and how it moves. Plain Python: used inside Blender (cast_build.py) and outside it (python3 cast.py → a
# check of every pose). Everything is measured from the body in use (folkrig.BODY after mech_fit.apply), so the
# same moves fit the man and the woman.
import math
import folkrig as F
from folkrig import add, sub, mul, unit, cross, mix, mm, mv, rx, ry, rz, frame, key, smooth, clamp, lerp, length, dot, TAU, I3

PX = F.PX


# ---------- solids (the format of carrier_build.make_object) ----------
def E(c, r, mat, m=None, **o):
    return dict(t='ell', c=list(c), r=list(r) if isinstance(r, (list, tuple)) else [r, r, r], m=m or I3, mat=mat, bones={}, seg=o.pop('seg', 20), **o)


def K(a, b, ra, rb, mat, **o):                    # a cone with flat ends
    return dict(t='cap', a=list(a), b=list(b), ra=ra, rb=rb, round=False, mat=mat, bones={}, seg=o.pop('seg', 14), **o)


def C(a, b, r, mat, **o): return K(a, b, r, r, mat, **o)


def T2(a, b, ra, rb, mat, **o):                   # a cone with round ends
    p = K(a, b, ra, rb, mat, **o)
    p['round'] = True
    return p


def X(c, h, mat, m=None, **o):
    return dict(t='box', c=list(c), r=list(h), m=m or I3, mat=mat, bones={}, **o)


# ---------- tools (y runs along the handle from the fist, z is where the working edge points) ----------
# along: how far the working point lies up the handle; out: how far it stands off the handle; grip: where it balances
AXE = dict(along=10.4, out=2.0, grip=6.8)
PICK = dict(along=9.9, out=3.1, grip=6.8)
HAMMER = dict(along=4.1, out=1.0, grip=0.3)


def axe(): return [C([0, -0.8, 0], [0, 11.2, 0], 0.3, 'wood'), X([0, 10.4, 0.95], [0.26, 1.0, 1.15], 'steel'), X([0, 10.4, -0.35], [0.36, 0.6, 0.35], 'iron')]
def pick(): return [C([0, -0.8, 0], [0, 10.9, 0], 0.3, 'wood'), T2([0, 10.5, 0.2], [0, 9.9, 3.1], 0.5, 0.16, 'iron'), T2([0, 10.5, -0.2], [0, 9.9, -3.1], 0.5, 0.16, 'iron')]
def hammer(m='hammer'): return [C([0, -0.7, 0], [0, 4.0, 0], 0.26, 'wood'), X([0, 4.1, 0], [0.55, 0.6, 1.0], m)]
def chisel(): return [C([0, -1.9, 0], [0, 0.7, 0], 0.24, 'iron')]      # its origin is the fist, just under its head
def sickle(): return [C([0, -0.8, 0], [0, 1.2, 0], 0.3, 'darkWood'), T2([0, 1.2, 0], [0, 2.7, 1.0], 0.28, 0.26, 'steel'), T2([0, 2.7, 1.0], [0, 3.3, 2.5], 0.26, 0.22, 'steel'), T2([0, 3.3, 2.5], [0, 2.5, 3.8], 0.22, 0.14, 'steel')]


ROD = 22.0
def rod(): return [K([0, -1.6, 0], [0, ROD, 0], 0.32, 0.2, 'wicker'), C([0, -1.6, 0], [0, 1.2, 0], 0.4, 'darkLeather')]
def fish(k=1.0): return [E([0, 0, 0], [0.5 * k, 1.5 * k, 0.8 * k], 'fish'), E([0, -1.9 * k, 0], [0.25 * k, 0.6 * k, 0.9 * k], 'fish-1')]


PILUM = dict(butt=7.5, tip=15.8)
def pilum(): return [C([0, -7.5, 0], [0, 9, 0], 0.28, 'wood'), E([0, 8.8, 0], [0.5, 0.5, 0.5], 'bronze'), K([0, 9, 0], [0, 14.8, 0], 0.28, 0.16, 'iron'), E([0, 15.1, 0], [0.36, 0.9, 0.36], 'steel')]


def scutum(x, y, z):
    if z < 0:
        return 'darkWood'
    if abs(x) > 0.84 or abs(y) > 0.9:
        return 'bronze'
    if abs(y) < 0.08 and abs(x) < 0.7:
        return 'gold'
    return None


def shield():
    return [X([0, 0, 0], [3.0, 4.9, 0.28], 'red', pat=scutum, cuts_x=[-0.84, -0.7, 0.7, 0.84], cuts_y=[-0.9, -0.08, 0.08, 0.9]), E([0, 0, 0.4], [1.0, 1.0, 0.6], 'bronze')]


def tongs(): return [C([-0.22, -0.6, 0], [0.1, 3.6, 0], 0.17, 'iron'), C([0.22, -0.6, 0], [-0.1, 3.6, 0], 0.17, 'iron')]
def hot_bar(): return [X([0, 0, 0], [0.3, 0.26, 1.1], 'ember')]
def loaf(c): return E(c, [1.1, 0.7, 1.1], 'bread', seg=14)
def basket(fill): return [K([0, -1.2, 0], [0, 0.6, 0], 1.9, 2.5, 'wicker', seg=20), E([0, 0.6, 0], [2.3, 0.22, 2.3], 'wickerIn')] + fill
def bread(): return basket([loaf([-1.0, 0.95, 0.3]), loaf([1.0, 0.95, -0.2]), loaf([0, 1.6, 0.2])])
def sheaf(): return [K([0, -2.2, 0], [0, 1.0, 0], 0.55, 0.62, 'straw'), E([0, 0.9, 0], [0.75, 0.3, 0.75], 'red', seg=12), K([0, 1.0, 0], [0, 3.3, 0], 0.62, 1.15, 'wheat'), E([0, 3.3, 0], [1.15, 0.45, 1.15], 'wheat-1', seg=14)]


# ---------- how things are held ----------
def propped(s, tool, spot):
    """A long tool standing on its head beside the right foot, the fist on the end of its handle."""
    d = unit(sub(spot, s['armR']['hand']))
    return sub(spot, mul(d, tool['along'])), frame(d, [-1, 0.15, 0.35])


def carried(s, grip, d, hint=None, hand='armR'):
    """A tool carried in a fist: it keeps its bearing to the body and only travels with the hand."""
    d = mv(s['Rs'], unit(d))
    return sub(s[hand]['hand'], mul(d, grip)), frame(d, mv(s['Rs'], hint or [0, -1, 0]))


def planted(s, foot, up):
    """A staff standing on the ground and leaning into the right fist; up: how far its own origin lies above its foot."""
    d = unit(sub(s['armR']['hand'], foot))
    return add(foot, mul(d, up)), frame(d, [0, 0, 1])


def swung(s):
    """A tool at work: its handle's bearing is part of the pose (given in the chest's own frame)."""
    t = s['pose']['tool']
    d = mv(s['Rs'], unit(t['d']))
    return s[t.get('hand', 'armR')]['hand'], frame(d, mv(s['Rs'], t['hint']) if t.get('hint') else cross([1, 0, 0], d))


def working_point(o, R, tool):
    return add(o, mv(R, [0, tool['along'], tool['out']]))


def on_toes(f, up):
    """A planted foot whose heel has come up: it turns about the ball of the foot, so the toes stay where they are."""
    A, B = F.BODY['ankle'], F.BALL
    c, s = math.cos(up), math.sin(up)
    go = B - B * c + A * s
    return [f[0] + math.sin(f[3]) * go, A * c + B * s - A, f[2] + math.cos(f[3]) * go, f[3], up]


FRONT, BACK = [2.0, 0, 1.5, 0.22], [-2.0, 0, -1.3, -0.5]       # a working stance: left foot forward
HANG = {'sw': 0.06, 'ab': 0.16, 'el': 0.5, 'turn': 0.1}        # an arm hanging with a tool in the fist


def rest(t, pose=None):
    """Standing still, four pictures: at rest, a breath in, at rest, a blink."""
    pose = pose or F.stand()
    f = F.jsround(t * 4) % 4
    if f == 1:
        pose['breath'] = PX
    if f == 3:
        pose['blink'] = True
    return pose


def tool_arm(t, sw=0.18, el=0.6):
    """The arm that carries a tool on a walk swings less than the free one."""
    return {'sw': sw * math.cos(t * TAU) + 0.1, 'ab': 0.16, 'turn': 0.1, 'el': el}


def at4(t, a, b, c, e):
    return key(t, [[0, a], [0.25, b], [0.375, c], [0.5, e], [0.625, e]])


def blow(t, keys, lean, drop, fwd, twist, head=0.3):
    """A blow in eight pictures: ready, one up, top, one down, the hit held for two, two back. keys = ready, up, top,
    down, hit, each {g: the fist in the chest's frame, d: the handle's bearing in it}."""
    ready, up, top, down, hit = keys
    path = lambda k: key(t, [[0, ready[k]], [0.125, up[k]], [0.25, top[k]], [0.375, down[k]], [0.5, hit[k]], [0.625, hit[k]]])
    return {'tool': {'d': unit(path('d'))}, 'armR': {'reach': path('g'), 'space': 'chest', 'pole': [-0.9, -0.2, -0.7]},
            'lean': at4(t, *lean), 'twist': at4(t, *twist), 'root': [0, at4(t, *drop), at4(t, *fwd)], 'head': [head, 0, 0], 'footL': FRONT, 'footR': BACK}


def second_hand(pose, gap, pole=(0.9, -0.3, -0.5)):
    """The left hand on the same handle, gap further along it than the right."""
    s = F.solve(dict(pose))
    d = mv(s['Rs'], unit(pose['tool']['d']))
    pose['armL'] = {'reach': add(s['armR']['hand'], mul(d, gap)), 'pole': list(pole)}
    return pose


HAMMERING = [{'g': [-1.7, 2.2, 4.0], 'd': [0.1, 0.35, 0.93]}, {'g': [-2.4, 5.6, 2.2], 'd': [-0.2, 0.9, 0.38]}, {'g': [-2.3, 8.6, 0.9], 'd': [-0.15, 0.9, -0.4]},
             {'g': [-1.9, 5.2, 3.8], 'd': [0, 0.55, 0.83]}, {'g': [-1.5, 1.5, 4.6], 'd': [0.12, -0.3, 0.95]}]
SWINGING = [{'g': [0.0, 1.6, 3.4], 'd': [0.15, 0.5, 0.85]}, {'g': [-0.8, 4.8, 3.0], 'd': [-0.1, 0.92, 0.38]}, {'g': [-0.5, 9.4, 1.6], 'd': [-0.1, 0.72, -0.69]},
            {'g': [-0.3, 6.2, 4.2], 'd': [0, 0.8, 0.6]}, {'g': [0.1, 1.4, 3.4], 'd': [0.03, 0.26, 0.965]}]


# the mason's blow is short and close: the hammer comes across onto the head of the chisel
TAPPING = [{'g': [-3.0, 4.6, 2.6], 'd': [0.5, 0.3, 0.81]}, {'g': [-2.8, 6.4, 1.8], 'd': [0.1, 0.9, 0.42]}, {'g': [-2.5, 8.8, 0.8], 'd': [-0.1, 0.92, -0.38]},
           {'g': [-3.0, 6.4, 2.6], 'd': [0.5, 0.6, 0.62]}, {'g': [-3.4, 3.8, 2.8], 'd': [0.75, -0.3, 0.59]}]


def hammering(t):
    return blow(t, HAMMERING, lean=(0.22, 0.1, 0.22, 0.36), drop=(-0.7, -0.4, -0.7, -1.2), fwd=(0.1, -0.1, 0.1, 0.3), twist=(-0.08, -0.34, -0.16, 0.14))


def tapping(t):
    return blow(t, TAPPING, lean=(0.15, 0.08, 0.15, 0.24), drop=(-0.4, -0.3, -0.4, -0.7), fwd=(0.1, 0, 0.1, 0.2), twist=(-0.06, -0.3, -0.14, 0.1))


def swinging(t):
    pose = blow(t, SWINGING, lean=(0.2, -0.02, 0.2, 0.52), drop=(-0.8, -0.3, -0.8, -1.7), fwd=(0.2, -0.3, 0.2, 0.6), twist=(0, -0.12, -0.05, 0.05), head=0.26)
    return second_hand(pose, 1.6)


def hit_of(work, tool):
    """Where the working point of the tool is when the blow lands, and the solved body of that picture."""
    s = F.solve(work(0.5))
    o, R = swung(s)
    return working_point(o, R, tool), s, R


# ---------- the trades ----------
TRADES = {}
ORDER = ['carrier', 'builder', 'woodcutter', 'miner', 'farmer', 'fisher', 'smith', 'baker', 'soldier']


def trade(key_, **k):
    """noshade: the things of this trade that throw no shadow on the ground. The shadow of a thin tool is a line one
    pixel wide that comes and goes from one picture to the next, so only bodies, loads and what stands about throw one."""
    k.setdefault('noshade', ())
    k.setdefault('free', lambda ctx: {})
    k.setdefault('place', lambda s, clip, f, n: {})
    TRADES[key_] = k


# carrier: the crate is the rig's own (a bone of the skeleton)
trade('carrier', name='Carrier', note='soft cream cap, ochre tunic, a crate carried in both arms', frames={'idle': 4, 'walk': 8, 'work': 12}, pace=2.6,
      idle=lambda t: F.idle(t, True), walk=F.carrying, work=F.working,
      who=dict(skin='skin1', hair='hairBrown', tunic='ochre', cuff='cream', legs='trousers', boot='boot', belt='darkLeather', buckle='steel', hat='softcap', hatmat='cap'))


# The same carrier's kit on other people with other goods. A load is made about its own middle (x runs across the body)
# and rides where the crate does; grasp = how far apart the hands hold it.
def big_basket(fill): return [K([0, -1.7, 0], [0, 0.5, 0], 2.4, 3.2, 'wicker', seg=20), E([0, 0.5, 0], [3.0, 0.26, 3.0], 'wickerIn', seg=20)] + fill
def lying(y, z, r, x0, x1, mat, end): return [C([x0, y, z], [x1, y, z], r, mat, seg=12), E([x0, y, z], [0.12, r * 0.92, r * 0.92], end, seg=10), E([x1, y, z], [0.12, r * 0.92, r * 0.92], end, seg=10)]


LOADS = {
    'sack': (3.2, lambda: [E([0, -0.2, 0], [3.3, 2.5, 2.5], 'burlap'), E([0, 2.1, 0], [1.2, 0.5, 1.2], 'rope', seg=12), E([0, 2.8, 0], [1.0, 0.8, 1.0], 'burlap', seg=12)]),
    'logs': (3.0, lambda: sum((lying(y, z, 1.3, -4.9 + i * 0.3, 4.9 - (i % 2) * 0.4, 'bark', 'wood') for i, (y, z) in enumerate([(-0.9, -1.0), (-0.9, 1.5), (1.3, 0.2)])), [])),
    'planks': (3.0, lambda: [X([(i - 1) * 0.3, -1.3 + i * 0.95, 0.2], [5.3, 0.4, 1.9], 'wood' if i != 1 else 'wood-1') for i in range(3)]),
    'stone': (3.0, lambda: [X([0, -0.3, 0], [2.8, 1.9, 2.0], 'stone'), E([0.6, 1.9, -0.2], [1.5, 0.7, 1.3], 'stone-1', seg=10)]),
    'ore': (3.4, lambda: big_basket([E([-1.4, 1.0, 0.3], [1.9, 1.5, 1.8], 'darkStone', seg=10), E([1.5, 1.1, -0.3], [1.8, 1.5, 1.7], 'darkStone', seg=10), E([0.1, 2.1, 0.2], [1.6, 1.2, 1.5], 'ore', seg=10),
                                     E([-2.0, 1.9, -0.6], [0.7, 0.6, 0.7], 'ore', seg=8), E([1.9, 2.1, 0.8], [0.6, 0.5, 0.6], 'ore', seg=8)])),
    'wheat': (2.7, lambda: [K([-4.4, -0.4, 0], [1.2, -0.4, 0], 1.3, 1.8, 'straw', seg=14), E([-1.6, -0.4, 0], [0.5, 1.95, 1.95], 'red', seg=14), E([3.0, -0.2, 0], [2.3, 2.2, 2.3], 'wheat', seg=14),
                            E([-4.4, -0.4, 0], [0.14, 1.25, 1.25], 'straw-1', seg=10)]),
    'bread': (3.4, lambda: big_basket([E(c, [1.5, 0.95, 1.5], 'bread', seg=14) for c in ([-1.4, 1.0, 0.4], [1.4, 1.0, -0.3], [0, 1.9, 0.3])])),
    'fish': (3.4, lambda: big_basket([E([x, 1.2 + (i % 2) * 0.4, 0.2], [0.8, 0.9, 2.3], 'fish' if i != 1 else 'fish-1', seg=12) for i, x in enumerate([-1.7, 0, 1.7])])),
    'amphora': (2.6, lambda: [E([0, -0.4, 0], [2.5, 2.9, 2.5], 'clay'), K([0, 2.0, 0], [0, 3.5, 0], 0.95, 0.95, 'clay'), E([0, 3.7, 0], [1.4, 0.5, 1.4], 'clay+1', seg=14),
                              C([-1.6, 1.6, 0], [-1.2, 3.3, 0], 0.38, 'clay-1', seg=8), C([1.6, 1.6, 0], [1.2, 3.3, 0], 0.38, 'clay-1', seg=8)]),
    'grapes': (3.4, lambda: big_basket([E([0, 1.0, 0], [2.8, 1.5, 2.8], 'grape', seg=14), E([-1.1, 2.0, 0.4], [1.5, 1.1, 1.5], 'grape+1', seg=10), E([1.2, 1.9, -0.3], [1.4, 1.0, 1.4], 'grape-1', seg=10),
                                        E([0.2, 2.7, 0.2], [1.0, 0.5, 1.1], 'leaf', seg=10)])),
    'cloth': (3.0, lambda: sum((lying(y, z, 1.25, -4.3 + i * 0.3, 4.3 - (i % 2) * 0.5, m, m + '-1') for i, (y, z, m) in enumerate([(-0.9, -1.0, 'blue'), (-0.9, 1.5, 'cream'), (1.3, 0.2, 'red')])), [])),
}
CARRIER_KIT = dict(who=dict(skin='skin1', hair='hairBrown', tunic='ochre', cuff='cream', legs='trousers', boot='boot', belt='darkLeather', buckle='steel', hat='softcap', hatmat='cap'))
CARRIERS = [
    dict(id='crates', body='Jack', load='crate', label='crates', who={}),
    dict(id='planks', body='Jill', load='planks', label='planks', who=dict(skin='skin3', hair='hairDark')),
    dict(id='logs', body='Jack', load='logs', label='logs', who=dict(skin='skin1', hair='hairBlond', beard='full')),
    dict(id='wheat', body='Jill', load='wheat', label='wheat', who=dict(skin='skin2', hair='hairAuburn', hat=None)),
    dict(id='stone', body='Jack', load='stone', label='stone', who=dict(skin='skin3', hair='hairBlack', beard='full')),
    dict(id='bread', body='Jill', load='bread', label='bread', who=dict(skin='skin1', hair='hairBlond', style='long', hat=None)),
    dict(id='ore', body='Jack', load='ore', label='ore', who=dict(skin='skin4', hair='hairBlack', hat=None)),
    dict(id='fish', body='Jill', load='fish', label='fish', who=dict(skin='skin4', hair='hairBlack', style='braid', hat=None)),
    dict(id='wine', body='Jack', load='amphora', label='wine', who=dict(skin='skin2', hair='hairBlack', beard='big')),
    dict(id='grapes', body='Jill', load='grapes', label='grapes', who=dict(skin='skin2', hair='hairGrey')),
    dict(id='sacks', body='Jack', load='sack', label='sacks', who=dict(skin='skin1', hair='hairGrey', bald=True, beard='full', hat=None)),
    dict(id='cloth', body='Jill', load='cloth', label='cloth', who=dict(skin='skin1', hair='hairGinger', style='braid')),
]


def carrier_with(v):
    """→ the carrier's trade for one of CARRIERS: the same walk, the hands as far apart as these goods need."""
    if v['load'] == 'crate':
        return dict(TRADES['carrier'], who=dict(CARRIER_KIT['who'], **v['who']))
    grasp, solids = LOADS[v['load']]

    def hold(pose):
        y, z = F.HELD[1] - 0.9, F.HELD[2]
        pose.update({'armL': {'reach': [grasp, y, z], 'space': 'chest', 'pole': [0.9, -0.3, -0.5], 'stretch': F.FIT['stretch']},
                     'armR': {'reach': [-grasp, y, z], 'space': 'chest', 'pole': [-0.9, -0.3, -0.5], 'stretch': F.FIT['stretch']}})
        return pose
    return dict(name='Carrier', note=v['label'], frames={'idle': 4, 'walk': 8}, pace=2.6, who=dict(CARRIER_KIT['who'], **v['who']), noshade=(),
                idle=lambda t: hold(rest(t)), walk=lambda t: hold(F.walk(t, lean=F.FIT['carryLean'])),
                free=lambda ctx: {'load': solids()}, place=lambda s, clip, f, n: {'load': (s['at'](F.HELD), s['Rs'])})


def cycle_of(T):
    """How far one round of a trade's walk carries the body, read off the foot while it is planted (figure units)."""
    z = lambda t: T['walk'](t)['footL'][2]
    return round(10 * (z(0.15) - z(0.25)), 3)


# builder: hammer in the right hand, chisel in the left; at work a stone block on trestles
def builder_work(t):
    pose = tapping(t)
    pose['armL'] = {'reach': BUILDER['hand'], 'pole': [0.9, -0.3, -0.5]}
    return pose


BUILDER = {}
CHISEL_LIES = unit([-0.25, 0.62, -0.74])           # from its point on the stone up and back to its head


def builder_setup():
    head, s, R = hit_of(tapping, HAMMER)
    BUILDER.update(head=head, point=sub(head, mul(CHISEL_LIES, 2.6)), hand=sub(head, mul(CHISEL_LIES, 0.7)))


def builder_free(ctx):
    builder_setup()
    p = BUILDER['point']
    c = [p[0] - 0.3, p[1] - 1.7, p[2] + 1.1]
    return {'hammer': hammer(), 'chisel': chisel(),
            'block': [X(c, [3.0, 1.7, 1.9], 'stone'), X([c[0] - 2.0, (c[1] - 1.7) / 2, c[2]], [0.45, (c[1] - 1.7) / 2, 1.6], 'darkWood'), X([c[0] + 2.0, (c[1] - 1.7) / 2, c[2]], [0.45, (c[1] - 1.7) / 2, 1.6], 'darkWood')]}


def builder_place(s, clip, f, n):
    if clip == 'work':
        return {'hammer': swung(s), 'chisel': (BUILDER['hand'], frame(CHISEL_LIES, [1, 0, 0])), 'block': ([0, 0, 0], I3)}
    return {'hammer': carried(s, HAMMER['grip'], [0, -0.3, 0.95], [0, -1, 0]), 'chisel': carried(s, 0, [0, 0.25, -0.97], hand='armL')}


trade('builder', name='Builder', note='blue kerchief, full beard, shirt sleeves, hammer and chisel', frames={'idle': 4, 'walk': 8, 'work': 8}, pace=1.0,
      idle=lambda t: rest(t, dict(F.stand(), armR=dict(HANG), armL=dict(HANG))), noshade=('hammer', 'chisel'),
      walk=lambda t: dict(F.walk(t), armR=tool_arm(t)), work=builder_work, free=builder_free, place=builder_place,
      who=dict(skin='skin2', hair='hairBrown', beard='big', tunic='hoodBlue', sleeve='shirt', long=True, legs='trousers', boot='boot', belt='leather', hat='kerchief', hatmat='hoodBlue', pouch='leather'))


# woodcutter and miner: a long tool swung with both hands
def axe_rest(): return {'reach': [-3.3, -0.9, 1.0], 'space': 'chest', 'pole': [-0.9, 0.2, -0.6]}
AXE_FOOT = [-3.9, 0.9, 2.3]


def long_tool_place(tool, prop):
    def place(s, clip, f, n):
        if clip == 'work':
            return {'tool': swung(s), prop: ([0, 0, 0], I3)}
        if clip == 'idle':
            return {'tool': propped(s, tool, AXE_FOOT)}
        return {'tool': carried(s, tool['grip'], [0, 0.16, 0.99], [0, -1, 0])}
    return place


def woodcutter_free(ctx):
    p, s, R = hit_of(swinging, AXE)
    top = p[1]
    return {'tool': axe(), 'stump': [K([p[0], 0, p[2]], [p[0], top - 2.4, p[2]], 2.3, 2.1, 'bark', seg=18), E([p[0], top - 2.4, p[2]], [2.05, 0.14, 2.05], 'wood'),
                                     K([p[0], top - 2.4, p[2]], [p[0], top - 0.05, p[2]], 0.95, 0.95, 'bark'), E([p[0], top - 0.05, p[2]], [0.9, 0.1, 0.9], 'wood'),
                                     K([p[0] + 3.6, 0.7, p[2] - 1.6], [p[0] + 4.4, 0.7, p[2] + 1.2], 0.7, 0.7, 'wood'), K([p[0] - 3.4, 0.7, p[2] + 0.2], [p[0] - 4.6, 0.7, p[2] + 2.6], 0.7, 0.7, 'bark')]}


def miner_free(ctx):
    p, s, R = hit_of(swinging, PICK)
    c = [p[0] + 0.3, 0, p[2] + 2.6]
    return {'tool': pick(), 'rock': [E([c[0], p[1] * 0.55, c[2]], [3.6, p[1] * 0.75, 2.9], 'darkStone', seg=14), E([c[0] - 2.6, 1.2, c[2] - 1.4], [2.0, 1.6, 1.7], 'stone', seg=10),
                                     E([c[0] + 2.9, 1.0, c[2] - 0.6], [1.7, 1.3, 1.5], 'darkStone', seg=10), E([c[0] + 0.9, p[1] * 0.9, c[2] - 2.2], [0.9, 0.7, 0.6], 'ore', seg=8),
                                     E([c[0] - 1.3, p[1] * 0.5, c[2] - 2.5], [0.8, 0.9, 0.6], 'ore', seg=8), E([p[0] - 2.2, 0.5, p[2] - 2.6], [0.8, 0.55, 0.7], 'ore', seg=8)]}


LONG_WALK = lambda t: dict(F.walk(t), armR=tool_arm(t, 0.14, 0.7))
trade('woodcutter', name='Woodcutter', note='olive cap, red beard, green tunic, felling axe', frames={'idle': 4, 'walk': 8, 'work': 8}, pace=1.1,
      idle=lambda t: rest(t, dict(F.stand(), armR=axe_rest())), walk=LONG_WALK, work=swinging, free=woodcutter_free, place=long_tool_place(AXE, 'stump'), noshade=('tool',),
      who=dict(skin='skin1', hair='hairGinger', beard='full', tunic='olive', cuff='cream', legs='brownTrousers', boot='boot', belt='leather', buckle='gold', hat='cap', hatmat='oliveCap'))
trade('miner', name='Miner', note='leather cap with a lamp, pickaxe, ore pouch', frames={'idle': 4, 'walk': 8, 'work': 8}, pace=1.1,
      idle=lambda t: rest(t, dict(F.stand(), armR=axe_rest())), walk=LONG_WALK, work=swinging, free=miner_free, place=long_tool_place(PICK, 'rock'), noshade=('tool',),
      who=dict(skin='skin2', hair='hairBlack', tunic='drab', bracer='darkLeather', legs='darkTrousers', boot='boot', belt='darkLeather', buckle='bronze', hat='lampcap', hatmat='leather', pouch='burlap'))


# farmer: sickle in the right hand, a sheaf in the left arm; at work the sickle sweeps through standing wheat
CRADLE = {'reach': [2.5, 2.9, 2.6], 'space': 'chest', 'pole': [0.9, -0.5, -0.4]}
SICKLE_ARM = {'sw': 0.1, 'ab': 0.2, 'el': 0.9, 'turn': 0.05}
FARMER = {}


def farmer_work(t):
    g = key(t, [[0, [-3.6, 1.3, 2.6]], [0.2, [-3.9, 1.5, 2.3]], [0.5, [-0.3, 0.7, 4.4]], [0.6, [-0.3, 0.7, 4.4]]])
    turn = key(t, [[0, -0.22], [0.2, -0.3], [0.5, 0.24], [0.6, 0.24]])
    return {'tool': {'d': unit(key(t, [[0, [-0.3, -0.45, 0.84]], [0.2, [-0.45, -0.4, 0.8]], [0.5, [0.5, -0.5, 0.7]], [0.6, [0.5, -0.5, 0.7]]])), 'hint': [1, 0.2, 0]},
            'armR': {'reach': g, 'space': 'chest', 'pole': [-0.9, -0.2, -0.7]}, 'armL': {'reach': FARMER.get('hand') or [1.4, 1.2, 4.6], 'space': None if FARMER.get('hand') else 'chest', 'pole': [0.9, 0.2, -0.5]},
            'lean': 0.62, 'twist': turn, 'hipTwist': turn * 0.3, 'root': [key(t, [[0, -0.3], [0.2, -0.4], [0.5, 0.3], [0.6, 0.3]]), -1.9, -0.5], 'head': [0.36, 0, 0], 'footL': FRONT, 'footR': BACK}


def wheat(c, n, top):
    out = []
    for i in range(n):
        a, r = i * 2.4, (0.4 + (i % 3) * 0.22 if i else 0)
        x, z, fan = c[0] + math.cos(a) * r, c[1] + math.sin(a) * r * 0.8, (1.1 if i else 0)
        tip = [x + math.cos(a) * fan, top - (i % 3) * 0.7, z + math.sin(a) * fan * 0.7]
        out.append(C([x, 0, z], tip, 0.24, 'stalk', seg=8))
        out.append(E(add(tip, [0, 0.5, 0]), [0.5, 1.2, 0.5], 'wheat', seg=10))
    return out


def farmer_free(ctx):
    FARMER.clear()
    s = F.solve(farmer_work(0.5))
    h = s['armL']['hand']
    FARMER['hand'] = h
    lying = frame([0.92, 0.08, -0.38], [0, 1, 0])
    pile = [dict(p, c=add([h[0] + 5.6, 0.9, h[2] - 3.4], mv(lying, p['c'])), m=lying) if p['t'] == 'ell' else dict(p, a=add([h[0] + 5.6, 0.9, h[2] - 3.4], mv(lying, p['a'])), b=add([h[0] + 5.6, 0.9, h[2] - 3.4], mv(lying, p['b']))) for p in sheaf()]
    return {'sickle': sickle(), 'sheaf': sheaf(), 'wheat': wheat([h[0], h[2]], 6, h[1] + 1.6) + wheat([h[0] + 2.6, h[2] - 1.6], 5, h[1] + 1.2) + wheat([h[0] - 2.4, h[2] + 0.6], 5, h[1] + 1.4) + pile}


def farmer_place(s, clip, f, n):
    if clip == 'work':
        return {'sickle': swung(s), 'wheat': ([0, 0, 0], I3)}
    o, R = carried(s, 0.2, [-0.25, 0.75, 0.6], [-0.6, 0, 0.8])
    return {'sickle': (o, R), 'sheaf': (add(s['armL']['hand'], mv(s['Rs'], [0.1, 0.5, 0.1])), frame(mv(s['Rs'], [0.3, 0.92, 0.2]), mv(s['Rs'], [0, 0, 1])))}


trade('farmer', name='Farmer', note='straw hat, linen apron, sickle and sheaf', frames={'idle': 4, 'walk': 8, 'work': 10}, pace=1.5,
      idle=lambda t: rest(t, dict(F.stand(), armL=dict(CRADLE), armR=dict(SICKLE_ARM))), noshade=('sickle',),
      walk=lambda t: dict(F.walk(t, stride=3.0, swing=0.6), armL=dict(CRADLE), armR=dict(SICKLE_ARM, sw=0.1 + 0.1 * math.cos(t * TAU))), work=farmer_work, free=farmer_free, place=farmer_place,
      who=dict(skin='skin1', hair='hairBrown', tunic='terracotta', sleeve='cream', long=True, apron='linen', legs='trousers', boot='boot', belt='terracotta', hat='straw'))


# fisher: waits for the float to dip, strikes, swings the fish in, drops it in the creel, casts again
STAFF = {'reach': [-3.3, 3.4, 1.8], 'space': 'chest', 'pole': [-0.9, -0.4, -0.5]}
ROD_FOOT = [-3.7, 0.3, 2.6]
CREEL_AT = [3.1, 0.1, 0.5]                                  # on the left hip, in the frame of the pelvis
CAST = dict(wait={'g': [-0.6, 1.6, 3.4], 'd': [0.05, 0.6, 0.8]}, up={'g': [-0.8, 3.6, 3.0], 'd': [0, 0.97, 0.24]}, back={'g': [-2.8, 8.6, 0.2], 'd': [-0.25, 0.75, -0.6]}, fwd={'g': [-1.0, 3.6, 4.2], 'd': [0.05, 0.42, 0.9]})
FISHER = {}


def fisher_pose(t, left=True):
    N = 16
    at = lambda keys: key(t, [[f / N, v] for f, v in keys])
    path = lambda k: at([[0, CAST['wait'][k]], [5, CAST['wait'][k]], [6, CAST['up'][k]], [8, CAST['up'][k]], [10, CAST['up'][k]], [11, CAST['wait'][k]], [12, CAST['back'][k]], [13, CAST['fwd'][k]], [14, CAST['wait'][k]]])
    pose = {'tool': {'d': unit(path('d'))}, 'armR': {'reach': path('g'), 'space': 'chest', 'pole': [-0.9, -0.2, -0.7]},
            'lean': at([[0, 0.05], [5, 0.05], [6, -0.1], [8, -0.05], [11, 0.02], [12, -0.08], [13, 0.18], [14, 0.05]]),
            'twist': at([[0, 0], [8, 0], [9, 0.2], [10, 0.2], [11, 0], [12, -0.25], [13, 0.12], [14, 0]]),
            'head': [at([[0, 0.1], [5, 0.1], [6, -0.13], [8, 0], [9, 0.39], [10, 0.39], [11, 0.1]]), at([[0, 0], [8, 0], [9, 0.52], [10, 0.52], [11, 0], [15, 0]]), 0],
            'root': [0, at([[0, -0.3], [5, -0.3], [6, -0.6], [8, -0.3], [12, -0.3], [13, -0.8], [14, -0.3]]), 0], 'footL': FRONT, 'footR': BACK}
    if not left:
        return pose
    s = F.solve(dict(pose))
    d = mv(s['Rs'], pose['tool']['d'])
    butt = add(s['armR']['hand'], mul(d, -1.5))
    grab, creel = s['at']([2.0, 2.2, 4.0]), add(add(s['hips'], mv(s['Rp'], CREEL_AT)), [0, 1.9, 0.4])
    fno = F.jsround(t * N) % N
    hand = at([[0, butt], [7, butt], [8, grab], [9, creel], [10, creel], [11, butt], [15, butt]])
    pose['armL'] = {'reach': hand if 7 <= fno <= 10 else butt, 'pole': [0.9, -0.4, -0.5]}
    pose['fishing'] = dict(grab=grab, creel=creel)
    return pose


def fisher_free(ctx):
    FISHER.clear()
    s = F.solve(fisher_pose(0, False))
    tip = add(s['armR']['hand'], mul(mv(s['Rs'], unit(CAST['wait']['d'])), ROD))
    w = FISHER['water'] = [1.0, 0.4, tip[2] + 1.5]
    return {'rod': rod(), 'creel': [K([0, -1.3, 0], [0, 0.7, 0], 1.0, 1.3, 'wicker'), E([0, 0.75, 0], [1.35, 0.4, 1.35], 'wickerIn')], 'fish': fish(), 'catch': fish(),
            'water': [E([w[0], 0.05, w[2]], [5.4, 0.1, 3.4], 'water', seg=24), E([w[0], 0.08, w[2]], [3.0, 0.1, 1.9], 'water+1', seg=20)], 'float': [E([0, 0, 0], [0.45, 0.45, 0.45], 'red', seg=10)],
            'line': [C([0, 0, 0], [0, 1, 0], 0.3, 'linen', seg=6)]}


def fisher_place(s, clip, f, n):
    creel = (add(s['hips'], mv(s['Rp'], CREEL_AT)), s['Rp'])
    if clip != 'work':
        o, R = planted(s, ROD_FOOT, 1.6) if clip == 'idle' else carried(s, 4.5, [-0.3, 0.9, 0.3], [0, 0, 1])
        return {'rod': (o, R), 'creel': creel, 'fish': (add(s['armL']['hand'], [0.1, -1.9, 0.2]), I3)}
    o, R = swung(s)
    tip = add(o, mul(mv(R, [0, 1, 0]), ROD))
    W, fs = FISHER['water'], s['pose']['fishing']
    t = f / n
    hang = add(tip, [0, -5.5, 0])
    far = W[2]
    end = key(t, [[k / n, v] for k, v in [[0, W], [5, add(W, [0, -0.5, 0])], [6, [1.0, 6.0, far * 0.62]], [7, [1.2, 11.0, far * 0.38]], [8, add(fs['grab'], [0, 1.0, 0])], [9, add(fs['creel'], [0, 1.0, 0])], [10, hang], [11, hang],
                                           [12, [-5.0, tip[1] - 3.0, -6.0]], [13, [-1.0, 15.0, far * 0.6]], [14, W]]])
    bite, hooked, in_hand = f == 5, 6 <= f <= 8, f in (8, 9)
    out = {'rod': (o, R), 'creel': creel, 'water': ([0, 0, 0], I3)}
    to = hang if f in (9, 10) else end
    v = sub(to, tip)
    out['line'] = (tip, frame(unit(v), [0, 0, 1] if abs(unit(v)[2]) < 0.9 else [1, 0, 0]), [1, length(v), 1])
    if not bite and not hooked and not in_hand:
        out['float'] = (add(to, [0, -PX if f in (2, 3) else 0, 0]), I3)
    if hooked:
        out['catch'] = (add(end, [0, -1.7, 0]), I3)
    if f == 9:
        out['catch'] = (add(fs['creel'], [0, -0.2, 0]), I3)
    return out


trade('fisher', name='Fisher', note='knitted red cap, bare feet, rod and creel', frames={'idle': 4, 'walk': 8, 'work': 16}, pace=4.4,
      idle=lambda t: rest(t, dict(F.stand(), armR=dict(STAFF))), walk=lambda t: dict(F.walk(t, swing=0.8), armR={'sw': 0.12 * math.cos(t * TAU) + 0.25, 'ab': 0.3, 'turn': 0.1, 'el': 1.2}),
      work=fisher_pose, free=fisher_free, place=fisher_place, noshade=('rod', 'line', 'float', 'fish', 'catch'),
      who=dict(skin='skin3', hair='hairBlack', tunic='blue', trim='white', legs=None, boot=None, belt='rope', hat='knit', hatmat='red'))


# smith: hammer and tongs; at work a glowing bar on the anvil
TONGS_ARM = {'reach': [2.3, 2.3, 3.6], 'space': 'chest', 'pole': [0.9, -0.5, -0.4]}
SMITH = {}


def smith_work(t):
    pose = hammering(t)
    pose['armL'] = {'reach': SMITH['hand'], 'pole': [0.9, -0.2, -0.6]} if SMITH else dict(TONGS_ARM)
    return pose


def smith_free(ctx):
    SMITH.clear()
    p, s, R = hit_of(hammering, HAMMER)
    SMITH.update(bar=p, hand=add(p, [1.5, 1.5, -3.2]))
    y, z, x = p[1] - 0.3, p[2] + 0.2, p[0] - 0.3
    return {'hammer': hammer('iron'), 'tongs': tongs(), 'bar': hot_bar(),
            'anvil': [K([x, 0, z], [x, y - 2.6, z], 1.9, 1.9, 'bark', seg=16), E([x, y - 2.6, z], [1.85, 0.1, 1.85], 'wood', seg=16), X([x, y - 2.1, z], [1.1, 0.5, 0.9], 'iron'), X([x, y - 1.3, z], [0.7, 0.4, 0.6], 'iron'),
                      X([x, y - 0.45, z], [1.9, 0.45, 1.0], 'iron'), K([x + 1.8, y - 0.4, z], [x + 3.5, y - 0.2, z], 0.5, 0.14, 'iron')]}


def smith_place(s, clip, f, n):
    if clip == 'work':
        aim = unit(sub(SMITH['bar'], s['armL']['hand']))
        return {'hammer': swung(s), 'tongs': (s['armL']['hand'], frame(aim, [0, 1, 0])), 'bar': (add(SMITH['bar'], [0.3, 0, -0.1]), frame([0, 1, 0], aim)), 'anvil': ([0, 0, 0], I3)}
    aim = mv(s['Rs'], unit([0.1, -0.2, 0.97]))
    R = frame(aim, mv(s['Rs'], [0, 1, 0]))
    return {'hammer': carried(s, HAMMER['grip'], [0, -0.3, 0.95], [0, -1, 0]), 'tongs': (s['armL']['hand'], R), 'bar': (add(s['armL']['hand'], mul(aim, 4.2)), frame(mv(s['Rs'], [0, 1, 0]), aim))}


trade('smith', name='Smith', note='black beard, leather apron, hammer and tongs', frames={'idle': 4, 'walk': 8, 'work': 8}, pace=0.95,
      idle=lambda t: rest(t, dict(F.stand(), armL=dict(TONGS_ARM), armR=dict(HANG))), walk=lambda t: dict(F.walk(t, swing=0.85), armL=dict(TONGS_ARM), armR=tool_arm(t)),
      work=smith_work, free=smith_free, place=smith_place, noshade=('hammer', 'tongs', 'bar'),
      who=dict(skin='skin3', hair='hairBlack', bald=True, beard='big', tunic='felt', sleeve=None, apron='apron', bib='apron', legs='darkTrousers', boot='boot', belt='leather'))


# baker: a basket of loaves in both arms; at work kneads dough on a table
def tray(): return {'armL': {'reach': [2.5, 2.3, 4.0], 'space': 'chest', 'pole': [0.9, -0.3, -0.5]}, 'armR': {'reach': [-2.5, 2.3, 4.0], 'space': 'chest', 'pole': [-0.9, -0.3, -0.5]}}
BAKER = {}


def baker_work(t):
    push = key(t, [[0, 0], [0.4, 1], [0.5, 1], [0.9, 0]])
    hand = lambda side: [side * (0.9 + 0.2 * push), 1.9 - 0.7 * push, 3.6 + 1.1 * push]
    return {'lean': 0.2 + 0.2 * push, 'root': [0, -0.4 - 0.4 * push, 0.4 * push], 'head': [0.26, 0, 0], 'knead': push, 'footL': [1.7, 0, 0.3, 0.2], 'footR': on_toes([-1.7, 0, -0.6, -0.2], 0.3 * push),
            'armL': {'reach': hand(1), 'space': 'chest', 'pole': [0.9, -0.2, -0.6]}, 'armR': {'reach': hand(-1), 'space': 'chest', 'pole': [-0.9, -0.2, -0.6]}}


def baker_free(ctx):
    BAKER.clear()
    s = F.solve(baker_work(0.45))
    h = mix(s['armL']['hand'], s['armR']['hand'], 0.5)
    top = h[1] - 0.9
    z = h[2] + 1.6
    BAKER.update(top=top, dough=[h[0], top, h[2] + 0.2])
    legs = [X([sx * 4.2, (top - 0.4) / 2, z + sz * 2.1], [0.34, (top - 0.4) / 2, 0.34], 'darkWood') for sx in (-1, 1) for sz in (-1, 1)]
    return {'basket': bread(), 'dough': [E([0, 0, 0], [1, 1, 1], 'dough', seg=16)],
            'table': [X([0, top - 0.2, z], [5.0, 0.22, 2.7], 'wood')] + legs + [loaf([-3.3, top + 0.7, z + 1.2]), loaf([3.4, top + 0.7, z + 1.0])]}


def baker_place(s, clip, f, n):
    if clip != 'work':
        return {'basket': (s['at']([0, 2.4, 4.3]), s['Rs'])}
    push = s['pose']['knead']
    r = [1.9 + 0.5 * push, 0.85 - 0.3 * push, 1.6 + 0.4 * push]
    return {'table': ([0, 0, 0], I3), 'dough': (add(BAKER['dough'], [0, r[1], 0.5 * push]), I3, r)}


trade('baker', name='Baker', note='white cap and apron, a basket of loaves', frames={'idle': 4, 'walk': 8, 'work': 10}, pace=1.5,
      idle=lambda t: rest(t, dict(F.stand(), **tray())), walk=lambda t: dict(F.walk(t, stride=3.0, swing=0.5, lean=0.03), **tray()), work=baker_work, free=baker_free, place=baker_place,
      who=dict(skin='skin1', hair='hairBrown', tunic='brownCloth', cuff='cream', apron='white', bib='white', legs='trousers', boot='boot', belt='white', hat='toque', hatmat='white'))


# soldier: shield and javelin; drill at a training post
SHIELD_ARM = {'reach': [2.7, 0.9, 2.4], 'space': 'chest', 'pole': [0.9, -0.4, -0.5]}
PILUM_ARM = {'reach': [-3.2, 3.6, 1.6], 'space': 'chest', 'pole': [-0.9, -0.4, -0.5]}
PILUM_FOOT = [-3.6, 0.3, 2.4]
SOLDIER = {}


def soldier_work(t):
    at = lambda a, b, c, d: key(t, [[0, a], [0.3, b], [0.4, c], [0.5, d], [0.6, d]])
    guard, drawn, thrust = [-3.0, 7.4, 0.8], [-3.4, 7.6, -2.0], [-1.5, 5.3, 6.2]
    return {'tool': {'d': unit(at([0.1, 0.03, 0.99], [0.14, 0.07, 0.98], [0.1, 0.0, 0.99], [0.02, -0.06, 1]))}, 'armR': {'reach': at(guard, drawn, mix(drawn, thrust, 0.4), thrust), 'space': 'chest', 'pole': [-0.9, -0.3, -0.5]},
            'armL': {'reach': [2.6, 1.6, 3.2], 'space': 'chest', 'pole': [0.9, -0.4, -0.5]}, 'shield': 0.3,
            'lean': at(0.05, -0.05, 0.05, 0.26), 'twist': at(-0.2, -0.5, -0.2, 0.36), 'hipTwist': at(-0.1, -0.2, -0.1, 0.12),
            'root': [0, at(-0.7, -0.6, -0.8, -1.3), at(0, -0.6, 0, 1.2)], 'head': [0, 0, 0], 'footL': [1.9, 0, 2.6, 0.1], 'footR': on_toes([-1.9, 0, -2.0, -0.6], at(0, 0, 0.2, 0.45))}


def soldier_free(ctx):
    s = F.solve(soldier_work(0.5))
    o, R = swung(s)
    p = add(o, mul(mv(R, [0, 1, 0]), PILUM['tip'] + 1.2))
    return {'shield': shield(), 'pilum': pilum(), 'sword': [X([0, -1.6, 0], [0.34, 2.2, 0.5], 'darkLeather'), X([0, 0.9, 0], [0.7, 0.16, 0.6], 'bronze'), C([0, 1.0, 0], [0, 2.0, 0], 0.26, 'darkWood'), E([0, 2.2, 0], [0.4, 0.4, 0.4], 'bronze', seg=10)],
            'post': [C([p[0], 0, p[2] + 1.4], [p[0], p[1] + 3.0, p[2] + 1.4], 0.7, 'darkWood'), E([p[0], p[1], p[2] + 1.4], [1.6, 2.6, 1.6], 'straw', seg=14), X([p[0], p[1] - 3.2, p[2] + 1.4], [2.6, 0.4, 0.4], 'darkWood')]}


def soldier_place(s, clip, f, n):
    turn = s['pose'].get('shield', 0.45)
    R = mm(s['Rs'], ry(turn))
    out = {'shield': (add(s['armL']['hand'], mv(R, [-0.2, 1.3, 0.75])), R), 'sword': (add(s['hips'], mv(s['Rp'], [-2.6, 0.3, 0.4])), mm(s['Rp'], mm(rz(0.12), rx(-0.25))))}
    if clip == 'work':
        out['pilum'] = swung(s)
        out['post'] = ([0, 0, 0], I3)
    elif clip == 'idle':
        out['pilum'] = planted(s, PILUM_FOOT, PILUM['butt'])
    else:
        out['pilum'] = carried(s, 1.5, [-0.25, 0.92, 0.3], [0, 0, 1])
    return out


trade('soldier', name='Legionary', note='banded armour, crested helmet, red shield, javelin', frames={'idle': 4, 'walk': 8, 'work': 10}, pace=1.4,
      idle=lambda t: rest(t, dict(F.stand(), armR=dict(PILUM_ARM), armL=dict(SHIELD_ARM))),
      walk=lambda t: dict(F.walk(t, swing=0.6), armL=dict(SHIELD_ARM), armR={'sw': 0.1 * math.cos(t * TAU) + 0.25, 'ab': 0.3, 'turn': 0.1, 'el': 1.2}),
      work=soldier_work, free=soldier_free, place=soldier_place, noshade=('pilum', 'sword'),
      who=dict(skin='skin2', hair='hairBrown', tunic='red', armour='steel', sleeve='red', legs=None, boot='sandal', shaft=0.3, belt='bronze', scarf='red', hat='helmet', pauldron='steel', strips=True, short=True))


# ---------- the body in clothes ----------
def dressed(trade_name, sex, who=None):
    """What this trade wears on this body: the man's kit, changed where a woman's differs, and then for one person (who)."""
    w = dict((TRADES.get(trade_name) or CARRIER_KIT)['who'])
    w['sex'] = sex
    if sex == 'f':
        w.pop('beard', None)
        w.pop('bald', None)
        w['style'] = w.pop('her', 'bun')              # 'her': how this one woman wears her hair
        if not w.get('short'):
            w['hem'] = 'long'
            w['legs'] = None
    w.update(who or {})
    return w


def painter(w, ctx):
    """→ what a face of the body's own skin is made of, from the part it belongs to (and how far along a limb it lies)."""
    b = ctx['b']
    skin, tunic = w['skin'], w['tunic']
    chest_top = b['hipY'] + b['torso'] * 0.86
    band = lambda y: (y - b['hipY']) * 1.15 % 1 < 0.26

    def stuff(region, t, c):
        if region in ('head', 'neck'):
            return skin
        if region in ('chest', 'belly', 'hips'):
            if w.get('armour') and region != 'hips':
                return w['armour'] + '-1' if band(c[1]) else w['armour']
            if w.get('bib') and c[2] > 0.2 and abs(c[0]) < b['shoulderW'] * 0.72 and c[1] < chest_top:
                return w['bib']
            mark = w.get('mark')
            if mark and region != 'hips':
                u, v = c[0] / b['shoulderW'], (c[1] - b['hipY'] - b['torso'] * 0.5) / (b['torso'] * 0.5)
                if mark[0] == 'sash' and abs(u - v) < 0.26:                     # from the left shoulder to the right hip
                    return mark[1]
                if mark[0] == 'cross' and (abs(u - v) < 0.2 or abs(u + v) < 0.2):
                    return mark[1]
                if mark[0] == 'front' and abs(u) < 0.17 and c[2] > 0:           # a band down the front
                    return mark[1]
            return tunic
        if region == 'upper':
            sleeve = w.get('sleeve', tunic)
            if sleeve is None:
                return skin
            return w['cuff'] if w.get('cuff') and not w.get('long') and t > 0.72 else sleeve
        if region == 'fore':
            if w.get('long'):
                return w['cuff'] if w.get('cuff') and t > 0.8 else w.get('sleeve', tunic)
            return w['bracer'] if w.get('bracer') and t > 0.35 else skin
        if region == 'hand':
            return skin
        if region == 'thigh':
            return w.get('legs') or skin
        if region == 'shin':
            return w['boot'] if w.get('boot') and t > 1 - w.get('shaft', 0.38) else (w.get('legs') or skin)
        if region == 'foot':
            return w.get('boot') or skin
        if region == 'sole':
            return w['boot'] + '-1' if w.get('boot') else skin
        return tunic
    return stuff


def rim(keys):
    """A line round the head (bearing from the face → how high), as a test: is a point of the unit ball below it?"""
    def below(x, y, z):
        az = abs(math.atan2(x, z))
        a = keys[0]
        v = keys[-1][1]
        for k in keys:
            if az <= k[0]:
                v = lerp(a[1], k[1], smooth((az - a[0]) / ((k[0] - a[0]) or 1)))
                break
            a = k
        return math.asin(clamp(y, -1, 1)) < v
    return below


HAIRLINE = {'short': [[0, 0.62], [0.7, 0.55], [1.05, 0.2], [1.5, -0.1], [2.0, -0.42], [3.15, -0.55]],
            'bun': [[0, 0.62], [0.7, 0.5], [1.05, 0.05], [1.5, -0.45], [2.0, -0.75], [3.15, -0.85]],
            'ring': [[0, 1.6], [0.9, 1.6], [1.3, 0.25], [1.7, -0.1], [2.1, -0.42], [3.15, -0.55]],
            'long': [[0, 0.62], [0.7, 0.5], [1.05, -0.1], [1.5, -0.9], [2.0, -1.2], [3.15, -1.3]]}
HAIRLINE['braid'] = HAIRLINE['bun']
HAIRLINE.update(pony=HAIRLINE['bun'], topknot=HAIRLINE['bun'], twin=HAIRLINE['bun'], bob=HAIRLINE['long'], curly=HAIRLINE['short'],
                crop=[[0, 0.8], [0.7, 0.72], [1.05, 0.42], [1.5, 0.12], [2.0, -0.25], [3.15, -0.4]],          # cut close, a high forehead
                mop=[[0, 0.46], [0.7, 0.4], [1.05, 0.1], [1.5, -0.25], [2.0, -0.55], [3.15, -0.7]])          # thick, down over the brow
CAPLINE = [[0, 0.5], [1.0, 0.42], [1.6, 0.2], [2.3, -0.05], [3.15, -0.2]]


def eyes(ctx):
    """Tall dark eyes, a piece of their own so that a blink can take them away for one picture."""
    c, (hx, hy, hz) = ctx['head']['c'], ctx['head']['r']
    return [E(add(c, [sx * 0.42 * hx, 0.02 * hy, hz * 0.88]), [0.3, 0.46, 0.24], 'eye', seg=8) for sx in (-1, 1)]


def head_gear(w, ctx):
    """Hair, beard and headgear, in the head's own space (its origin is the middle of the head, z is the face)."""
    c, r = ctx['head']['c'], ctx['head']['r']
    hx, hy, hz = r
    P = []
    at = lambda v: add(c, v)
    style = 'ring' if w.get('bald') else w.get('style', 'short')
    hair = w['hair']
    lift = {'crop': 0.07, 'mop': 0.42, 'curly': 0.3, 'bob': 0.24}.get(style, 0.16)
    if style != 'bald':
        P.append(E(at([0, 0.06 * hy, -0.06 * hz]), [hx + lift, hy + lift - 0.02, hz + lift], hair, hole=rim(HAIRLINE[style])))
    if style == 'curly':                           # a head of curls: knobs over the crown and round the back
        for a_, y_, r_ in [(0.5, 0.78, 0.6), (-0.5, 0.78, 0.6), (1.5, 0.7, 0.62), (-1.5, 0.7, 0.62), (2.6, 0.72, 0.62), (-2.6, 0.72, 0.62), (0, 1.02, 0.6),
                           (3.14, 0.2, 0.66), (2.1, 0.05, 0.6), (-2.1, 0.05, 0.6)]:
            P.append(E(at([math.sin(a_) * hx * 0.82, y_ * hy, math.cos(a_) * hz * 0.82 - 0.1]), [r_, r_, r_], hair, seg=8))
    if style == 'mop':
        P.append(E(at([0, 0.72 * hy, -0.1 * hz]), [hx + 0.5, 0.5 * hy, hz + 0.45], hair, seg=14))
    if style == 'topknot':
        P.append(E(at([0, hy + 0.42, -0.2 * hz]), [0.62, 0.6, 0.62], hair, seg=10))
    if style == 'pony':                            # tied high at the back, the tail falling free
        top, end = at([0, 0.35 * hy, -hz - 0.1]), at([0, -hy - 0.9, -hz - 0.95])
        P.append(E(top, [0.5, 0.42, 0.42], w.get('tie', 'red'), seg=8))
        P.append(T2(mix(top, end, 0.12), end, 0.62, 0.3, hair, seg=10))
    if style == 'twin':                            # two plaits, one over each shoulder
        for sx in (-1, 1):
            top, end = at([sx * 0.9 * hx, -0.45 * hy, -0.3 * hz]), at([sx * 1.02 * hx, -hy - 2.2, 0.35 * hz])
            P.append(T2(top, end, 0.5, 0.3, hair, seg=8))
            P.append(E(mix(top, end, 0.84), [0.42, 0.3, 0.42], w.get('tie', 'red'), seg=8))
    if style == 'bob':                             # cut at the chin, full at the sides
        P.append(E(at([0, -0.5 * hy, -0.32 * hz]), [1.16 * hx, 0.68 * hy, 0.86 * hz], hair, seg=14))
    if style == 'bun':
        P.append(E(at([0, 0.5 * hy, -hz - 0.25]), [0.8, 0.8, 0.75], hair, seg=12))
    if style == 'braid':                           # a plait down the back, tied at its end
        top, end = at([0, -0.2 * hy, -0.92 * hz]), at([0, -hy - 2.7, -hz - 0.55])
        P.append(T2(top, end, 0.6, 0.34, hair, seg=10))
        P.append(E(mix(top, end, 0.86), [0.5, 0.36, 0.5], w.get('tie', 'red'), seg=8))
    if style == 'long':                            # hair down to the shoulders
        P.append(E(at([0, -0.95 * hy, -0.6 * hz]), [0.98 * hx, 0.8 * hy, 0.62 * hz], hair, seg=14))
    for beard in (w.get('beard') or '').split('+'):          # several can be worn together: 'chops+moustache'
        if beard in ('full', 'big', 'stubble'):
            k = 1.0 if beard == 'big' else 0.8 if beard == 'full' else 0.7
            P.append(E(at([0, -0.66 * hy, 0.5 * hz]), [1.02 * hx * k, 0.56 * hy * k, 0.78 * hz * k], w.get('stubble', hair) if beard == 'stubble' else hair, seg=14))
        elif beard == 'long':                      # a full beard that hangs to the chest
            P.append(E(at([0, -0.66 * hy, 0.5 * hz]), [0.96 * hx, 0.56 * hy, 0.78 * hz], hair, seg=14))
            P.append(T2(at([0, -0.95 * hy, 0.62 * hz]), at([0, -hy - 1.35, 0.5 * hz]), 0.62, 0.3, hair, seg=10))
        elif beard == 'goatee':
            P.append(E(at([0, -0.84 * hy, 0.74 * hz]), [0.44 * hx, 0.36 * hy, 0.42 * hz], hair, seg=10))
        elif beard == 'moustache':
            P.append(E(at([0, -0.4 * hy, 0.93 * hz]), [0.56 * hx, 0.13 * hy, 0.26 * hz], hair, seg=10))
        elif beard == 'chops':                     # whiskers down the cheeks, the chin bare
            for sx in (-1, 1):
                P.append(E(at([sx * 0.86 * hx, -0.42 * hy, 0.3 * hz]), [0.26 * hx, 0.46 * hy, 0.46 * hz], hair, seg=10))
    hat, m = w.get('hat'), w.get('hatmat')
    fitted = lambda mat, lift, line=CAPLINE, **o: E(at([0, 0.06 * hy, -0.06 * hz]), [hx + lift, hy + lift, hz + lift], mat, hole=rim(line), **o)
    if hat == 'softcap':
        P.append(E(at([0, 0.72 * hy, -0.25]), [hx + 0.75, 0.62 * hy, hz + 0.7], m, hole=lambda x, y, z: y < -0.25))
        P.append(E(at([0, 0.58 * hy, -0.25]), [hx + 0.5, 0.2 * hy, hz + 0.45], m + '-1', seg=16))
    elif hat == 'kerchief':
        P.append(fitted(m, 0.3, [[0, 0.56], [1.0, 0.44], [1.6, 0.1], [2.3, -0.3], [3.15, -0.45]]))
        P.append(E(at([0, -0.25 * hy, -hz - 0.3]), [0.55, 0.7, 0.45], m + '-1', seg=10))
    elif hat == 'cap':
        P.append(fitted(m, 0.3))
        P.append(E(at([0, 0.5 * hy, hz * 0.95]), [0.8 * hx, 0.16, 0.7], m + '-1', seg=12))
    elif hat == 'lampcap':
        P.append(fitted(m, 0.3))
        P.append(E(at([0, 0.62 * hy, hz + 0.15]), [0.4, 0.45, 0.35], 'glow', seg=10))
    elif hat == 'straw':
        y = 0.52 * hy
        P.append(E(at([0, y, -0.1]), [hx + 1.5, 0.2, hz + 1.5], 'straw', seg=28))
        P.append(E(at([0, y + 0.1, -0.1]), [hx + 0.35, 0.95 * hy, hz + 0.35], 'straw', hole=lambda x, y, z: y < 0.0))
        P.append(K(at([0, y + 0.15, -0.1]), at([0, y + 0.6, -0.1]), hx + 0.42, hx + 0.36, w.get('ribbon', 'red'), seg=20))
    elif hat == 'knit':
        P.append(fitted(m, 0.32))
        P.append(E(at([0, 0.34 * hy, -0.05 * hz]), [hx + 0.5, 0.26 * hy, hz + 0.5], 'white', seg=20, hole=lambda x, y, z: z > 0.2 and y < -0.2))
        P.append(E(at([0, hy + 0.5, -0.35]), [0.5, 0.5, 0.5], m, seg=10))
    elif hat == 'toque':
        P.append(K(at([0, 0.42 * hy, -0.1]), at([0, hy + 0.5, -0.1]), hx + 0.3, hx + 0.35, 'white', seg=20))
        P.append(E(at([0, hy + 0.9, -0.1]), [hx + 0.85, 0.95, hz + 0.8], 'white', seg=20))
    elif hat == 'helmet':
        metal = w.get('helm', 'steel')
        P.append(fitted(metal, 0.32, [[0, 0.5], [1.0, 0.42], [1.6, 0.0], [2.3, -0.4], [3.15, -0.55]]))
        if w.get('crest', 'red'):
            P.append(E(at([0, hy + 0.55, -0.35]), [0.34, 1.0, hz + 0.3], w.get('crest', 'red'), hole=lambda x, y, z: y < -0.35, seg=16))
        for sx in (-1, 1):
            P.append(X(at([sx * (hx + 0.08), -0.45 * hy, 0.45 * hz]), [0.14, 0.5 * hy, 0.4 * hz], metal))
        P.append(E(at([0, 0.44 * hy, hz * 0.9]), [0.85 * hx, 0.12, 0.5], 'bronze' if metal == 'steel' else 'gold', seg=12))
    elif hat == 'turban':                          # cloth wound round the head, a fold across the front
        P.append(E(at([0, 0.62 * hy, -0.15]), [hx + 0.85, 0.7 * hy, hz + 0.85], m, hole=lambda x, y, z: y < -0.45, seg=18))
        P.append(E(at([0.35, 0.92 * hy, 0.1]), [hx * 0.8, 0.5 * hy, hz * 0.8], m + '-1', seg=14))
        P.append(E(at([-0.2, 0.5 * hy, hz * 0.8]), [hx * 0.75, 0.2 * hy, 0.5], m + '-1', seg=12))
    elif hat == 'conical':                         # a wide woven hat that comes to a point
        P.append(K(at([0, 0.5 * hy, -0.1]), at([0, hy + 1.0, -0.1]), hx + 2.1, 0.12, 'straw', seg=24))
        P.append(K(at([0, 0.42 * hy, -0.1]), at([0, 0.5 * hy, -0.1]), hx + 2.0, hx + 2.1, 'wicker', seg=24))
    elif hat == 'hood':                            # a hood that falls onto the shoulders
        P.append(fitted(m, 0.42, [[0, 0.52], [0.8, 0.42], [1.25, -0.2], [1.9, -1.0], [3.15, -1.0]]))
        P.append(E(at([0, -hy - 0.15, -0.35]), [hx + 1.15, 0.75, hz + 0.9], m, seg=16))
        P.append(E(at([0, 0.5 * hy, -hz - 0.25]), [0.6, 0.7, 0.6], m + '-1', seg=10))
    elif hat == 'coif':                            # a close cap of cloth, tied under the chin
        P.append(fitted(m, 0.3, [[0, 0.56], [1.0, 0.44], [1.6, 0.1], [2.3, -0.3], [3.15, -0.45]]))
    elif hat == 'beret':
        P.append(fitted(m + '-1', 0.26))
        P.append(E(at([0.45, 0.82 * hy, -0.2]), [hx + 0.7, 0.4 * hy, hz + 0.6], m, seg=16))
    elif hat == 'veil':                            # the beekeeper's: a brim with a net down to the shoulders, open to the front
        y = 0.55 * hy
        P.append(E(at([0, y, -0.1]), [hx + 1.3, 0.2, hz + 1.3], 'straw', seg=24))
        P.append(E(at([0, y + 0.1, -0.1]), [hx + 0.3, 0.8 * hy, hz + 0.3], 'straw', hole=lambda x, y, z: y < 0.0))
        P.append(E(at([0, -0.35 * hy, -0.1]), [hx + 1.0, 1.25 * hy, hz + 1.0], 'linen', hole=lambda x, y, z: z > 0.05 or y > 0.7, seg=18))
    elif hat == 'flowers':                         # worn in the hair
        for a_, mat_ in ((0.9, w.get('tie', 'red')), (1.5, 'gold'), (2.1, w.get('tie', 'red'))):
            P.append(E(at([math.sin(a_) * (hx + 0.2), 0.55 * hy, math.cos(a_) * (hz + 0.2)]), [0.42, 0.42, 0.42], mat_, seg=8))
    if w.get('knot'):
        P.append(E(at([0, hy + 0.18, -hz * 0.42]), [0.65, 0.7, 0.64], w['hair'], seg=12))
        P.append(K(at([-0.94, hy + 0.04, -hz * 0.42]), at([0.94, hy + 0.04, -hz * 0.42]), 0.18, 0.1, 'gold', seg=8))
    if hat == 'conical' and w.get('ribbon'):
        P.append(K(at([0, 0.55 * hy, -0.1]), at([0, 0.55 * hy + 0.28, -0.1]), hx + 2.03, hx + 1.65, w['ribbon'], seg=24))
    return P


if __name__ == '__main__':                        # python3 cast.py [jack|jill] → how well every pose is reached
    import sys
    import mech_fit as MF
    if sys.argv[1:2] == ['lists']:                # python3 cast.py lists <file> → what cast_pack.mjs needs to know besides the pictures
        import json
        cycles = {}
        for name in ('jack', 'jill'):
            MF.apply(MF.measure(MF.joints(name), 23.0 if name == 'jack' else 22.2))
            cycles[name] = {tn: cycle_of(TRADES[tn]) for tn in ORDER}
        json.dump(dict(carriers=[{k: v[k] for k in ('id', 'body', 'load', 'label')} for v in CARRIERS], cycles=cycles), open(sys.argv[2], 'w'))
        print(cycles)
        sys.exit()
    name = sys.argv[1] if len(sys.argv) > 1 else 'jack'
    M = MF.measure(MF.joints(name), 23.0 if name == 'jack' else 22.2)
    MF.apply(M)
    b = F.BODY
    ctx = dict(b=b)
    body_name = 'Jack' if name == 'jack' else 'Jill'
    for tn, T in [(tn, TRADES[tn]) for tn in ORDER] + [(v['id'], carrier_with(v)) for v in CARRIERS if v['body'] == body_name and v['load'] != 'crate']:
        free = T['free'](ctx)
        if tn in ORDER:
            print('%-11s one round of the walk covers %.2f' % (tn, cycle_of(T)))
        for clip in [c for c in ('idle', 'walk', 'work') if c in T['frames']]:
            n = T['frames'][clip]
            worst = [0, 0, 180, 180]
            for f in range(n):
                pose = T[clip](f / n)
                s = F.solve(pose)
                for S in 'LR':
                    a = pose.get('arm' + S) or {}
                    if a.get('reach'):
                        want = s['at'](a['reach']) if a.get('space') == 'chest' else a['reach']
                        worst[0] = max(worst[0], length(sub(want, s['arm' + S]['hand'])))
                    side = 1 if S == 'L' else -1
                    ft = pose.get('foot' + S) or [side * b['stance'], 0, 0]
                    worst[1] = max(worst[1], length(sub([ft[0], b['ankle'] + ft[1], ft[2]], s['leg' + S]['ankle'])))
                    ang = lambda p, q, r_: math.degrees(math.acos(clamp(dot(unit(sub(p, q)), unit(sub(r_, q))), -1, 1)))
                    worst[2] = min(worst[2], ang(s['leg' + S]['hip'], s['leg' + S]['knee'], s['leg' + S]['ankle']))
                    worst[3] = min(worst[3], ang(s['arm' + S]['sh'], s['arm' + S]['el'], s['arm' + S]['hand']))
                items = T['place'](s, clip, f, n)
                assert all(k in free for k in items), (tn, clip, [k for k in items if k not in free])
            print('%-11s %-5s hand short %.2f  foot short %.2f  knee %3.0f°  elbow %3.0f°' % (tn, clip, *worst))
