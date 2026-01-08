#!/bin/bash
set -e

BIN="$HOME/.local/bin"
mkdir -p "$BIN"

cp transcipt.sh "$BIN/transcript"
chmod +x "$BIN/transcript"

echo "Instalado em $BIN/transcript"
echo "Se não funcionar, adicione ~/.local/bin ao PATH"
