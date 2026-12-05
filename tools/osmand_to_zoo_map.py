"""Convert an OsmAnd export (.osf) of a zoo walk into Zumo map data.

Usage:
    python tools/osmand_to_zoo_map.py <export.osf> [--overwrite-gis]

Writes:
    mobile/assets/zoo_map.json     zoo outline + walked paths (drawn by the app)
    backend/.../V*__load_surveyed_locations.sql   named points as map_locations
    map-data/*.geojson             the same data as GIS layers (open in QGIS)

map-data/ files are only created when missing, so edits made in QGIS are
kept. Once map-data/zoo_paths.geojson exists, the app's paths are taken from
it (as edited) instead of the GPS track. Pass --overwrite-gis to start over
from the GPS recording.

Only the standard library is used.
"""

import argparse
import io
import json
import math
import xml.etree.ElementTree as ET
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ASSET = ROOT / "mobile" / "assets" / "zoo_map.json"
GEOJSON_DIR = ROOT / "map-data"
MIGRATION = (
    ROOT / "backend" / "src" / "main" / "resources" / "db" / "migration"
    / "V20261205_3__load_surveyed_locations.sql"
)

NS = {"g": "http://www.topografix.com/GPX/1/1"}
BOUNDARY_MARGIN_M = 30  # how far the outline extends past the walked area
PATH_TOLERANCE_M = 2  # path simplification
MIN_STEP_M = 2.5  # drop GPS jitter while standing still
SMOOTH_WINDOW = 7  # moving-average window (points) to calm GPS wobble
ROUND_PASSES = 2  # Chaikin passes to round off corners

# Spelling fixes / translations for names typed on the phone.
NAMES = {
    "Aquarium entry": "Aquarium entrance",
    "Bords entrance": "Bird aviary entrance",
    "Birds exit": "Bird aviary exit",
    "Black Swarm": "Black swan",
    "Orix gawaya": "Oryx",
    "Blue and yellow macow / Scarlet macaw": "Blue-and-yellow macaw / Scarlet macaw",
    "Butterfly Entrance": "Butterfly park entrance",
    "Butterfly exit": "Butterfly park exit",
    "Exotic birdawiary": "Exotic bird aviary entrance",
    "Exotic bird out": "Exotic bird aviary exit",
    "Brow bear": "Brown bear",
    "Bird entrance": "Bird aviary 2 entrance",
    "Bird exit": "Bird aviary 2 exit",
    "දියබල්ලා": "Otter",  # දියබල්ලා
    "මියර්කැට්": "Meerkat",  # මියර්කැට්
    "ring tailed lemur": "Ring-tailed lemur",
    "White toque monkey": "Toque macaque",
    "Hippapotemus": "Hippopotamus",
    "Nilgai/Hog deer/Muntiacus muntjac": "Nilgai / Hog deer / Muntjac",
    "hamadryadbaboon": "Hamadryas baboon",
    "Chimpanse": "Chimpanzee",
    "Chimpanse 2": "Chimpanzee",
    "Brahminy kite/mountain hawk eagle": "Brahminy kite / Mountain hawk-eagle",
    "CHILDERN PARK": "Children's park",
    "emu": "Emu",
    "Casswory 2": "Cassowary",
    "Benetts wallaby": "Bennett's wallaby",
    "Scimtar oryx": "Scimitar oryx",
    "Cheep": "Sheep",
    "Doneky": "Donkey",
    "Snake entrance": "Snake house entrance",
    "bird entrance": "Bird aviary 3 entrance",
    "BIRD EXIT": "Bird aviary 3 exit",
    "Swarm": "Swan",
    "Black jaguar/jaguar": "Jaguar / Black jaguar",
    "Lama": "Llama",
    "Exit": "Zoo exit",
}

TYPES = {
    "Sitting area": "REST_AREA",
    "Viewpoint": "LANDMARK",
    "Children's park": "LANDMARK",
    "Animal hospital": "LANDMARK",
    "Zoo exit": "EXIT",
}


def to_xy(lat, lon, lat0):
    """Project to metres around lat0 (fine at zoo scale)."""
    k = 111_320.0
    return lon * k * math.cos(math.radians(lat0)), lat * k


def to_latlon(x, y, lat0):
    k = 111_320.0
    return y / k, x / (k * math.cos(math.radians(lat0)))


