#!/bin/sh
# Installe Pose ta teuf : prépare Python à côté du projet, puis pose les questions.
set -e
cd "$(dirname "$0")"
[ -d .venv ] || python3 -m venv .venv
.venv/bin/python -m pip install --quiet -r requirements.txt
.venv/bin/python teuf.py "$@"
