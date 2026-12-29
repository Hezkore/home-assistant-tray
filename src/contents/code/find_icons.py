#!/usr/bin/env python3
"""Finds the drawings of icons by the names that Home Assistant has for them, such as mdi:sofa.

find_icons.py NAME...    prints {"mdi:sofa": "M12.5 7C..."}, with the path of an SVG picture of 24 by 24
"""

import json
import sys
from pathlib import Path

ICONS = Path(__file__).parents[1] / "data/mdi/icons.json"

# A home can have icon sets of its own, which only its web page can draw
UNKNOWN_ICON = "texture-box"


def main() -> None:
    drawings = json.loads(ICONS.read_text())
    print(json.dumps({name: drawings.get(name.partition(":")[2], drawings[UNKNOWN_ICON]) for name in sys.argv[1:]}))


if __name__ == "__main__":
    main()
