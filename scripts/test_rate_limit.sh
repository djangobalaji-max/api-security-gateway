#!/usr/bin/env bash
# Hammers the public endpoint to demonstrate the rate-limiting policy
# (5 requests/minute, configured in kong/kong.yml) blocking brute-force-style
# traffic with HTTP 429.
#
# Usage: ./scripts/test_rate_limit.sh
set -euo pipefail

GATEWAY="${GATEWAY_URL:-http://localhost:8080}"

echo "Firing 10 rapid requests at $GATEWAY/api/public/health (limit is 5/min)..."
for i in $(seq 1 10); do
  code=$(curl -s -o /dev/null -w "%{http_code}" "$GATEWAY/api/public/health")
  echo "Request $i -> HTTP $code"
done

echo
echo "Requests after the 5th should return 429 Too Many Requests until the window resets."
