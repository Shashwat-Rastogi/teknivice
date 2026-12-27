#!/usr/bin/env bash
# capture.sh <chemin et préfixe des images> <nombre> <pause> : seulement la fenêtre du jeu
ici=$(cd "$(dirname "$0")" && pwd)
while IFS='=' read -r k v; do case $k in DISPLAY|XAUTHORITY) export "$k=$v";; esac; done < <(systemctl --user show-environment)
ID=$(python3 "$ici/fenetre.py" | head -1 | cut -d' ' -f1); [ -n "$ID" ] || { echo "pas de fenêtre de jeu"; exit 1; }
for i in $(seq 1 $2); do ffmpeg -v error -y -f x11grab -window_id $ID -i "$DISPLAY" -frames:v 1 -vf scale=1280:-1 "$1_$i.jpg"; sleep $3; done
