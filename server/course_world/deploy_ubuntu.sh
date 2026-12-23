#!/usr/bin/env bash
# Turnkey, idempotent Ubuntu deployment script for the SMMNE Course World API v1 server.
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/MegaCeleste/SMM-NeosEngine/master/server/course_world/deploy_ubuntu.sh | sudo bash
#
# Optional environment variable overrides:
#   REPO_URL     (default: https://github.com/MegaCeleste/SMM-NeosEngine.git)
#   INSTALL_DIR  (default: /opt/smmne)
#   DB_PATH      (default: /var/lib/smmne/course_world.db)
#   PORT         (default: 8765)
#   HOST         (default: 0.0.0.0)
#   READ_ONLY    (default: 0; set to 1 to disable uploads)
set -euo pipefail

REPO_URL="${REPO_URL:-https://github.com/MegaCeleste/SMM-NeosEngine.git}"
INSTALL_DIR="${INSTALL_DIR:-/opt/smmne}"
DB_PATH="${DB_PATH:-/var/lib/smmne/course_world.db}"
PORT="${PORT:-8765}"
HOST="${HOST:-0.0.0.0}"
READ_ONLY="${READ_ONLY:-0}"
SERVICE_NAME="smmne-course-world"
SERVICE_FILE="/etc/systemd/system/${SERVICE_NAME}.service"

if [ "$(id -u)" -ne 0 ]; then
    echo "[deploy] Please run as root (e.g. via sudo)." >&2
    exit 1
fi

MISSING_PKGS=()
for cmd_name in git python3 curl; do
    if ! command -v "${cmd_name}" >/dev/null 2>&1; then
        MISSING_PKGS+=("${cmd_name}")
    fi
done

if [ "${#MISSING_PKGS[@]}" -gt 0 ]; then
    echo "[deploy] Installing missing packages: ${MISSING_PKGS[*]}"
    apt-get update -qq
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "${MISSING_PKGS[@]}"
fi

DB_DIR="$(dirname "${DB_PATH}")"
mkdir -p "${INSTALL_DIR}" "${DB_DIR}"

SPARSE_PATHS=("server/course_world" "port/data/featured_courses")

if [ -d "${INSTALL_DIR}/.git" ] && git -C "${INSTALL_DIR}" rev-parse --verify HEAD >/dev/null 2>&1; then
    echo "[deploy] Updating existing repository in ${INSTALL_DIR}..."
    git -C "${INSTALL_DIR}" sparse-checkout set --cone "${SPARSE_PATHS[@]}"
    git -C "${INSTALL_DIR}" fetch --depth 1 --quiet origin master
    git -C "${INSTALL_DIR}" checkout -B master FETCH_HEAD >/dev/null
else
    echo "[deploy] Sparse-cloning ${REPO_URL} into ${INSTALL_DIR}..."
    rm -rf "${INSTALL_DIR}"
    git clone --depth 1 --filter=blob:none --sparse --branch master "${REPO_URL}" "${INSTALL_DIR}"
    git -C "${INSTALL_DIR}" sparse-checkout set --cone "${SPARSE_PATHS[@]}"
fi

READ_ONLY_FLAG=""
if [ "${READ_ONLY}" = "1" ]; then
    READ_ONLY_FLAG=" --read-only"
fi

echo "[deploy] Writing systemd unit ${SERVICE_FILE}..."
cat > "${SERVICE_FILE}" <<EOF
[Unit]
Description=SMMNE Course World API v1 Server
After=network.target

[Service]
Type=simple
WorkingDirectory=${INSTALL_DIR}
ExecStart=/usr/bin/python3 ${INSTALL_DIR}/server/course_world/app.py --host ${HOST} --port ${PORT} --db ${DB_PATH} --seed-dir ${INSTALL_DIR}/port/data/featured_courses${READ_ONLY_FLAG}
Restart=on-failure
RestartSec=3

[Install]
WantedBy=multi-user.target
EOF

echo "[deploy] Enabling and starting ${SERVICE_NAME}..."
systemctl daemon-reload
systemctl enable "${SERVICE_NAME}" >/dev/null
systemctl restart "${SERVICE_NAME}"

HEALTH_URL="http://127.0.0.1:${PORT}/api/v1/health"
echo "[deploy] Waiting for health check at ${HEALTH_URL}..."
for _attempt in $(seq 1 10); do
    if RESPONSE="$(curl -fsS --max-time 2 "${HEALTH_URL}" 2>/dev/null)"; then
        echo "[deploy] SUCCESS: ${RESPONSE}"
        echo "[deploy] Service status: $(systemctl is-active "${SERVICE_NAME}")"
        exit 0
    fi
    sleep 1
done

echo "[deploy] ERROR: Health check failed at ${HEALTH_URL}" >&2
systemctl status "${SERVICE_NAME}" --no-pager >&2 || true
exit 1
