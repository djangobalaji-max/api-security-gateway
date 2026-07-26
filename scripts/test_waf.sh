#!/usr/bin/env bash
# Sends a few classic malicious payloads at the gateway to confirm the
# OWASP CRS / ModSecurity WAF layer blocks them before they ever reach Kong
# or the backend. Expect HTTP 403 for each of these.
#
# Usage: ./scripts/test_waf.sh
set -euo pipefail

GATEWAY="${GATEWAY_URL:-http://localhost:8080}"

echo "== SQL injection attempt =="
curl -s -o /dev/null -w "%{http_code}\n" "$GATEWAY/api/public/health?id=1%20OR%201=1--"

echo "== XSS attempt =="
curl -s -o /dev/null -w "%{http_code}\n" "$GATEWAY/api/public/health?q=<script>alert(1)</script>"

echo "== Path traversal attempt =="
curl -s -o /dev/null -w "%{http_code}\n" "$GATEWAY/api/public/../../etc/passwd"

echo
echo "A 403 on any of the above means the WAF caught it before Kong/the backend saw it."
