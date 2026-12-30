# -*- coding: utf-8 -*-
"""
Build a game-ready KVRB (Vero Beach) environment from OpenStreetMap.

Ouput: assets/models/environment/kvrb_airport.glb
 - single mesh object, a handful of materials (few draw calls)
 - extruded buildings, runway/taxiway/apron ribbons, roads, water, landuse
 - flat ground disc so the aircraft always has a surface
 - local metric frame: X = east, Y = north, Z = up, origin at KVRB reference point

Run: blender -b --python tools/build_kvrb_environment.py
"""
import bpy, bmesh, math, json, os, sys, time
import urllib.request, urllib.parse

_ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ICAO = _ARGS[0] if len(_ARGS) > 0 else "KVRB"
CENTER_LAT = float(_ARGS[1]) if len(_ARGS) > 1 else 27.6556
CENTER_LON = float(_ARGS[2]) if len(_ARGS) > 2 else -80.4179
HALF_KM = float(_ARGS[3]) if len(_ARGS) > 3 else 6.1
CACHED_JSON = _ARGS[4] if len(_ARGS) > 4 else ""
OUT = _ARGS[5] if len(_ARGS) > 5 else os.path.join(os.getcwd(), ICAO + "_env.glb")
HALF_LAT = HALF_KM / 111.0
HALF_LON = HALF_LAT / math.cos(math.radians(CENTER_LAT))
RADIUS_M = min(8500.0, HALF_KM * 1000.0 * 1.35)

R_EARTH = 6378137.0

def merc(lon, lat):
    return (R_EARTH * math.radians(lon),
            R_EARTH * math.log(math.tan(math.pi / 4 + math.radians(lat) / 2)))

OX, OY = merc(CENTER_LON, CENTER_LAT)

def local(lon, lat):
    x, y = merc(lon, lat)
    return (x - OX, y - OY)

def overpass():
    s, w = CENTER_LAT - HALF_LAT, CENTER_LON - HALF_LON
    n, e = CENTER_LAT + HALF_LAT, CENTER_LON + HALF_LON
    tags = ["building", "aeroway", "highway", "railway", "natural", "landuse",
            "leisure", "amenity", "waterway", "area:highway"]
    union = "".join(f'way["{t}"]({s},{w},{n},{e});' for t in tags)
    q = f'[out:json][timeout:300];({union});(._;>;);out body;'
    servers = [
        "https://overpass-api.de/api/interpreter",
        "https://overpass.kumi.systems/api/interpreter",
        "https://lz4.overpass-api.de/api/interpreter",
        "https://overpass.private.coffee/api/interpreter",
    ]
    data = urllib.parse.urlencode({"data": q}).encode()
    last = None
    for url in servers:
        try:
            req = urllib.request.Request(url, data=data,
                                         headers={"User-Agent": "kvrb-game-env-builder/1.0"})
            with urllib.request.urlopen(req, timeout=360) as r:
                txt = r.read().decode("utf-8")
            js = json.loads(txt)
            print("OVERPASS_OK", url, "elements", len(js.get("elements", [])))
            return js
        except Exception as exc:
            last = exc
            print("OVERPASS_FAIL", url, exc)
            time.sleep(2)
    raise last

# material indices
M_GRASS, M_FARM, M_HOUSE, M_COMM, M_IND, M_ASPHALT, M_WATER, M_SAND = range(8)

def make_materials():
    specs = [
        ("Grass",      (0.235, 0.360, 0.150), 1.0, 0.0),
        ("Farmland",   (0.360, 0.310, 0.170), 1.0, 0.0),
        ("Residential",(0.720, 0.690, 0.620), 0.9, 0.0),
        ("Commercial", (0.620, 0.650, 0.670), 0.8, 0.0),
        ("Industrial", (0.520, 0.520, 0.520), 0.9, 0.0),
        ("Asphalt",    (0.115, 0.120, 0.125), 0.95, 0.0),
        ("Water",      (0.055, 0.150, 0.220), 0.15, 0.1),
        ("Sand",       (0.680, 0.620, 0.470), 1.0, 0.0),
    ]
    mats = []
    for name, col, rough, metal in specs:
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        bsdf.inputs["Base Color"].default_value = (*col, 1.0)
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Metallic"].default_value = metal
        mats.append(mat)
    return mats

