# The game's carriers on the rig bodies: who they are (the game's own residents, see looks.mjs) and the moves the game
# asks for. Plain Python, used inside Blender (game_build.py) and outside it:
#   python3 game_cast.py check                 how well every pose is reached, on both bodies
#   python3 game_cast.py holds <out.json>      where a load rides in every picture, in the game's own measures
# Run with FOLK_CELL=96,96,48,86,3.5 (the game's cell, its foot point, and pixels per figure unit: the camera looks down
# by 30 degrees, so the man of 23 units stands 70 pixels tall, as the game's own figures do).
import math, json, os, sys
import folkrig as F
import cast as CA
import mech_fit as MF
from folkrig import add, sub, mul, mix, length, TAU

HERE = os.path.dirname(os.path.abspath(__file__))
DIRS = [1, 7, 3, 5, 2, 6, 0, 4]   # down-right, down-left, up-right, up-left, right, left, down, up
NEAR = ['R', 'L'] * 4          # the arm on the camera's side in each
CLIPS = ['walk', 'idle', 'carry', 'lift', 'haul', 'lower']
FRAMES = {'walk': 8, 'idle': 8, 'carry': 8, 'lift': 4, 'haul': 8, 'lower': 4}
LADEN = ('carry', 'lift', 'haul', 'lower')
ONE_HAND = ('haul', 'lower')
UNIT = F.CELL['S'] / 2               # the game's world units in one figure unit (its sheets hold two pixels per world unit)

# Loads are drawn by the game, so only their place is fixed here, the same for the man and the woman (figure units from
# the ground under the body: x across, y up, z ahead).
CARRY = [0, 14.3, 4.6]               # the middle of a load carried in both arms
GRASP = [3.2, -0.9, 0]               # a hand, from that middle
REST = 7 / UNIT                      # how high the middle of a load is once it stands on the ground (7 of the game's units)
SET_DOWN = [0, REST, 6.2]
HANG = [2.4, 11.2, 1.0]              # the fist of somebody who carries one end of a pole or a log at the side (x: the near side)
HANG_DOWN = [3.0, REST + 0.5, 1.9]
GRIP_DROP = 0.5                      # the middle of that load under the fist


def walk(t):
    return F.walk(t)


def idle(t):
    """Eight pictures of standing: at rest, a breath in, at rest, a blink."""
    pose = F.stand()
    f = F.jsround(t * 8) % 8
    if f in (2, 3, 4):
        pose['breath'] = F.PX
    if f == 7:
        pose['blink'] = True
    return pose


def both_arms(pose, c, up=0.0):
    for S, side in (('L', 1), ('R', -1)):
        pose['arm' + S] = {'reach': add(c, [side * GRASP[0], GRASP[1] + up, GRASP[2]]), 'pole': [side * 0.9, -0.3, -0.5], 'stretch': 1.05}
    pose['load'] = list(c)
    return pose


def carry(t):
    pose = F.walk(t, lean=F.FIT['carryLean'])
    return both_arms(pose, add(CARRY, pose['root']))


def squat(down):
    pose = F.handling(down, 0, True)
    pose.pop('crate', None)
    pose.pop('prop', None)
    return pose


def lift(t):
    """Four pictures of setting a load down (or, run backwards, of taking it up): t = 0, 1/4, 2/4, 3/4 → a quarter … all the way down."""
    down = (F.jsround(t * 4) + 1) / 4
    deep = min(1.0, 0.97 + 0.6 * (MF.ADAPT['scale'] - 1))                # somebody tall has further to go down
    return both_arms(squat(deep * F.smooth(down)), mix(CARRY, SET_DOWN, down), 0.9 * down)      # set down, a load is held by its upper edge


def one_arm(pose, near, h):
    side = 1 if near == 'L' else -1
    pose['arm' + near] = {'reach': [side * h[0], h[1], h[2]], 'pole': [side * 0.5, -0.1, -1.0], 'stretch': 1.05}
    pose['load'] = [side * h[0], h[1] - GRIP_DROP, h[2]]
    return pose


def haul(near):
    def clip(t):
        pose = F.walk(t, swing=0.7, lean=F.FIT['carryLean'] + 0.03)
        return one_arm(pose, near, add(HANG, pose['root']))
    return clip


