#!/usr/bin/env bash
# Télécharge libmpv et ses deux dépendances manquantes (Debian/Ubuntu) dans
# linux/third_party/libmpv/lib afin que le bundle Linux fonctionne sans
# installation système. Les fichiers sont exclus de git.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST_DIR="$ROOT_DIR/linux/third_party/libmpv/lib"

if [[ -f "$DEST_DIR/libmpv.so.2" ]]; then
  echo "libmpv déjà présent dans $DEST_DIR"
  exit 0
fi

if ! command -v apt-get >/dev/null 2>&1 || ! command -v dpkg-deb >/dev/null 2>&1; then
  echo "apt-get/dpkg-deb introuvables." >&2
  echo "Installe libmpv avec le gestionnaire de paquets de ta distribution, par exemple :" >&2
  echo "  sudo apt install libmpv2" >&2
  exit 1
fi

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT
cd "$WORK_DIR"

echo "Téléchargement de libmpv2, libsixel1 et libxpresent1…"
apt-get download libmpv2 libsixel1 libxpresent1
for archive in ./*.deb; do
  dpkg-deb -x "$archive" extracted
done

mkdir -p "$DEST_DIR"
find extracted -name '*.so*' -exec cp -a {} "$DEST_DIR" \;

# Certaines extractions ne conservent pas les liens symboliques : on les recrée
# pour que le chargeur dynamique trouve `libmpv.so.2`, etc.
cd "$DEST_DIR"
for real in libmpv.so.*.* libsixel.so.*.* libXpresent.so.*.*; do
  [[ -e "$real" ]] || continue
  short="${real%.*}"
  [[ -e "$short" ]] || ln -s "$real" "$short"
done

echo "Bibliothèques installées dans $DEST_DIR"
ls -1 "$DEST_DIR"
