#!/bin/sh
# Rebuild after editing glass.frag
cd "$(dirname "$0")" && /usr/lib/qt6/bin/qsb --glsl "100 es,120,150,300 es,330" --hlsl 50 --msl 12 -o glass.frag.qsb glass.frag
