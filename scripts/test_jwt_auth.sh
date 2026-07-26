#!/usr/bin/env bash
# Demonstrates JWT-protected access through the gateway.
#
# Usage: ./scripts/test_jwt_auth.sh
set -euo pipefail

GATEWAY="${GATEWAY_URL:-http://localhost:8080}"

echo "== 1. Public endpoint (no token needed) =="
curl -s -o /dev/null -w "GET /api/public/health -> %{http_code}\n" "$GATEWAY/api/public/health"

echo
echo "== 2. Secure endpoint WITHOUT a token (expect 401) =="
curl -s -o /dev/null -w "GET /api/secure/profile -> %{http_code}\n" "$GATEWAY/api/secure/profile"

echo
echo "== 3. Secure endpoint WITH a valid JWT (expect 200) =="
TOKEN=$(python3 "$(dirname "$0")/generate_jwt.py")
curl -s -H "Authorization: Bearer $TOKEN" "$GATEWAY/api/secure/profile"
echo
