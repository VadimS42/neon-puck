"""Shared Blender helpers for the gear pictures: studio, materials, shapes."""
import math
import bpy
import numpy as np
from mathutils import Vector, bvhtree
from scipy.spatial import Delaunay
from matplotlib.path import Path

PINK, CYAN, GOLD = "#FF4F8B", "#3FD7FF", "#FFC94F"


def lin(h, a=1.0):
    v = [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in v) + (a,)


# --- studio --------------------------------------------------------------
def studio(px=512, samples=96, scale=2.9, aim=(0, 0, 0), elev=18, turn=0, lens_dist=14):
    """Empty scene: an orthographic-ish camera, a warm key, pink and cyan rims."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.samples = samples
    s.cycles.use_denoising = True
    s.cycles.max_bounces = 8
    s.render.film_transparent = True
    s.render.resolution_x = s.render.resolution_y = px
    s.render.image_settings.file_format = "PNG"
    s.render.image_settings.color_mode = "RGBA"
    s.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("w")
    s.world = w
    w.use_nodes = True
    nt = w.node_tree
    bg = nt.nodes.get("Background") or nt.nodes.new("ShaderNodeBackground")
    bg.inputs[0].default_value = lin("#6A5AA0")
    bg.inputs[1].default_value = 0.45
    # Metal mirrors a brighter room than the one that lights everything.
    lp, mx = nt.nodes.new("ShaderNodeLightPath"), nt.nodes.new("ShaderNodeMix")
    mx.inputs[2].default_value, mx.inputs[3].default_value = 0.45, 1.25
    nt.links.new(lp.outputs["Is Glossy Ray"], mx.inputs[0])
    nt.links.new(mx.outputs[0], bg.inputs[1])
    cm = nt.nodes.new("ShaderNodeMix")
    cm.data_type = "RGBA"
    cm.inputs[6].default_value, cm.inputs[7].default_value = lin("#6A5AA0"), lin("#B9B4D2")
    nt.links.new(lp.outputs["Is Glossy Ray"], cm.inputs[0])
    nt.links.new(cm.outputs[2], bg.inputs[0])
    a, e, t = Vector(aim), math.radians(elev), math.radians(turn)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.location = a + Vector((math.sin(t) * math.cos(e), -math.cos(t) * math.cos(e), math.sin(e))) * lens_dist
    look(cam, a)
    cam.data.sensor_width = 36
    cam.data.lens = 36 * lens_dist / scale
    s.collection.objects.link(cam)
    s.camera = cam
    light((-3.2, -4.5, 5.0), 330, "#FFF1E0", 2.6, a)
    light((3.5, -5.0, 1.0), 90, "#CFC6FF", 3.0, a)
    light((-4.4, 2.6, 1.6), 560, "#3FD7FF", 2.2, a)
    light((4.4, 2.4, 2.2), 620, "#FF4F8B", 2.2, a)
    light((0, 1.5, 6), 160, "#FFFFFF", 2.0, a)
    return s


def look(o, at):
    o.rotation_euler = (Vector(at) - o.location).to_track_quat("-Z", "Y").to_euler()


def light(loc, power, color, size, at):
    d = bpy.data.lights.new("l", "AREA")
    d.energy, d.color, d.size = power, lin(color)[:3], size
    o = bpy.data.objects.new("l", d)
    o.location = loc
    look(o, at)
    bpy.context.scene.collection.objects.link(o)


def shoot(path):
    bpy.context.scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)


# --- materials -----------------------------------------------------------
def mat(color, rough=0.4, metal=0.0, glow=0.0, coat=0.0, glass=0.0, sss=0.0, ior=1.45, sheen=0.0, bump=None):
    """bump: (kind, scale, strength) with kind noise, weave or leather."""
    m = bpy.data.materials.new("m")
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    c = lin(color)
    b.inputs["Base Color"].default_value = c
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    b.inputs["IOR"].default_value = ior
    b.inputs["Coat Weight"].default_value = coat
    b.inputs["Coat Roughness"].default_value = 0.06
    b.inputs["Transmission Weight"].default_value = glass
    b.inputs["Sheen Weight"].default_value = sheen
    if sss:
        b.inputs["Subsurface Weight"].default_value = sss
        b.inputs["Subsurface Radius"].default_value = (0.25, 0.09, 0.05)
    if glow:
        b.inputs["Emission Color"].default_value = c
        b.inputs["Emission Strength"].default_value = glow
        if glow > 1:  # neon: the tube's own colour only, no white glare on it
            b.inputs["Base Color"].default_value = (0, 0, 0, 1)
            b.inputs["Specular IOR Level"].default_value = 0
    if bump:
        kind, scale, strength = bump
        co = nt.nodes.new("ShaderNodeTexCoord")
        if kind == "leather":
            t = nt.nodes.new("ShaderNodeTexVoronoi")
        elif kind == "weave":
            t = nt.nodes.new("ShaderNodeTexChecker")
        else:
            t = nt.nodes.new("ShaderNodeTexNoise")
        t.inputs["Scale"].default_value = scale
        nt.links.new(co.outputs["Object"], t.inputs["Vector"])
        n = nt.nodes.new("ShaderNodeBump")
        n.inputs["Strength"].default_value = strength
        n.inputs["Distance"].default_value = 0.02
        nt.links.new(t.outputs[1] if kind == "weave" else t.outputs[0], n.inputs["Height"])
        nt.links.new(n.outputs[0], b.inputs["Normal"])
    return m


def carbon(scale=26):
    """Carbon fibre: a 2x2 twill of two dark greys under clear coat."""
    m = mat("#20232F", 0.32, 0.55, coat=1.0)
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    co = nt.nodes.new("ShaderNodeTexCoord")
    ck = nt.nodes.new("ShaderNodeTexChecker")
    ck.inputs["Scale"].default_value = scale
    ck.inputs["Color1"].default_value = lin("#15171F")
    ck.inputs["Color2"].default_value = lin("#4A5068")
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Rotation"].default_value = (0, 0, math.radians(45))
    # Flatten height so the sides don't break into cubes.
    mp.inputs["Scale"].default_value = (1, 1, 0.7)
    mp.inputs["Location"].default_value = (0.013, 0.017, 0.011)
    nt.links.new(co.outputs["Object"], mp.inputs["Vector"])
    nt.links.new(mp.outputs[0], ck.inputs["Vector"])
    nt.links.new(ck.outputs[0], b.inputs["Base Color"])
    return m


# --- shapes --------------------------------------------------------------
def mesh(verts, faces, m, smooth=True, angle=None):
    me = bpy.data.meshes.new("x")
    me.from_pydata([tuple(map(float, v)) for v in verts], [], [tuple(map(int, f)) for f in faces])
    me.validate()
    me.update()
    o = bpy.data.objects.new("x", me)
    bpy.context.scene.collection.objects.link(o)
    if m:
        me.materials.append(m)
    me.polygons.foreach_set("use_smooth", [smooth] * len(me.polygons))
    if angle:
        me.set_sharp_from_angle(angle=math.radians(angle))
    return o


def rounded(profile, r=0.04, n=5):
    """Round the corners of an (r, z) profile."""
    P = [np.array(p[:2], float) for p in profile]
    out = [P[0]]
    for i in range(1, len(P) - 1):
        a, b, c = P[i - 1], P[i], P[i + 1]
        rr = profile[i][2] if len(profile[i]) > 2 else r
        u, v = a - b, c - b
        lu, lv = np.linalg.norm(u), np.linalg.norm(v)
        k = min(rr, lu * 0.49, lv * 0.49)
        s, e = b + u / lu * k, b + v / lv * k
        for j in range(n + 1):
            t = j / n
            out.append((1 - t) ** 2 * s + 2 * t * (1 - t) * b + t * t * e)
    return out + [P[-1]]


def lathe(profile, m, seg=128, r=0.04, wob=None):
    """Spin an (radius, z) outline round Z. wob(angle, radius, z) -> radius."""
    P = rounded(profile, r)
    V, F = [], []
    for p in P:
        for j in range(seg):
            a = 2 * math.pi * j / seg
            q = wob(a, p[0], p[1]) if wob else p[0]
            V.append((q * math.cos(a), q * math.sin(a), p[1]))
    for i in range(len(P) - 1):
        for j in range(seg):
            k = (j + 1) % seg
            F.append((i * seg + j, i * seg + k, (i + 1) * seg + k, (i + 1) * seg + j))
    o = mesh(V, F, m, angle=50)
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(o.data)
    bm.free()
    return o


def torus(R, r, m, loc=(0, 0, 0), rot=(0, 0, 0), flat=1.0):
    bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, major_segments=128, minor_segments=20, location=loc, rotation=rot)
    o = bpy.context.object
    o.scale.z = flat
    bpy.ops.object.shade_smooth()
    o.data.materials.append(m)
    return o


def ball(loc, r, m, scale=(1, 1, 1), rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=r, location=loc, rotation=rot)
    o = bpy.context.object
    o.scale = scale
    bpy.ops.object.shade_smooth()
    o.data.materials.append(m)
    return o


def tube(pts, r, m, closed=False, smooth=True):
    cu = bpy.data.curves.new("c", "CURVE")
    cu.dimensions = "3D"
    cu.bevel_depth, cu.bevel_resolution = r, 5
    cu.use_fill_caps = True
    sp = cu.splines.new("NURBS" if smooth else "POLY")
    sp.points.add(len(pts) - 1)
    for q, p in zip(sp.points, pts):
        q.co = (*map(float, p), 1)
    sp.use_cyclic_u = closed
    if smooth:
        sp.order_u = min(4, len(pts))
        sp.use_endpoint_u = not closed
        sp.resolution_u = 6
    o = bpy.data.objects.new("c", cu)
    bpy.context.scene.collection.objects.link(o)
    cu.materials.append(m)
    return o


def slab(poly, depth, m, bevel=0.03, loc=(0, 0, 0), rot=(0, 0, 0), holes=()):
    """A flat shape cut from a sheet: poly in x,y; thickness along z."""
    cu = bpy.data.curves.new("s", "CURVE")
    cu.dimensions = "2D"
    cu.fill_mode = "BOTH"
    cu.extrude, cu.bevel_depth, cu.bevel_resolution = depth / 2, bevel, 4
    for ring in [poly, *holes]:
        sp = cu.splines.new("POLY")
        sp.points.add(len(ring) - 1)
        for q, p in zip(sp.points, ring):
            q.co = (float(p[0]), float(p[1]), 0, 1)
        sp.use_cyclic_u = True
    o = bpy.data.objects.new("s", cu)
    o.location, o.rotation_euler = loc, rot
    bpy.context.scene.collection.objects.link(o)
    cu.materials.append(m)
    return o


def star(R, r, k=5, rot=90):
    return [((R if i % 2 == 0 else r) * math.cos(math.radians(rot + i * 180 / k)),
             (R if i % 2 == 0 else r) * math.sin(math.radians(rot + i * 180 / k))) for i in range(2 * k)]


def circle(R, n=96, c=(0, 0)):
    return [(c[0] + R * math.cos(2 * math.pi * i / n), c[1] + R * math.sin(2 * math.pi * i / n)) for i in range(n)]


def heart(s, n=90):
    out = []
    for i in range(n):
        t = 2 * math.pi * i / n
        out.append((s * 16 * math.sin(t) ** 3 / 17, s * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t) + 2) / 17))
    return out


def group(objs, loc=(0, 0, 0), rot=(0, 0, 0), scale=1.0):
    e = bpy.data.objects.new("g", None)
    bpy.context.scene.collection.objects.link(e)
    for o in objs:
        if o.parent is None:
            o.parent = e
    e.location, e.scale = loc, (scale,) * 3
    e.rotation_euler = [math.radians(a) for a in rot]
    return e


# --- things that lie on a surface ---------------------------------------
class Surface:
    """Casts points onto a mesh, so seams and badges follow its curves."""

    def __init__(self, o):
        bpy.context.view_layer.update()
        mw = o.matrix_world
        self.t = bvhtree.BVHTree.FromPolygons([mw @ v.co for v in o.data.vertices], [p.vertices[:] for p in o.data.polygons])

    def front(self, x, z, lift=0.0, y=-6, d=(0, 1, 0)):
        h, n, _, _ = self.t.ray_cast(Vector((x, y, z)), Vector(d))
        if h is None:
            return None
        return h + (n if n.dot(Vector(d)) < 0 else -n) * lift

    def near(self, p, lift=0.0):
        h, n, _, _ = self.t.find_nearest(Vector(p))
        if n.dot(Vector(p) - h) < 0:
            n = -n
        return h + n * lift

    def seam(self, pts, r, m, lift=0.0, dash=None):
        """A tube through 2D (x, z) points; dash=(on, off) makes stitches."""
        P = [np.array(p, float) for p in pts]
        L = [0]
        for a, b in zip(P, P[1:]):
            L.append(L[-1] + np.linalg.norm(b - a))
        at = lambda d: np.array([np.interp(d, L, [p[k] for p in P]) for k in (0, 1)])
        runs = [(0, L[-1])] if not dash else [(d, d + dash[0]) for d in np.arange(0, L[-1] - dash[0], sum(dash))]
        for a, b in runs:
            q = [self.front(*at(d), lift) for d in np.linspace(a, b, max(3, int((b - a) / 0.03)))]
            q = [v for v in q if v is not None]
            if len(q) > 2:
                tube(q, r, m)

    def badge(self, poly, m, lift=0.012, thick=0.03, step=0.022):
        """A filled 2D (x, z) shape laid on the front of the surface."""
        P = np.array(poly, float)
        edge = []
        for a, b in zip(P, np.roll(P, -1, 0)):
            n = max(1, int(np.linalg.norm(b - a) / step))
            edge += [a + (b - a) * i / n for i in range(n)]
        path = Path(P)
        g = np.mgrid[P[:, 0].min():P[:, 0].max():step, P[:, 1].min():P[:, 1].max():step].reshape(2, -1).T
        g = g[path.contains_points(g, radius=0)]
        E = np.array(edge)
        if len(g):
            g = g[np.min(np.linalg.norm(g[:, None] - E[None], axis=2), axis=1) > step * 0.5]
        Q = np.vstack([E, g])
        T = Delaunay(Q).simplices
        T = T[path.contains_points(Q[T].mean(1))]
        V = [self.front(*q, lift) for q in Q]
        keep = [t for t in T if all(V[i] is not None for i in t)]
        o = mesh([v or (0, 0, 0) for v in V], keep, m)
        import bmesh
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if sum(f.normal.y * f.calc_area() for f in bm.faces) > 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces)
        bm.to_mesh(o.data)
        bm.free()
        md = o.modifiers.new("s", "SOLIDIFY")
        md.thickness, md.offset = thick, 1
        return o
