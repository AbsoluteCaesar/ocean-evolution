#!/usr/bin/env bash
set -euo pipefail

REPO_URL="https://github.com/AbsoluteCaesar/ocean-evolution/raw/linux-build/OceanEvolution-Linux-x86_64.tar.gz"
INSTALL_ROOT="${HOME}/Games"
INSTALL_DIR="${INSTALL_ROOT}/OceanEvolution-Linux"
TMP_ARCHIVE="$(mktemp /tmp/OceanEvolution-Linux.XXXXXX.tar.gz)"

cleanup() {
  rm -f "${TMP_ARCHIVE}"
}
trap cleanup EXIT

echo "=== Глубины: Эволюция v2.0 — установка / обновление Linux-версии ==="
mkdir -p "${INSTALL_ROOT}"

echo "[1/3] Скачивание игры (~30 МБ)..."
if command -v curl >/dev/null 2>&1; then
  curl -fL --progress-bar "${REPO_URL}" -o "${TMP_ARCHIVE}"
elif command -v wget >/dev/null 2>&1; then
  wget --show-progress -O "${TMP_ARCHIVE}" "${REPO_URL}"
else
  echo "Ошибка: не найден curl или wget. Скачай архив вручную:"
  echo "  ${REPO_URL}"
  exit 1
fi

echo "[2/3] Распаковка в ${INSTALL_DIR}..."
rm -rf "${INSTALL_DIR}"
tar -xzf "${TMP_ARCHIVE}" -C "${INSTALL_ROOT}"
chmod +x "${INSTALL_DIR}/ocean_evolution.x86_64" \
         "${INSTALL_DIR}/Play_OceanEvolution.sh" \
         "${INSTALL_DIR}/install_desktop_shortcut.sh"

echo "[3/3] Создание ярлыка на рабочем столе и в меню приложений..."
"${INSTALL_DIR}/install_desktop_shortcut.sh" || true

echo ""
echo "Запуск «Глубины: Эволюция»..."
exec "${INSTALL_DIR}/Play_OceanEvolution.sh"
