import json
import sys
import tomllib
from pathlib import Path

spec = tomllib.loads(Path("gizlet.toml").read_text())
manifest = {key: spec[key] for key in (
    "id", "name", "version", "runtime", "color", "description", "descriptions", "icon",
)}
manifest.update(schema=1, **spec["packages"][0])
Path(sys.argv[1]).write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n")
