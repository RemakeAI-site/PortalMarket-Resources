#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1
mkdir -p scripts qa
python tools/chart.py > qa/chart.log
python tools/update_routes.py
python tools/finish.py
python tools/build.py > qa/bake.log
tools/gd.sh -s res://tools/pack.gd
tools/gd.sh -s res://tools/smoke.gd