# ---------------------------------------------------------------- geometry helpers
def rad_clip(pts):
    """Clip a polyline to the RADIUS_M circle around origin."""
    out = []
    for i, (x, y) in enumerate(pts):
        r = math.hypot(x, y)
        if r <= RADIUS_M:
            out.append((x, y))
    return out

def clip_poly_square(pts, half):
    """Clip a closed polygon to the axis-aligned square [-half, half]^2.

    Sutherland-Hodgman. Needed because Overpass returns whole ways, so a
    landuse/water polygon that crosses the query box can have nodes tens of
    kilometres away and would otherwise render as a giant spike.
    """
    def clip_edge(poly, inside, axis, c):
        if not poly:
            return poly
        out = []
        n = len(poly)
        for i in range(n):
            cur = poly[i]
            prev = poly[i - 1]
            ci = inside(cur)
            pi = inside(prev)
            if ci:
                if not pi:
                    out.append(_axis_isect(prev, cur, axis, c))
                out.append(cur)
            elif pi:
                out.append(_axis_isect(prev, cur, axis, c))
        return out

    poly = list(pts)
    poly = clip_edge(poly, lambda p: p[0] >= -half, 0, -half)
    poly = clip_edge(poly, lambda p: p[0] <= half, 0, half)
    poly = clip_edge(poly, lambda p: p[1] >= -half, 1, -half)
    poly = clip_edge(poly, lambda p: p[1] <= half, 1, half)
    return poly

def _axis_isect(a, b, axis, c):
    if axis == 0:
        d = b[0] - a[0]
        t = 0.0 if abs(d) < 1e-9 else (c - a[0]) / d
        return (c, a[1] + t * (b[1] - a[1]))
    d = b[1] - a[1]
    t = 0.0 if abs(d) < 1e-9 else (c - a[1]) / d
    return (a[0] + t * (b[0] - a[0]), c)

def ring_ccw(pts):
    a = 0.0
    for i in range(len(pts)):
        x1, y1 = pts[i]
        x2, y2 = pts[(i + 1) % len(pts)]
        a += x1 * y2 - x2 * y1
    return pts if a >= 0 else list(reversed(pts))

def add_polygon(bm, pts, z, mat, height=0.0):
    if len(pts) < 3:
        return 0
    pts = ring_ccw(pts)
    bottom = [bm.verts.new((x, y, z)) for x, y in pts]
    faces = 0
    if height > 0.05:
        top = [bm.verts.new((x, y, z + height)) for x, y in pts]
        f = bm.faces.new(top)
        f.material_index = mat
        faces += 1
        n = len(pts)
        for i in range(n):
            j = (i + 1) % n
            f = bm.faces.new((bottom[i], bottom[j], top[j], top[i]))
            f.material_index = mat
            faces += 1
    else:
        f = bm.faces.new(bottom)
        f.material_index = mat
        faces += 1
    return faces

def miter_normals(pts):
    normals = []
    n = len(pts)
    for i in range(n):
        if i == 0:
            dx, dy = pts[1][0] - pts[0][0], pts[1][1] - pts[0][1]
            l = math.hypot(dx, dy) or 1.0
            normals.append((dy / l, -dx / l))
            continue
        if i == n - 1:
            dx, dy = pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1]
            l = math.hypot(dx, dy) or 1.0
            normals.append((dy / l, -dx / l))
            continue
        d1x, d1y = pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1]
        d2x, d2y = pts[i + 1][0] - pts[i][0], pts[i + 1][1] - pts[i][1]
        l1 = math.hypot(d1x, d1y) or 1.0
        l2 = math.hypot(d2x, d2y) or 1.0
        nx, ny = (d1y / l1 + d2y / l2), (-d1x / l1 - d2x / l2)
        ln = math.hypot(nx, ny) or 1.0
        normals.append((nx / ln, ny / ln))
    return normals