def convex_hull(points):
    pts = sorted(set(points))
    if len(pts) < 3:
        return pts

    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])

    lower, upper = [], []
    for p in pts:
        while len(lower) >= 2 and cross(lower[-2], lower[-1], p) <= 0:
            lower.pop()
        lower.append(p)
    for p in reversed(pts):
        while len(upper) >= 2 and cross(upper[-2], upper[-1], p) <= 0:
            upper.pop()
        upper.append(p)
    return lower[:-1] + upper[:-1]


def buffered_hull(xy, margin):
    hull = convex_hull(xy)
    ring = [
        (x + margin * math.cos(a), y + margin * math.sin(a))
        for x, y in hull
        for a in (i * math.pi / 12 for i in range(24))
    ]
    return convex_hull(ring)


def drop_jitter(points, min_step):
    """Keep a point only once we have moved min_step metres from the last one."""
    kept = [points[0]]
    for p in points[1:]:
        if math.hypot(p[0] - kept[-1][0], p[1] - kept[-1][1]) >= min_step:
            kept.append(p)
    if kept[-1] != points[-1]:
        kept.append(points[-1])
    return kept


def moving_average(points, window):
    half = window // 2
    out = []
    for i in range(len(points)):
        lo, hi = max(0, i - half), min(len(points), i + half + 1)
        chunk = points[lo:hi]
        out.append((sum(p[0] for p in chunk) / len(chunk),
                    sum(p[1] for p in chunk) / len(chunk)))
    out[0], out[-1] = points[0], points[-1]  # keep the real ends
    return out


def round_corners(points, passes):
    """Chaikin corner cutting: each pass replaces corners with gentle curves."""
    for _ in range(passes):
        if len(points) < 3:
            break
        out = [points[0]]
        for (x1, y1), (x2, y2) in zip(points, points[1:]):
            out.append((0.75 * x1 + 0.25 * x2, 0.75 * y1 + 0.25 * y2))
            out.append((0.25 * x1 + 0.75 * x2, 0.25 * y1 + 0.75 * y2))
        out.append(points[-1])
        points = out
    return points


def smooth_path(points):
    points = drop_jitter(points, MIN_STEP_M)
    points = moving_average(points, SMOOTH_WINDOW)
    points = simplify(points, PATH_TOLERANCE_M)
    return round_corners(points, ROUND_PASSES)


def simplify(points, tol):
    """Douglas-Peucker on projected points."""
    if len(points) < 3:
        return points
    (x1, y1), (x2, y2) = points[0], points[-1]
    dx, dy = x2 - x1, y2 - y1
    norm = math.hypot(dx, dy) or 1e-9
    best, idx = 0.0, 0
    for i in range(1, len(points) - 1):
        x0, y0 = points[i]
        d = (abs(dy * x0 - dx * y0 + x2 * y1 - y2 * x1) / norm
             if math.hypot(dx, dy) else math.hypot(x0 - x1, y0 - y1))
        if d > best:
            best, idx = d, i
    if best <= tol:
        return [points[0], points[-1]]
    return simplify(points[: idx + 1], tol)[:-1] + simplify(points[idx:], tol)


def read_gpx(osf_path):
    with zipfile.ZipFile(osf_path) as z:
        name = next(n for n in z.namelist() if n.endswith(".gpx"))
        return ET.parse(io.BytesIO(z.read(name))).getroot()


def sql_str(s):
    return "'" + s.replace("'", "''") + "'"


def read_geojson_paths(path):
    """LineStrings from a GeoJSON file, as lists of (lat, lon). Skips empty ones."""
    doc = json.loads(path.read_text(encoding="utf-8"))
    paths = []
    for feature in doc["features"]:
        geom = feature.get("geometry") or {}
        lines = {"LineString": [geom.get("coordinates")],
                 "MultiLineString": geom.get("coordinates")}.get(geom.get("type"), [])
        for line in lines:
            if line and len(line) >= 2:
                paths.append([(c[1], c[0]) for c in line])
    return paths


