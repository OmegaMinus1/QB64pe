# Makes walker.glb, the character in 4_character.bas: python make_walker.py (needs numpy)
# Copyright (c) 2026 Matthew A Motsinger. MIT License, see SOURCES.md.
#
# The body is a sum of round shapes, whose surface becomes triangles. Each point follows the bones near it.
# Units are metres, y is up, and it looks along z.
import json
import os
import struct

import numpy as np

J = {  # joints: where they are, and what they hang on
    "hips": ((0, .95, 0), None), "spine": ((0, 1.08, 0), "hips"), "chest": ((0, 1.25, 0), "spine"),
    "neck": ((0, 1.48, -.005), "chest"), "head": ((0, 1.57, 0), "neck"),
}
for s, n in ((1, "L"), (-1, "R")):
    J["upperarm" + n] = ((.185 * s, 1.415, -.005), "chest")
    J["forearm" + n] = ((.345 * s, 1.195, -.015), "upperarm" + n)
    J["hand" + n] = ((.495 * s, .985, .015), "forearm" + n)
    J["thigh" + n] = ((.095 * s, .93, 0), "hips")
    J["shin" + n] = ((.105 * s, .5, .01), "thigh" + n)
    J["foot" + n] = ((.11 * s, .085, -.02), "shin" + n)
NAMES = list(J)
POS = {n: np.array(p, float) for n, (p, _) in J.items()}

SKIN, HAIR, SHIRT, BELT, TROUSERS, SHOES, DARK, WHITE = [np.array(c) / 255 for c in (
    (222, 170, 134), (70, 42, 28), (196, 62, 44), (60, 44, 34), (52, 70, 104), (48, 44, 42), (24, 20, 22), (235, 232, 225))]

# from, to, radius at both ends, colour, how softly it melts into the rest
S = [
    ((-.075, .97, 0), (.075, .97, 0), .108, .108, TROUSERS, .05), ((-.05, 1.1, 0), (.05, 1.1, 0), .1, .1, SHIRT, .06),
    ((-.075, 1.3, 0), (.075, 1.3, 0), .115, .115, SHIRT, .07), ((-.15, 1.405, -.005), (.15, 1.405, -.005), .062, .062, SHIRT, .05),
    ((0, 1.42, -.005), (0, 1.55, .005), .056, .05, SKIN, .03), ((0, 1.655, -.004), (0, 1.69, -.012), .092, .102, SKIN, .03),
    ((0, 1.59, .035), (0, 1.62, .03), .052, .06, SKIN, .04), ((0, 1.655, .093), (0, 1.632, .108), .011, .015, SKIN, .015),
]
for s in (1, -1):
    n = "L" if s > 0 else "R"
    p = lambda b: tuple(POS[b + n])
    S += [
        (p("upperarm"), p("forearm"), .058, .044, SHIRT, .03), (p("forearm"), p("hand"), .042, .03, SKIN, .02),
        (p("hand"), (.535 * s, .915, .028), .03, .036, SKIN, .02), ((.535 * s, .92, .028), (.565 * s, .855, .035), .025, .016, SKIN, .02),
        ((.5 * s, .955, .035), (.505 * s, .905, .07), .015, .012, SKIN, .012),
        (p("thigh"), p("shin"), .092, .06, TROUSERS, .03), (p("shin"), p("foot"), .062, .043, TROUSERS, .03),
        ((.108 * s, .06, -.045), (.118 * s, .045, .1), .047, .042, SHOES, .025), ((.118 * s, .04, .1), (.121 * s, .034, .165), .044, .034, SHOES, .02),
        ((.1 * s, 1.658, -.005), (.102 * s, 1.638, 0), .016, .012, SKIN, .012),
    ]


def shapes(p):
    """The distance to each shape, for many points"""
    out = []
    for a, b, ra, rb, _, _ in S:
        a, b = np.array(a, float), np.array(b, float)
        d = b - a
        t = np.clip(((p - a) @ d) / (d @ d), 0, 1)
        out.append(np.linalg.norm(p - a - t[..., None] * d, axis=-1) - (ra + (rb - ra) * t))
    return np.stack(out)


