#!/usr/bin/env bash
set -euo pipefail

HERMES_DIR="$HOME/HermesQuokkaDock"

cd "$HERMES_DIR"

echo "🚀 Starting Hermes Dashboard..."
docker compose up -d dashboard

echo
echo "✅ Hermes Dashboard is running."
echo "🌐 Open: http://localhost:9119"
echo

echo "📦 Current containers:"
docker compose ps

echo
read -rp "Do you want to start Hermes CLI now? [y/N] " answer

case "$answer" in
  [yY][eE][sS]|[yY])
    echo
    echo "🧠 Starting Hermes CLI..."
    docker compose run --rm hermes hermes
    ;;
  *)
    echo
    echo "Dashboard is running. You can start CLI later with:"
    echo "  cd ~/HermesQuokkaDock"
    echo "  docker compose run --rm hermes hermes"
    ;;
esac