def write_geojson(waypoints, boundary, paths, segments, source, overwrite):
    """GIS layers (WGS 84, lon/lat order) that QGIS can open and edit."""
    lonlat = lambda p: [round(p[1], 7), round(p[0], 7)]

    def collection(name, features):
        return {
            "type": "FeatureCollection",
            "name": name,
            "crs": {"type": "name",
                    "properties": {"name": "urn:ogc:def:crs:OGC:1.3:CRS84"}},
            "features": features,
        }

    ring = [lonlat(p) for p in boundary]
    ring.append(ring[0])
    layers = {
        "zoo_locations": [
            {"type": "Feature",
             "properties": {"id": i, "name": n, "type": t,
                            "original_name": raw, "source": source},
             "geometry": {"type": "Point", "coordinates": lonlat((la, lo))}}
            for i, (n, t, la, lo, raw) in enumerate(waypoints, 1)
        ],
        "zoo_paths": [
            {"type": "Feature", "properties": {"id": i, "source": source},
             "geometry": {"type": "LineString",
                          "coordinates": [lonlat(p) for p in path]}}
            for i, path in enumerate(paths, 1)
        ],
        "zoo_boundary": [
            {"type": "Feature", "properties": {"name": "Dehiwala Zoo"},
             "geometry": {"type": "Polygon", "coordinates": [ring]}}
        ],
        "zoo_gps_track_raw": [
            {"type": "Feature", "properties": {"segment": i, "source": source},
             "geometry": {"type": "LineString",
                          "coordinates": [lonlat(p) for p in seg]}}
            for i, seg in enumerate(segments, 1) if len(seg) >= 2
        ],
    }

    GEOJSON_DIR.mkdir(exist_ok=True)
    for name, features in layers.items():
        target = GEOJSON_DIR / f"{name}.geojson"
        if target.exists() and not overwrite:
            print(f"kept {target.relative_to(ROOT)} (may hold QGIS edits)")
            continue
        target.write_text(
            json.dumps(collection(name, features), ensure_ascii=False, indent=1)
            + chr(10),
            encoding="utf-8",
        )


def main(osf_path, overwrite_gis=False):
    gpx = read_gpx(osf_path)

    waypoints = []
    for w in gpx.findall("g:wpt", NS):
        raw = w.find("g:name", NS).text.strip()
        name = NAMES.get(raw, raw[:1].upper() + raw[1:])
        waypoints.append(
            (name, TYPES.get(name, "ENCLOSURE"),
             float(w.get("lat")), float(w.get("lon")), raw)
        )

    segments = [
        [(float(p.get("lat")), float(p.get("lon")))
         for p in seg.findall("g:trkpt", NS)]
        for seg in gpx.findall(".//g:trkseg", NS)
    ]

    all_pts = [p for s in segments for p in s] + [(w[2], w[3]) for w in waypoints]
    lat0 = sum(p[0] for p in all_pts) / len(all_pts)

    xy = [to_xy(la, lo, lat0) for la, lo in all_pts]
    boundary = [to_latlon(x, y, lat0) for x, y in buffered_hull(xy, BOUNDARY_MARGIN_M)]

    paths = []
    for seg in segments:
        sxy = smooth_path([to_xy(la, lo, lat0) for la, lo in seg])
        if len(sxy) >= 2:
            paths.append([to_latlon(x, y, lat0) for x, y in sxy])

    edited_paths = GEOJSON_DIR / "zoo_paths.geojson"
    if edited_paths.exists() and not overwrite_gis:
        paths = read_geojson_paths(edited_paths)
        print(f"paths from {edited_paths.relative_to(ROOT)} (QGIS)")

    r6 = lambda p: [round(p[0], 6), round(p[1], 6)]
    ASSET.parent.mkdir(parents=True, exist_ok=True)
    ASSET.write_text(json.dumps({
        "source": Path(osf_path).name,
        "boundary": [r6(p) for p in boundary],
        "paths": [[r6(p) for p in path] for path in paths],
    }, separators=(",", ":")) + "\n", encoding="utf-8")

    rows = ",\n".join(
        f"({sql_str(n)}, {sql_str(t)}, {la:.6f}, {lo:.6f}, TRUE)"
        for n, t, la, lo, _ in waypoints
    )
    MIGRATION.write_text(
        "-- Generated by tools/osmand_to_zoo_map.py from a GPS walk of the zoo.\n"
        "-- Replaces the placeholder seed rows with surveyed positions.\n"
        "DELETE FROM map_locations\n"
        "WHERE name IN ('Main Entrance', 'Elephant Enclosure', 'Food Court');\n\n"
        "INSERT INTO map_locations (name, type, latitude, longitude, verified) VALUES\n"
        f"{rows};\n",
        encoding="utf-8",
    )

    write_geojson(waypoints, boundary, paths, segments, Path(osf_path).name,
                  overwrite_gis)

    print(f"{len(waypoints)} locations, {len(boundary)} outline points, "
          f"{sum(len(p) for p in paths)} path points "
          f"(from {sum(len(s) for s in segments)})")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("osf", help="OsmAnd export (.osf)")
    parser.add_argument("--overwrite-gis", action="store_true",
                        help="regenerate map-data/ from GPS, discarding QGIS edits")
    args = parser.parse_args()
    main(args.osf, args.overwrite_gis)
