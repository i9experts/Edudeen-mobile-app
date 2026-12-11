#!/usr/bin/env bash
# Screenshots + error check of every LuxeFilterBar screen (buyer + seller) on an iOS simulator, LOCAL API only.
#   API_DIR=../edudeen_api SIM=<simulator-id> integration_test/run_filter_screens.sh
set -euo pipefail
API_DIR="${API_DIR:?set API_DIR to the edudeen_api folder}"
SIM="${SIM:?set SIM to an iOS simulator id}"
ENVF="$API_DIR/.env.local"
val() { grep -E "^$1=" "$ENVF" | head -1 | cut -d= -f2-; }
export API_ENV_FILE="$ENVF"
SHOT_DIR="${SHOT_DIR:-build/filter_shots}"; export SHOT_DIR
curl -sf http://127.0.0.1:3099/ >/dev/null || { echo "Local API is not running on 3099 (node scripts/start-local.mjs)"; exit 1; }
node integration_test/tools/fake_proxy.mjs & PROXY=$!
trap 'kill $PROXY 2>/dev/null || true' EXIT
sleep 1
flutter drive --driver=test_driver/integration_test.dart --target=integration_test/filter_screens_test.dart -d "$SIM" \
  --dart-define=API_BASE_URL=http://localhost:3098 \
  --dart-define=SEED_BUYER_PASSWORD="$(val SEED_BUYER_PASSWORD)" \
  --dart-define=SEED_DEMO_SELLER_PASSWORD="$(val SEED_DEMO_SELLER_PASSWORD)"