def body(p):
    d = shapes(p)
    r = d[0]
    for i in range(1, len(S)):
        k = S[i][5]
        h = np.clip(.5 + .5 * (r - d[i]) / k, 0, 1)
        r = r * (1 - h) + d[i] * h - k * h * (1 - h)
    return r


def slope(p, e=1e-4):
    g = np.stack([body(p + e * np.eye(3)[k]) - body(p - e * np.eye(3)[k]) for k in range(3)], -1)
    return g / np.linalg.norm(g, axis=-1, keepdims=True)


def surface(h=.018):
    """One point in each cell the surface goes through, joined to squares across the edges it crosses"""
    lo, hi = np.array([-.62, -.03, -.17]), np.array([.62, 1.84, .24])
    n = np.ceil((hi - lo) / h).astype(int)
    axes = [lo[k] + h * np.arange(n[k] + 1) for k in range(3)]
    f = np.concatenate([body(np.stack(np.meshgrid(axes[0][i:i + 8], axes[1], axes[2], indexing="ij"), -1)) for i in range(0, n[0] + 1, 8)])
    inside = f < 0
    corners = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    part = lambda a, c: a[c[0]:n[0] + c[0], c[1]:n[1] + c[1], c[2]:n[2] + c[2]]
    many = sum(part(inside, c).astype(int) for c in corners)
    cells = np.argwhere((many > 0) & (many < 8))
    number = -np.ones(n, int)
    number[tuple(cells.T)] = np.arange(len(cells))
    p = lo + h * (cells + .5)
    for _ in range(6):
        p = p - body(p)[:, None] * slope(p)
    faces = []
    for k in range(3):
        u, v = (k + 1) % 3, (k + 2) % 3
        a = inside.take(range(n[k]), k)
        b = inside.take(range(1, n[k] + 1), k)
        e = np.argwhere(a != b)
        e = e[(e[:, u] > 0) & (e[:, v] > 0) & (e[:, u] < n[u]) & (e[:, v] < n[v])]
        q = []
        for du, dv in ((1, 1), (0, 1), (0, 0), (1, 0)):
            c = e.copy()
            c[:, u] -= du
            c[:, v] -= dv
            q.append(number[tuple(c.T)])
        q = np.stack(q, 1)
        out = a[tuple(e.T)]  # from inside to outside along k
        q[~out] = q[~out][:, ::-1]
        faces += [q[:, [0, 1, 2]], q[:, [0, 2, 3]]]
    return p, np.concatenate(faces)


def colours(p):
    d = shapes(p)
    c = np.array([s[4] for s in S])[np.argmin(d, 0)]
    c[(p[:, 1] < 1.045) & (p[:, 1] > 1.005) & (abs(p[:, 0]) < .2)] = BELT
    face = np.argmin(d, 0)
    head = np.isin(face, (5, 6))
    c[head & ((p[:, 1] > 1.715 + .25 * np.clip(p[:, 2] - .03, 0, 1)) | (p[:, 2] < -.028 - .4 * np.clip(1.62 - p[:, 1], 0, 1)))] = HAIR
    for s in (1, -1):
        q = p - np.array([.036 * s, 1.672, .085])
        c[head & (np.hypot(q[:, 0], q[:, 1] * 1.25) < .0165) & (p[:, 2] > .04)] = WHITE
        c[head & (np.hypot(q[:, 0], q[:, 1]) < .0105) & (p[:, 2] > .04)] = DARK
    c[head & (abs(p[:, 0]) < .026) & (abs(p[:, 1] - 1.6 - 3 * p[:, 0] ** 2) < .0065) & (p[:, 2] > .05)] = SKIN * (.75, .45, .45)
    return c


def weights(p):
    """By how near a point is to the shapes around each bone"""
    of = ["hips", "spine", "chest", "chest", "neck", "head", "head", "head"]
    for n in "LR":
        of += [b + n for b in ("upperarm", "forearm", "hand", "hand", "hand", "thigh", "shin", "foot", "foot")] + ["head"]
    s = shapes(p)
    d = np.stack([s[[i for i, b in enumerate(of) if b == n]].min(0) for n in NAMES], 1)
    w = 1 / (np.maximum(d, 0) + .015) ** 3
    best = np.argsort(-w, 1)[:, :4]
    w = np.take_along_axis(w, best, 1)
    return best, w / w.sum(1, keepdims=True)


