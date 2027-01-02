#!/bin/sh
# тело удара: ./run.sh папка [--fbx]. PY: python с bpy, numpy, scipy, pillow
set -e
cd "$(dirname "$0")"; PY=${PY:-python3}
[ -f "$1/Hodrek.blend" ] || $PY model.py "$1"
MOVES=$PWD $PY ../../azure/blender/hero.py "$1" Hodrek $2