def lower(near):
    far = 'L' if near == 'R' else 'R'

    def clip(t):
        down = (F.jsround(t * 4) + 1) / 4
        pose = squat(min(1.06, 0.9 + 2.2 * max(0.0, MF.ADAPT['scale'] - 1)) * F.smooth(down))
        pose['arm' + far] = {'sw': 0.2 + 0.25 * down, 'ab': 0.2, 'el': 0.5 + 0.5 * down, 'turn': 0.1}
        return one_arm(pose, near, mix(HANG, HANG_DOWN, down))
    return clip


def moves():
    m = dict(walk=walk, idle=idle, carry=carry, lift=lift)
    for near in 'LR':
        m['haul' + near] = haul(near)
        m['lower' + near] = lower(near)
    return m


def clip_key(clip, d):
    """The pose a clip uses in the game's direction d: a pole is carried in the arm on the camera's side."""
    return clip + NEAR[d] if clip in ONE_HAND else clip


# ---------- who ----------
LOOKS = json.load(open(os.path.join(HERE, 'looks.json')))
for _n, _l in enumerate(LOOKS):
    for _p in _l['porters'] + _l['people']:
        _p['n'] = _n
HEIGHT = {'Jack': 23.0, 'Jill': 22.2}
# Builds: tall = height against the character's own; girth, arms, legs, chest, head, jaw reshape the skin (shapes.py);
# ab and wide let the arms hang and the feet stand further out beside a wider trunk.
BUILDS = {
    'plain': dict(),
    'small': dict(tall=0.9, head=1.07),
    'tall': dict(tall=1.08, head=0.95),
    'lanky': dict(tall=1.06, girth=0.88, arms=0.92, legs=0.94, head=0.96),
    'plump': dict(tall=0.98, girth=1.28, jaw=1.08, legs=1.12, arms=1.1, ab=0.12, wide=1.08),
    'stout': dict(tall=0.94, girth=1.48, jaw=1.14, head=1.04, legs=1.25, arms=1.15, ab=0.2, wide=1.16),
    'strong': dict(tall=1.02, arms=1.55, chest=1.22, legs=1.25, girth=1.06, ab=0.16, wide=1.05),
    'burly': dict(tall=1.04, arms=1.38, chest=1.16, girth=1.24, legs=1.22, jaw=1.06, ab=0.2, wide=1.1),
}
# What the game's table does not say about a resident, by resident number, so that somebody is the same person in every
# job: build, how the hair is worn, hair on the face, what is on the head, long sleeves.
FOLK = {
    0: dict(build='strong', style='curly', beard='full'),
    1: dict(build='plain', style='bun'),
    2: dict(build='lanky', style='mop', beard='moustache'),
    3: dict(build='stout', style='curly', long=True),
    4: dict(build='lanky', style='long'),
    5: dict(build='stout', style='ring', beard='big'),
    6: dict(build='burly', style='crop', beard='full'),
    7: dict(build='plump', style='braid'),
    8: dict(build='small', style='ring', beard='long'),
    9: dict(build='tall', style='bun'),
    10: dict(build='strong', style='curly', beard='goatee'),
    11: dict(build='tall', style='crop', beard='stubble'),
    12: dict(build='strong', style='pony'),
    13: dict(build='plain', style='crop', beard='stubble'),
    14: dict(build='plump', style='bun', long=True),
    15: dict(build='tall', style='short', beard='goatee+moustache'),
    16: dict(build='small', style='twin'),
    17: dict(build='small', style='short', beard='chops', long=True),
    18: dict(build='strong', style='braid'),
    19: dict(build='burly', style='short', beard='full'),
    20: dict(build='plain', style='bob'),
    21: dict(build='stout', style='bun'),
    22: dict(build='burly', style='bald', beard='big'),
    23: dict(build='lanky', style='braid'),
}
BUILD_M = ['plain', 'strong', 'lanky', 'stout', 'tall', 'small', 'burly', 'plain']
BUILD_F = ['plain', 'plump', 'lanky', 'small', 'strong', 'tall', 'stout', 'plain']
STYLE_M = ['short', 'crop', 'mop', 'curly', 'ring', 'short', 'topknot', 'bald']
STYLE_F = ['bun', 'braid', 'long', 'pony', 'twin', 'bob', 'curly', 'topknot']
BEARDED = ['full', 'big', 'goatee+moustache', 'long', 'chops+moustache']
SHAVEN = ['', 'stubble', 'moustache', '', 'chops']

