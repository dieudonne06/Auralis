#!/usr/bin/env bash
# Compile et lance Auralis sous Linux en pointant vers le libmpv local si présent.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LIB_DIR="$ROOT_DIR/build/linux/x64/debug/bundle/lib"
LOCAL_LIBMPV_DIR="$ROOT_DIR/linux/third_party/libmpv/lib"

cd "$ROOT_DIR"
flutter build linux --debug

if [[ -d "$LOCAL_LIBMPV_DIR" ]]; then
  # Les dépendances de libmpv (libsixel, libXpresent) sont chargées via
  # LD_LIBRARY_PATH, que le RUNPATH du bundle ne couvre pas pour un dlopen.
  mkdir -p "$LIB_DIR"
  cp -a "$LOCAL_LIBMPV_DIR"/. "$LIB_DIR"/
  export LD_LIBRARY_PATH="$LIB_DIR${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
elif ! ldconfig -p 2>/dev/null | grep -q 'libmpv\.so'; then
  echo "libmpv introuvable : lance ./tool/fetch_linux_libmpv.sh ou installe libmpv2." >&2
  exit 1
fi

exec "$ROOT_DIR/build/linux/x64/debug/bundle/auralis" "$@"
