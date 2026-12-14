#!/usr/bin/env bash
set -euo pipefail
mkdir -p "${DOWNLOADS_DIR:-./downloads}"
chmod 777 "${DOWNLOADS_DIR:-./downloads}"
docker compose pull
docker compose up -d
docker compose ps