#--- Moves ---
def turn(x=0., y=0., z=0.):
    """First about z, then x, then y, as a quaternion"""
    def one(k, a):
        q = np.zeros(4)
        q[k], q[3] = np.sin(a / 2), np.cos(a / 2)
        return q
    return times(one(1, y), times(one(0, x), one(2, z)))


def times(a, b):
    v = a[3] * b[:3] + b[3] * a[:3] + np.cross(a[:3], b[:3])
    return np.append(v, a[3] * b[3] - a[:3] @ b[:3])


def rotate(q, v):
    t = 2 * np.cross(q[:3], v)
    return v + q[3] * t + np.cross(q[:3], t)


def lowest(pose):
    """How far the lower foot is above where it stands at rest, if the hips stayed"""
    at, best = {}, 9
    for n in NAMES:
        up = J[n][1]
        q = pose.get(n, turn())
        at[n] = (q, POS[n]) if up is None else (times(at[up][0], q), at[up][1] + rotate(at[up][0], POS[n] - POS[up]))
    for s in "LR":
        q, p = at["foot" + s]
        for e in ((0, -.085, -.07), (0, -.085, .18)):
            best = min(best, (p + rotate(q, np.array(e)))[1])
    return best


DOWN = .42  # from how the arms were made to hanging down


def stand(t):
    a = 2 * np.pi * t
    return {"chest": turn(x=.02 * np.sin(a)), "head": turn(y=.12 * np.sin(a)), "upperarmL": turn(z=-DOWN + .02 * np.sin(a)),
            "upperarmR": turn(z=DOWN - .02 * np.sin(a)), "forearmL": turn(x=-.15), "forearmR": turn(x=-.15)}, 0


def stride(t, swing, bend, arms, elbows, lean, hop):
    a = 2 * np.pi * t
    p = {"hips": turn(y=.1 * np.cos(a)), "spine": turn(x=lean), "chest": turn(y=-.2 * np.cos(a)), "head": turn(x=-lean, y=.1 * np.cos(a))}
    for s, n in ((1, "L"), (-1, "R")):
        f = s * np.cos(a)
        forward = max(0., -s * np.sin(a - .25))  # while the leg swings forward its knee bends
        thigh = -swing * f - .1 * bend * forward
        knee = .12 + bend * forward ** 1.5
        p["thigh" + n], p["shin" + n] = turn(x=thigh), turn(x=knee)
        p["foot" + n] = turn(x=-(thigh + knee) * .75 + .25 * max(0., -f))
        p["upperarm" + n] = turn(x=arms * f, z=-s * DOWN)
        p["forearm" + n] = turn(x=-elbows - .25 * arms * max(0., -f))
    return p, hop * abs(np.sin(a))


def wave(t):
    a = 2 * np.pi * t
    p, _ = stand(t)
    p["upperarmR"] = turn(z=-1.75)
    p["forearmR"] = turn(z=-.55 + .45 * np.sin(2 * a))
    p["head"] = turn(z=.08, y=-.1)
    return p, 0


def dance(t):
    a = 2 * np.pi * t
    b = np.sin(a)
    p = {"hips": turn(z=.12 * b, y=.25 * b), "spine": turn(z=-.16 * b), "chest": turn(z=-.1 * b, y=-.35 * b), "head": turn(z=.12 * b, x=.12 * np.sin(2 * a))}
    for s, n in ((1, "L"), (-1, "R")):
        k = .32 + .3 * max(0., s * b)
        p["thigh" + n], p["shin" + n], p["foot" + n] = turn(x=-k, z=s * .1 - .12 * b), turn(x=2 * k), turn(x=-k)
        p["upperarm" + n] = turn(x=-.5, z=s * (.95 + .75 * s * b))
        p["forearm" + n] = turn(x=-.5, z=s * .75)
    return p, 0


