#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIST_DIR="${ROOT_DIR}/dist"
WORK_DIR="${WORK_DIR:-/tmp/edgeone-books-build}"
USE_LOCAL=false

for arg in "$@"; do
  case "$arg" in
    --local) USE_LOCAL=true ;;
    *)
      echo "Unknown option: $arg" >&2
      echo "Usage: $0 [--local]" >&2
      exit 1
      ;;
  esac
done

echo "=== 0. Cleaning ${DIST_DIR} ==="
rm -rf "${DIST_DIR}"
mkdir -p "${DIST_DIR}/finance" "${DIST_DIR}/evolution" "${WORK_DIR}"

clone_fresh() {
  local name="$1"
  local url="$2"
  local dir="${WORK_DIR}/${name}"
  rm -rf "${dir}"
  git clone --depth 1 "${url}" "${dir}"
}

copy_book_assets() {
  local src="$1"
  local dst="$2"
  cp "${src}"/*.html "${dst}/"
  cp -r "${src}/assets" "${dst}/"
  for extra in favicon.svg favicon.ico robots.txt sitemap.xml; do
    if [ -f "${src}/${extra}" ]; then
      cp "${src}/${extra}" "${dst}/"
    fi
  done
}

# 1. Portal
echo "=== 1. Copying portal assets ==="
cp -r "${ROOT_DIR}/portal/." "${DIST_DIR}/"

# 2. finance-to-quant
echo "=== 2. Building finance-to-quant (/finance/) ==="
if [ "${USE_LOCAL}" = true ] && [ -d "${HOME}/self/finance/docs/finance-book" ]; then
  FINANCE_DIR="${HOME}/self/finance"
else
  clone_fresh "finance-to-quant" "https://github.com/chenxuan520/finance-to-quant.git"
  FINANCE_DIR="${WORK_DIR}/finance-to-quant"
  (cd "${FINANCE_DIR}" && python3 docs/finance-book/tools/build_book.py)
fi
FINANCE_SHA="$(git -C "${FINANCE_DIR}" rev-parse HEAD)"
copy_book_assets "${FINANCE_DIR}/docs/finance-book" "${DIST_DIR}/finance"

# 3. earth-life-evolution
echo "=== 3. Building earth-life-evolution (/evolution/) ==="
if [ "${USE_LOCAL}" = true ] && [ -d "${HOME}/self/history/docs/evolution-book" ]; then
  EVOLUTION_DIR="${HOME}/self/history"
else
  clone_fresh "earth-life-evolution" "https://github.com/chenxuan520/earth-life-evolution.git"
  EVOLUTION_DIR="${WORK_DIR}/earth-life-evolution"
  (cd "${EVOLUTION_DIR}" && python3 docs/evolution-book/tools/build_book.py)
fi
EVOLUTION_SHA="$(git -C "${EVOLUTION_DIR}" rev-parse HEAD)"
copy_book_assets "${EVOLUTION_DIR}/docs/evolution-book" "${DIST_DIR}/evolution"

# 4. Write build-meta.json
echo "=== 4. Writing dist/build-meta.json ==="
PORTAL_SHA="$(git -C "${ROOT_DIR}" rev-parse HEAD 2>/dev/null || echo 'local')"
BUILT_AT="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
cat > "${DIST_DIR}/build-meta.json" <<JSON
{
  "builtAt": "${BUILT_AT}",
  "portal": "${PORTAL_SHA}",
  "repos": {
    "finance-to-quant": "${FINANCE_SHA}",
    "earth-life-evolution": "${EVOLUTION_SHA}"
  }
}
JSON

# 5. Verify EdgeOne constraints
echo "=== 5. Verifying output constraints ==="
OVERSIZED="$(find "${DIST_DIR}" -type f -size +25M)"
if [ -n "${OVERSIZED}" ]; then
  echo "Error: found files exceeding EdgeOne 25MB limit:" >&2
  echo "${OVERSIZED}" >&2
  exit 1
fi
FILE_COUNT="$(find "${DIST_DIR}" -type f | wc -l | tr -d ' ')"
if [ "${FILE_COUNT}" -gt 20000 ]; then
  echo "Error: file count (${FILE_COUNT}) exceeds 20,000 limit." >&2
  exit 1
fi
echo "Total files: ${FILE_COUNT}"
du -sh "${DIST_DIR}/finance" "${DIST_DIR}/evolution" "${DIST_DIR}"
cat "${DIST_DIR}/build-meta.json"

if command -v edgeone >/dev/null 2>&1; then
  echo "=== 6. Validating edgeone.json ==="
  (cd "${ROOT_DIR}" && edgeone validate)
fi

echo "Build complete: ${DIST_DIR}"
