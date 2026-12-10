#!/usr/bin/env bash
# Runs the web-parity integration flows on an iOS simulator against the LOCAL API through the fake proxy.
# Needs: local Mongo (replica set) + Redis, the API built (npm run build) and its .env.local.
#   API_DIR=../edudeen_api SIM=<simulator-id> integration_test/run_web_parity_flows.sh
set -euo pipefail
API_DIR="${API_DIR:?set API_DIR to the edudeen_api folder}"
SIM="${SIM:?set SIM to an iOS simulator id}"
ENVF="$API_DIR/.env.local"
val() { grep -E "^$1=" "$ENVF" | head -1 | cut -d= -f2-; }
export API_ENV_FILE="$ENVF"
SHOT_DIR="${SHOT_DIR:-build/flow_shots}"; export SHOT_DIR
curl -sf http://127.0.0.1:3099/ >/dev/null || { echo "Local API is not running on 3099 (node scripts/start-local.mjs)"; exit 1; }
node integration_test/tools/fake_proxy.mjs & PROXY=$!
trap 'curl -s "http://127.0.0.1:3098/__fake/device-code-required?on=0" >/dev/null 2>&1 || true; kill $PROXY 2>/dev/null || true' EXIT
sleep 1
flutter drive --driver=test_driver/integration_test.dart --target=integration_test/web_parity_flows_test.dart -d "$SIM" \
  --dart-define=API_BASE_URL=http://localhost:3098 \
  --dart-define=SEED_BUYER_PASSWORD="$(val SEED_BUYER_PASSWORD)" \
  --dart-define=SEED_DEMO_SELLER_PASSWORD="$(val SEED_DEMO_SELLER_PASSWORD)"
