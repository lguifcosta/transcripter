#!/usr/bin/env bash
set -euo pipefail

# whisper_install_and_transcribe.sh
# Uso: ./whisper_install_and_transcribe.sh arquivo_audio [modelo]
# Ex:  ./whisper_install_and_transcribe.sh audio1.mp3 ggml-large-v3.bin

LOCAL=$(pwd)
AUDIO="$1"
MODEL_NAME="${2:-ggml-base.bin}" # default multilingual base model

# caminhos
BASE="$HOME/whisper.cpp"
MODEL_DIR="$BASE/models"
MODEL="$MODEL_DIR/$MODEL_NAME"
WHISPER_BIN="$BASE/build/bin/whisper-cli"

# tempo limite para downloads (segundos)
DL_TIMEOUT=600

# ---------- helpers ----------
err() {
  printf "ERROR: %s\n" "$1" >&2
  exit 1
}
info() { printf ">> %s\n" "$1"; }

detect_distro() {
  if [ -f /etc/os-release ]; then
    . /etc/os-release
    # prefer ID_LIKE when present (maps to family), fallback to ID
    printf "%s" "${ID_LIKE:-$ID}"
  else
    printf "unknown"
  fi
}

# retorna 0 se comando NÃO existe
missing_cmd() {
  command -v "$1" >/dev/null 2>&1 || return 0
  return 1
}

# instala pacote(s) conforme distro
install_pkgs() {
  local distro="$1"
  shift
  local pkgs="$*"
  case "$distro" in
  debian* | ubuntu*)
    sudo apt-get update -y
    sudo apt-get install -y $pkgs
    ;;
  fedora*)
    sudo dnf install -y $pkgs
    ;;
  arch*)
    sudo pacman -Sy --noconfirm $pkgs
    ;;
  opensuse* | suse*)
    sudo zypper refresh
    sudo zypper install -y $pkgs
    ;;
  alpine*)
    sudo apk add --no-cache $pkgs
    ;;
  *)
    err "Distro não suportada automaticamente: $distro. Instale manualmente: git ffmpeg cmake make gcc g++ wget"
    ;;
  esac
}

# ---------- checagem mínima ----------
if [ ! -f "$AUDIO" ]; then
  err "arquivo não encontrado: $AUDIO"
fi

DISTRO_RAW="$(detect_distro)"
info "distro detectada: $DISTRO_RAW"

# mapeia pacotes por distro (nomes usados nos repositórios)
case "$DISTRO_RAW" in
*debian* | *ubuntu*)
  PKGS="git ffmpeg cmake build-essential wget"
  ;;
*fedora*)
  PKGS="git ffmpeg cmake gcc-c++ make wget"
  ;;
*arch*)
  PKGS="git ffmpeg cmake base-devel wget"
  ;;
*opensuse* | *suse*)
  PKGS="git ffmpeg cmake gcc-c++ make wget"
  ;;
*alpine*)
  PKGS="git ffmpeg cmake build-base wget"
  ;;
*)
  PKGS="git ffmpeg cmake make gcc g++ wget"
  ;;
esac

# checa quais comandos estão faltando e instala apenas os pacotes necessários
MISSING_CMDS=()
for c in git ffmpeg cmake make wget; do
  if missing_cmd "$c"; then
    MISSING_CMDS+=("$c")
  fi
done

if [ ${#MISSING_CMDS[@]} -ne 0 ]; then
  info "dependências faltando: ${MISSING_CMDS[*]}"
  # tenta instalar mapeando para o grupo PKGS
  install_pkgs "$DISTRO_RAW" $PKGS
else
  info "dependências presentes"
fi

# ---------- clone / valida whisper.cpp ----------
if [ -d "$BASE" ]; then
  # se existir mas sem CMakeLists.txt (modelo-only), remove e reclona
  if [ ! -f "$BASE/CMakeLists.txt" ]; then
    info "diretório $BASE inválido (sem CMakeLists.txt). removendo e reclonando."
    rm -rf "$BASE"
  fi
fi

if [ ! -d "$BASE" ]; then
  info "clonando whisper.cpp..."
  git clone https://github.com/ggerganov/whisper.cpp "$BASE"
else
  info "atualizando whisper.cpp..."
  (cd "$BASE" && git pull --ff-only)
fi

# ---------- build ----------
info "compilando whisper.cpp (Release)..."
cd "$BASE"
mkdir -p build
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build --config Release -j"$(nproc)"

if [ ! -x "$WHISPER_BIN" ]; then
  err "build concluído mas binário não encontrado ou não executável: $WHISPER_BIN"
fi

# ---------- modelo ----------
mkdir -p "$MODEL_DIR"
if [ ! -f "$MODEL" ]; then
  info "baixando modelo padrão: $MODEL_NAME (pode ser grande)..."
  # tenta wget, fallback para curl
  if command -v wget >/dev/null 2>&1; then
    wget --timeout=20 --tries=3 --read-timeout=20 -O "$MODEL" "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/$MODEL_NAME"
  elif command -v curl >/dev/null 2>&1; then
    curl -L --retry 3 --max-time $DL_TIMEOUT -o "$MODEL" "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/$MODEL_NAME"
  else
    err "nem wget nem curl disponíveis para baixar modelo"
  fi
else
  info "modelo já existe: $MODEL_NAME"
fi

# ---------- conversão WAV ----------
TMP_WAV="$(mktemp --suffix=.wav)"
info "convertendo para WAV temporário: $TMP_WAV"
info "acessando o arquivo origial : $AUDIO"
ffmpeg -y -i "$LOCAL/$AUDIO" -ar 16000 -ac 1 -c:a pcm_s16le "$TMP_WAV"

# ---------- transcrição ----------
OUT_DIR="$(dirname "$AUDIO")"
BASE_NAME="$(basename "$AUDIO")"
OUT_PREFIX="$LOCAL/${BASE_NAME%.*}"

info "rodando whisper-cli (língua: pt). Logs serão mostrados..."
# não suprimir saída — se falhar exibe motivo
"$WHISPER_BIN" \
  -m "$MODEL" \
  -f "$TMP_WAV" \
  -l pt \
  -otxt \
  -of "$OUT_PREFIX"

RC=$?
rm -f "$TMP_WAV"

if [ $RC -eq 0 ]; then
  info "transcrição finalizada: ${OUT_PREFIX}.txt"
  exit 0
else
  err "whisper-cli retornou código $RC"
fi
