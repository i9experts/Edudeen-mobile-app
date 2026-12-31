#!/usr/bin/env bash
# Final-gaps flows on an iOS simulator against the LOCAL API only.
# Needs: local Mongo (replica set) + Redis, the API running (node scripts/start-local.mjs, port 3099),
# the media stand-in (node integration_test/tools/dec29_media.mjs, port 3098) and a booted simulator.
#   API_DIR=../edudeen_api SIM=<simulator-id> integration_test/run_dec29_flows.sh
set -euo pipefail
API_DIR="${API_DIR:?set API_DIR to the edudeen_api folder}"
SIM="${SIM:?set SIM to an iOS simulator id}"
val() { grep -E "^$1=" "$API_DIR/.env.local" | head -1 | cut -d= -f2-; }
mkdir -p build/flow_shots
API_DIR="$API_DIR" node integration_test/tools/final_gaps_seed.mjs build/flow_shots/gap-ids.json
flutter test integration_test/final_gaps_flows_test.dart -d "$SIM" \
  --dart-define=API_BASE_URL=http://localhost:3099 \
  --dart-define=SEED_BUYER_PASSWORD="$(val SEED_BUYER_PASSWORD)" \
  --dart-define=SEED_DEMO_SELLER_PASSWORD="$(val SEED_DEMO_SELLER_PASSWORD)" \
  --dart-define=SEED_IDS_B64="$(base64 < build/flow_shots/gap-ids.json | tr -d '\n')" 2>&1 | tee build/flow_shots/gaps-sim.log