def people(nation=0):
    return LOOKS[nation]['porters']


def body_of(p):
    return 'Jill' if p['female'] else 'Jack'


def folk(p):
    """→ what is added to the game's own table for this resident. Somebody without an entry gets one by their number."""
    n, i = p.get('n', 0), p['id']
    if n == 0:
        return FOLK[i]
    # another community: other people. The number still says man or woman and bearded or not; the rest is dealt anew.
    h = i * 5 + 3 + n * 7
    f = dict(build=(BUILD_F if p['female'] else BUILD_M)[h % 8], style=(STYLE_F if p['female'] else STYLE_M)[(h // 3 + i) % 8])
    if p['guard']:
        f['build'] = ['strong', 'tall', 'burly', 'plain'][(i + n) % 4]
    if not p['female']:
        f['beard'] = (BEARDED if p['beard'] else SHAVEN)[(i + n) % 5]
        if n == 3 and i % 2 == 0:
            f['style'] = 'topknot'
    return f


def build_of(p):
    """→ name of the body, its height in figure units, the reshaping of its skin, how the poses adapt."""
    b = BUILDS[folk(p)['build']]
    name = body_of(p)
    tall = b.get('tall', 1.0)
    return dict(body=name, tall=tall, height=HEIGHT[name] * tall, shape={k: v for k, v in b.items() if k not in ('tall', 'ab', 'wide')},
                adapt=dict(scale=tall, ab=b.get('ab', 0.0), wide=b.get('wide', 1.0)))


def fit(p):
    """Sets the skeleton and the poses up for this person (outside Blender; inside it mech_build does the same)."""
    b = build_of(p)
    MF.ADAPT.update(b['adapt'])
    return MF.apply(MF.measure(MF.joints(b['body'].lower()), b['height']))


def mats(nation, p):
    """→ {material name: ramp of five tones} for one of the people: skin, hair, cloth and trim in the game's own colours."""
    k = 'g%d.%d.' % (nation, p['id'])
    five = lambda ramp: (ramp + ramp[-1:] * 5)[:5]

    def calm(c, keep=0.8):          # the game's skin tones are drawn hot, for small flat patches: lit as a surface they need less colour
        top = max(c)
        return [round(top - (top - v) * keep) for v in c]
    skin = [calm(c) for c in five(p['skin'])]
    skin = [skin[1], skin[2], skin[3], skin[3], skin[4]]             # the lit tone, not the middle one, is the colour of the skin itself
    hair = five(p['hair'])
    return {k + 'skin': skin, k + 'hair': hair, k + 'cloth': five(p['cloth']), k + 'trim': five(p['trim'][1:]),
            k + 'stubble': [[round(a + (b - a) * 0.4) for a, b in zip(s_, h_)] for s_, h_ in zip(skin, hair)],          # a shaven chin: skin with a shadow of the hair
            k + 'cap': five(p['cloth'][:1] + p['cloth'])}            # the cloth a tone darker


def who(nation, p):
    k = 'g%d.%d.' % (nation, p['id'])
    w = dict(skin=k + 'skin', hair=k + 'hair', tunic=k + 'cloth', cuff=k + 'trim', legs='trousers', boot='boot', belt='darkLeather', buckle='bronze')
    f = folk(p)
    w['style'] = w['her'] = f['style']
    w['tie'], w['stubble'] = k + 'trim', k + 'stubble'
    if f.get('beard') and not p['female']:
        w['beard'] = f['beard']
    if f.get('long'):
        w['long'] = True
    w.update(outfit(nation, p, k))
    finish(w, nation, p, k)
    return w


def outfit(nation, p, k):
    """→ what the trade and the community add to the plain dress: headwear, apron, cape, what is worn across the chest."""
    i, woman = p['id'], p['female']
    cloth, trim, dark = k + 'cloth', k + 'trim', k + 'cap'
    o = {'legs': ['trousers', 'tan', 'darkTrousers', 'slate'][nation]}
    if nation:
        o['long'] = True                           # only Aurelia goes with bare arms
    if p['guard']:
        metal = 'bronze' if nation < 2 else 'steel'
        o.update(hat='helmet', helm=metal, crest=cloth if i in (18, 19) else None, pauldron=metal, bracer='leather', long=False,
                 shield=('round' if nation in (1, 2) else 'long', cloth, 'gold' if metal == 'bronze' else 'steel'), short=True)
        return o
    if p['worker']:
        o['long'] = False                          # sleeves rolled up for the work
        o.update({6: dict(hat='coif', hatmat='teal', apron='leather'), 7: dict(hat='conical' if nation == 3 else 'straw', apron='leather'),
                  8: dict(hat='cap', hatmat='leather', apron='leather'), 9: dict(apron='cream'), 10: dict(hat='softcap', hatmat=dark, apron='leather'),
                  21: dict(hat='toque', apron='cream'), 22: dict(hat='cap', hatmat='slate', apron='darkLeather'), 23: dict(hat='veil', apron='cream')}[i])
        return o
    o['mark'] = (['sash', 'front', 'sash', 'cross'][nation], trim)
    hat = {12: 'hood', 13: 'conical' if nation == 3 else 'straw', 14: 'flowers', 15: 'beret', 17: 'cap'}.get(i)
    if i in (12, 14, 16):
        o['cape'] = dark if i == 12 else trim
    if hat is None and i < 12:                     # the first twelve: each community's own way of covering the head
        if nation == 1 and not woman:
            hat = 'turban'
        elif nation == 2 and p.get('hood'):
            hat = 'hood'
        elif nation == 2 and i in (2, 5):
            hat = 'softcap'
        elif nation == 3 and i == 2:
            hat = 'conical'
        elif nation == 1 and woman and i % 2:
            hat = 'flowers'
    if nation == 1 and hat in ('beret', 'cap'):
        hat = 'turban'
    if hat:
        o['hat'], o['hatmat'] = hat, (trim if hat == 'turban' and i % 2 else dark)
    return o


def finish(w, nation, p, k):
    """Details sized to stay visible at walking distance. Worn by the
    same rig on the road, in a workshop, on deck and under a load."""
    i, trim, dark = p['id'], k + 'trim', k + 'cap'
    hem = ['cream', 'gold', 'linen', 'red'][nation]
    w.update(trim=hem, buckle=['bronze', 'gold', 'steel', 'gold'][nation])
    if p['guard']:
        w.update(scarf=['red', trim, 'hoodBlue', 'red'][nation], armour=w['helm'])
        w['crest'] = ['red', trim, None, 'red'][nation] if i != 20 else None
        w['strips'] = nation == 0
        w['knot'] = nation == 3
        return
    if p['worker']:
        w['mark'] = (['sash', 'front', 'sash', 'cross'][nation], hem)
        w['bib'] = w['apron']
        w['scarf'] = [trim, 'ochre', 'red', 'teal'][nation]
        if i in (6, 8, 10, 22):
            w.update(pouch='leather', bracer='darkLeather')
            if i == 10:
                w.update(hat='lampcap', hatmat=dark)
            elif i == 22:
                w.update(hat='kerchief', hatmat=dark, bib='darkLeather')
            else:
                w.update(hat=['coif', 'turban', 'softcap', 'kerchief'][nation],
                         hatmat=trim if i == 6 else dark)
        elif i == 9:
            w.update(hat='kerchief', hatmat=trim, sleeve='cream')
        if i in (7, 23):
            w['ribbon'] = trim
        return
    w['pouch'] = 'darkLeather' if i in (1, 3, 5, 12, 15, 17) else 'leather'
    if nation == 0:
        w.update(scarf='red' if i % 2 else 'cream', shaft=0.25)
        if i in (1, 4, 17):
            w.update(hat='kerchief', hatmat=trim)
    elif nation == 1:
        w.update(scarf='gold', belt=trim, trim=trim)
        if i in (1, 4, 12, 16):
            w.update(hat='turban', hatmat=trim if i % 2 else dark)
    elif nation == 2:
        w.update(scarf='linen', boot='darkLeather', shaft=0.56)
        if i in (1, 2, 5, 17):
            w.update(hat='knit', hatmat=dark)
        elif i in (0, 3, 4):
            w.update(cape=dark)
    else:
        w.update(belt='red', sleeve=trim, trim=trim)
        if i in (0, 3, 5, 13):
            w.update(hat='conical', ribbon=dark)
        elif i in (1, 4, 16, 17):
            w.update(hat='coif', hatmat=dark, knot=True)


def trade(nation, p):
    """→ the entry of cast.TRADES for one of the game's carriers (cast_build.Kit takes it by name)."""
    return dict(name='Carrier', note='the game\'s resident %d' % p['id'], frames=dict({c: FRAMES[c] for c in CLIPS}, **{c + n: FRAMES[c] for c in ONE_HAND for n in 'LR'}),
                pace=2.6, who=who(nation, p), noshade=(), free=lambda ctx: {}, place=lambda s, clip, f, n: {}, **moves())


def name_of(nation, p):
    return 'porter-%d-%02d' % (nation, p['slot'])


# ---------- where a load rides ----------
def holds():
    """→ {clip: [per direction: [per frame: [x, y]]]} in the game's world units from the foot point (x right, y down),
    the same for every body: where the game draws the load."""
    out = {}
    M = moves()
    for clip in LADEN:
        out[clip] = []
        for d, facing in enumerate(DIRS):
            cam = F.Camera(facing * TAU / 8, snapping=False)
            T = cam.T
            row = []
            for f in range(FRAMES[clip]):
                c = M[clip_key(clip, d)](f / FRAMES[clip])['load']
                x = T[0] * c[0] + T[1] * c[1] + T[2] * c[2]
                y = T[3] * c[0] + T[4] * c[1] + T[5] * c[2]
                row.append([round(x * UNIT * 2) / 2, round(-y * UNIT * 2) / 2])          # to the half unit: one pixel of the sheet
            out[clip].append(row)
    return out


if __name__ == '__main__':
    mode = sys.argv[1] if len(sys.argv) > 1 else 'check'
    if mode == 'holds':
        MF.ADAPT.update(scale=1.0, ab=0.0, wide=1.0)
        MF.apply(MF.measure(MF.joints('jack'), 23.0))
        json.dump(dict(unit=UNIT, cell=F.CELL, dirs=DIRS, clips=CLIPS, frames=FRAMES, holds=holds(),
                       people=[dict(slot=p['slot'], id=p['id'], body=body_of(p)) for p in people(int(sys.argv[3]) if len(sys.argv) > 3 else 0)]), open(sys.argv[2], 'w'))
        print(json.dumps(holds()))
        sys.exit()
    for p in LOOKS[int(sys.argv[2]) if len(sys.argv) > 2 else 0]['people' if 'all' in sys.argv else 'porters']:
        fit(p)
        name = '%2d %-6s %s' % (p['slot'], folk(p)['build'], 'f' if p['female'] else 'm')
        M = moves()
        for key in sorted(M):
            n = FRAMES[key.rstrip('LR')] if key[-1] in 'LR' and key[:-1] in FRAMES else FRAMES[key]
            worst = [0, 0, 180, 180]
            for f in range(n):
                pose = M[key](f / n)
                s = F.solve(pose)
                b = F.BODY
                for S in 'LR':
                    a = pose.get('arm' + S) or {}
                    if a.get('reach'):
                        worst[0] = max(worst[0], length(sub(a['reach'], s['arm' + S]['hand'])))
                    side = 1 if S == 'L' else -1
                    ft = pose.get('foot' + S) or [side * b['stance'], 0, 0]
                    worst[1] = max(worst[1], length(sub([ft[0], b['ankle'] + ft[1], ft[2]], s['leg' + S]['ankle'])))
                    ang = lambda p, q, r_: math.degrees(math.acos(F.clamp(F.dot(F.unit(sub(p, q)), F.unit(sub(r_, q))), -1, 1)))
                    worst[2] = min(worst[2], ang(s['leg' + S]['hip'], s['leg' + S]['knee'], s['leg' + S]['ankle']))
                    worst[3] = min(worst[3], ang(s['arm' + S]['sh'], s['arm' + S]['el'], s['arm' + S]['hand']))
            if worst[0] > 0.12 or worst[1] > 0.12 or mode == 'all':
                print('%-11s %-7s hand short %.2f  foot short %.2f  knee %3.0f°  elbow %3.0f°' % (name, key, *worst))
