#!/usr/bin/env bash
# Start an image and check that it serves pages on the main host and a farm subdomain.
set -euo pipefail

image=${1:?usage: smoke-test.sh IMAGE}
container=$(docker run -d -p 127.0.0.1::3000 "$image")
cleanup() {
  local status=$?
  [ "$status" -eq 0 ] || docker logs "$container" 2>&1 | tail -50
  docker rm -f "$container" >/dev/null
}
trap cleanup EXIT

address=$(docker port "$container" 3000/tcp | head -1)
port=${address##*:}

check() {
  curl -fsS --max-time 5 -H "Host: $1:$port" "http://127.0.0.1:$port/welcome-visitors.json" |
    jq -e '.title and (.story | length > 0)' >/dev/null
}

for _ in $(seq 1 30); do
  if check localhost 2>/dev/null; then break; fi
  sleep 1
done

check localhost
check smoke-test.localhost
echo "$image serves pages on the main host and a farm subdomain"