def add_ribbon(bm, pts, width, z, mat):
    if len(pts) < 2 or width <= 0.0:
        return 0
    normals = miter_normals(pts)
    left, right = [], []
    for (x, y), (nx, ny) in zip(pts, normals):
        h = width * 0.5
        left.append((x + nx * h, y + ny * h))
        right.append((x - nx * h, y - ny * h))
    faces = 0
    for i in range(len(pts) - 1):
        a = bm.verts.new((*left[i], z))
        b = bm.verts.new((*right[i], z))
        c = bm.verts.new((*right[i + 1], z))
        d = bm.verts.new((*left[i + 1], z))
        try:
            f = bm.faces.new((a, b, c, d))
            f.material_index = mat
            faces += 1
        except ValueError:
            pass
    return faces

ROAD_WIDTH = {
    "motorway": 26.0, "trunk": 24.0, "primary": 18.0, "secondary": 14.0,
    "tertiary": 11.0, "residential": 8.5, "unclassified": 8.5,
    "service": 6.0, "living_street": 7.0, "pedestrian": 4.0,
    "footway": 2.0, "path": 2.0, "cycleway": 2.5, "track": 3.5,
    "primary_link": 12.0, "secondary_link": 10.0, "tertiary_link": 9.0,
    "motorway_link": 14.0, "trunk_link": 14.0, "steps": 2.0,
}

def building_height(tags):
    h = None
    try:
        if "height" in tags:
            h = float("".join(c for c in tags["height"].replace(",", ".")
                              if c.isdigit() or c == ".") or 0)
    except Exception:
        h = None
    if not h:
        try:
            if "building:levels" in tags:
                h = float(tags["building:levels"]) * 3.1
        except Exception:
            h = None
    if not h or h <= 0:
        kind = tags.get("building", "")
        if kind in ("house", "detached", "semidetached_house", "terrace", "bungalow",
                    "residential", "apartments", "garage", "garages", "hut", "shed"):
            h = 6.5
        elif kind in ("commercial", "retail", "office", "hotel"):
            h = 10.0
        elif kind in ("industrial", "warehouse", "hangar"):
            h = 12.0
        else:
            h = 7.0
    return max(3.0, min(h, 55.0))

def building_material(tags):
    kind = (tags.get("building") or "") + " " + (tags.get("amenity") or "")
    if any(k in kind for k in ("industrial", "warehouse", "hangar", "factory")):
        return M_IND
    if any(k in kind for k in ("commercial", "retail", "office", "hotel", "supermarket")):
        return M_COMM
    return M_HOUSE