CLIPS = [("Stand", 4, stand), ("Walk", 1.1, lambda t: stride(t, .45, .85, .5, .25, .04, 0)),
         ("Run", .68, lambda t: stride(t, .75, 1.55, .85, 1.35, .2, .07)), ("Wave", 2, wave), ("Dance", 1.6, dance)]


#--- The file ---
def main():
    p, tri = surface()
    n = slope(p)
    c = np.append(np.round(colours(p) ** 2.2 * 65535), np.full((len(p), 1), 65535), 1).astype("<u2")
    bone, w = weights(p)
    blob, views, access = b"", [], []

    def put(a, kind, form, target=None, edges=False):
        nonlocal blob
        blob += b"\0" * (-len(blob) % 4)
        v = {"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes}
        if target:
            v["target"] = target
        views.append(v)
        blob += a.tobytes()
        o = {"bufferView": len(views) - 1, "componentType": form, "count": len(a), "type": kind}
        if form == 5123 and kind == "VEC4":
            o["normalized"] = True
        if edges:
            o["min"], o["max"] = np.atleast_1d(a.min(0)).tolist(), np.atleast_1d(a.max(0)).tolist()
        access.append(o)
        return len(access) - 1

    f = lambda a: np.asarray(a, "<f4")
    mesh = {"attributes": {"POSITION": put(f(p), "VEC3", 5126, 34962, True), "NORMAL": put(f(n), "VEC3", 5126, 34962),
                           "COLOR_0": put(c, "VEC4", 5123, 34962), "JOINTS_0": put(bone.astype("u1"), "VEC4", 5121, 34962),
                           "WEIGHTS_0": put(f(w), "VEC4", 5126, 34962)},
            "indices": put(tri.astype("<u4").ravel(), "SCALAR", 5125, 34963), "material": 0}
    back = np.tile(np.eye(4), (len(NAMES), 1, 1))
    for i, b in enumerate(NAMES):
        back[i, 3, :3] = -POS[b]
    skin = {"inverseBindMatrices": put(f(back), "MAT4", 5126), "joints": list(range(1, len(NAMES) + 1)), "skeleton": 1}
    nodes = [{"name": "Walker", "mesh": 0, "skin": 0}]
    for b in NAMES:
        up = J[b][1]
        at = POS[b] - (POS[up] if up else 0)
        kids = [NAMES.index(k) + 1 for k in NAMES if J[k][1] == b]
        nodes.append({"name": b, "translation": at.round(5).tolist(), **({"children": kids} if kids else {})})

    clips = []
    for name, seconds, how in CLIPS:
        steps = max(12, round(seconds * 24))
        poses = [how(i / steps) for i in range(steps + 1)]
        time = put(f(np.arange(steps + 1) * seconds / steps), "SCALAR", 5126, None, True)
        out = {"name": name, "samplers": [], "channels": []}

        def track(node, path, a, kind):
            out["samplers"].append({"input": time, "output": put(f(a), kind, 5126)})
            out["channels"].append({"sampler": len(out["samplers"]) - 1, "target": {"node": NAMES.index(node) + 1, "path": path}})

        track("hips", "translation", [POS["hips"] - (0, lowest(q) - hop, 0) for q, hop in poses], "VEC3")
        for b in NAMES:
            if any(b in q for q, _ in poses):
                track(b, "rotation", [q.get(b, turn()) for q, _ in poses], "VEC4")
        clips.append(out)

    text = json.dumps({
        "asset": {"version": "2.0", "generator": "make_walker.py", "copyright": "2026 Matthew A Motsinger, MIT License"},
        "scene": 0, "scenes": [{"nodes": [0, 1]}], "nodes": nodes, "meshes": [{"primitives": [mesh]}], "skins": [skin],
        "materials": [{"name": "Clothes", "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": .75}}],
        "animations": clips, "accessors": access, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    blob += b"\0" * (-len(blob) % 4)
    file = os.path.join(os.path.dirname(os.path.abspath(__file__)), "walker.glb")
    with open(file, "wb") as o:
        o.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)))
        o.write(struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    print(len(p), "corners,", len(tri), "triangles,", os.path.getsize(file) // 1024, "KB")


main()
