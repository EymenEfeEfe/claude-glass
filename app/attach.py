#!/usr/bin/env python3
# Turns files into message blocks: pictures are sent as pictures, everything else as a path to read.
import base64, json, os, sys

sys.stdout.reconfigure(encoding="utf-8")

KINDS = {".png": "image/png", ".jpg": "image/jpeg", ".jpeg": "image/jpeg", ".gif": "image/gif", ".webp": "image/webp"}
blocks, paths = [], []
for p in sys.argv[1:]:
    kind = KINDS.get(os.path.splitext(p)[1].lower())
    if kind and os.path.getsize(p) < 3_600_000:
        blocks.append({"type": "image", "source": {"type": "base64", "media_type": kind, "data": base64.b64encode(open(p, "rb").read()).decode()}})
        paths.append(p)
    else:
        paths.append(p)
if paths:
    blocks.append({"type": "text", "text": "Attached files:\n" + "\n".join(paths)})
json.dump(blocks, sys.stdout)
