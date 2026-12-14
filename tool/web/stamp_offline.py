"""Fill in offline.js after `flutter build web`.

Usage: python3 tool/web/stamp_offline.py build/web

Precaches the page, the app code, the data and the icons, and names the
cache after a hash of everything in the build, so each release gets a fresh
cache. The engine (canvaskit/) has several variants of which a browser loads
one, so it is cached when first used instead of all up front.
"""
import hashlib, json, os, sys

root = sys.argv[1]
files, digest = [], hashlib.sha256()
for dirpath, _, names in sorted(os.walk(root)):
    for name in sorted(names):
        path = os.path.join(dirpath, name)
        rel = os.path.relpath(path, root).replace(os.sep, "/")
        if rel == "offline.js":
            continue
        digest.update(rel.encode())
        digest.update(open(path, "rb").read())
        if not rel.startswith("canvaskit/") and not rel.endswith(".map") and rel != "flutter_service_worker.js":
            files.append(rel)
target = os.path.join(root, "offline.js")
js = open(target, encoding="utf-8").read()
assert "const VERSION = 'dev';" in js and "const PRECACHE = [];" in js, "offline.js already stamped?"
js = js.replace("const VERSION = 'dev';", f"const VERSION = '{digest.hexdigest()[:12]}';")
js = js.replace("const PRECACHE = [];", "const PRECACHE = " + json.dumps(["./"] + files) + ";")
open(target, "w", encoding="utf-8").write(js)
print(f"offline.js: {len(files) + 1} files precached, version {digest.hexdigest()[:12]}")