# ---------------------------------------------------------------- build
def main():
    cached = CACHED_JSON
    if cached and os.path.exists(cached):
        with open(cached, "rb") as fh:
            js = json.loads(fh.read().decode("utf-8"))
        print("CACHED_OSM", cached, "elements", len(js.get("elements", [])))
    else:
        js = overpass()
    nodes = {e["id"]: local(e["lon"], e["lat"]) for e in js["elements"] if e["type"] == "node"}
    ways = [e for e in js["elements"] if e["type"] == "way"]

    bpy.ops.wm.read_homefile(use_empty=True)
    mats = make_materials()

    bm = bmesh.new()
    stats = {"buildings": 0, "areas": 0, "roads": 0, "faces": 0}

    # ground disc
    seg = 72
    ring = [(math.cos(a / seg * math.tau) * 13000.0, math.sin(a / seg * math.tau) * 13000.0)
            for a in range(seg)]
    stats["faces"] += add_polygon(bm, ring, -0.30, M_GRASS)

    for w in ways:
        pts = [nodes[n] for n in w.get("nodes", []) if n in nodes]
        if len(pts) < 2:
            continue
        tags = w.get("tags", {})
        closed = pts[0] == pts[-1] and len(pts) >= 4
        if closed:
            pts = pts[:-1]

        # ---- buildings
        if closed and "building" in tags:
            cx = sum(p[0] for p in pts) / len(pts)
            cy = sum(p[1] for p in pts) / len(pts)
            if math.hypot(cx, cy) > RADIUS_M:
                continue
            h = building_height(tags)
            stats["faces"] += add_polygon(bm, pts, -0.05, building_material(tags), h)
            stats["buildings"] += 1
            continue

        # ---- aeroway
        if "aeroway" in tags:
            kind = tags["aeroway"]
            width = 0.0
            try:
                width = float(tags.get("width", "0").replace(",", "."))
            except Exception:
                width = 0.0
            if kind == "runway":
                width = width or 32.0
            elif kind == "taxiway":
                width = width or 20.0
            elif kind == "apron":
                width = 0.0
            elif kind == "helipad":
                width = width or 18.0
            if closed and width <= 0.0:
                cp = clip_poly_square(pts, RADIUS_M)
                if len(cp) >= 3:
                    stats["faces"] += add_polygon(bm, cp, 0.04, M_ASPHALT)
                    stats["areas"] += 1
            elif width > 0.0:
                stats["faces"] += add_ribbon(bm, rad_clip(pts), width, 0.04, M_ASPHALT)
                stats["roads"] += 1
            elif closed:
                cp = clip_poly_square(pts, RADIUS_M)
                if len(cp) >= 3:
                    stats["faces"] += add_polygon(bm, cp, 0.04, M_ASPHALT)
                    stats["areas"] += 1
            continue

        # ---- water
        if tags.get("natural") == "water" or tags.get("waterway") == "riverbank":
            if closed:
                cp = clip_poly_square(pts, RADIUS_M)
                if len(cp) >= 3:
                    stats["faces"] += add_polygon(bm, cp, -0.08, M_WATER)
                    stats["areas"] += 1
            continue

        # ---- beach / sand
        if tags.get("natural") == "beach" and closed:
            cp = clip_poly_square(pts, RADIUS_M)
            if len(cp) >= 3:
                stats["faces"] += add_polygon(bm, cp, -0.06, M_SAND)
                stats["areas"] += 1
            continue

        # ---- landuse / leisure / amenity greens
        if closed:
            lu = tags.get("landuse", "")
            nat = tags.get("natural", "")
            amen = tags.get("amenity", "")
            lei = tags.get("leisure", "")
            mat = None
            if lu in ("farmland", "farmyard", "orchard", "vineyard", "meadow", "allotments"):
                mat = M_FARM
            elif lu in ("forest", "grass", "recreation_ground", "village_green", "cemetery") \
                    or nat in ("wood", "scrub", "grassland", "heath") \
                    or lei in ("park", "garden", "pitch", "golf_course", "playground"):
                mat = M_GRASS
            elif lu in ("industrial", "commercial", "retail") or amen == "parking":
                mat = M_ASPHALT
            elif lu in ("residential", "construction", "quarry", "landfill"):
                mat = M_FARM if lu in ("construction", "quarry", "landfill") else M_GRASS
            if mat is not None:
                cp = clip_poly_square(pts, RADIUS_M)
                if len(cp) >= 3:
                    stats["faces"] += add_polygon(bm, cp, -0.02, mat)
                    stats["areas"] += 1
            continue

        # ---- roads / railways
        if "highway" in tags or "railway" in tags:
            if "highway" in tags:
                width = ROAD_WIDTH.get(tags["highway"], 6.0)
                if tags["highway"] in ("footway", "path", "cycleway", "steps", "pedestrian", "track"):
                    continue
            else:
                width = 3.2
            clipped = rad_clip(pts)
            stats["faces"] += add_ribbon(bm, clipped, width, 0.02, M_ASPHALT)
            stats["roads"] += 1

    mesh = bpy.data.meshes.new(ICAO + "_environment")
    bm.to_mesh(mesh)
    bm.free()
    mesh.validate()

    for m in mats:
        mesh.materials.append(m)

    obj = bpy.data.objects.new(ICAO + "_environment", mesh)
    bpy.context.scene.collection.objects.link(obj)

    print("STATS", stats)
    print("MESH verts", len(mesh.vertices), "polygons", len(mesh.polygons))

    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB",
                              export_apply=True, export_yup=True,
                              use_selection=False, export_cameras=False,
                              export_lights=False)
    print("EXPORTED", OUT, os.path.getsize(OUT), "bytes")

main()
