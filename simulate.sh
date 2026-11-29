#!/usr/bin/env bash
set -euo pipefail

count="${1:-30}"
base_url="${BASE_URL:-http://127.0.0.1:${PORT:-3003}}"

if ! [[ "$count" =~ ^[1-9][0-9]*$ ]]; then
  printf 'Usage: %s [number_of_votes]   (server must run in vote mode)\n' "$0" >&2
  exit 2
fi
if ! curl -fsS -o /dev/null "$base_url/api/state"; then
  printf 'Server not reachable at %s (set PORT or BASE_URL).\n' "$base_url" >&2
  exit 1
fi

names=(Alex Sam Mina Lee Jo Noa Lou Max Eva Tom Ines Hugo Lina Paul Zoe Leo Ana Yan Ivy Gus)

for ((i = 1; i <= count; i++)); do
  # Cookies are Secure when COOKIE_SECURE=true, so curl's jar would not resend them over HTTP.
  cookie="$(curl -fsS -D - -o /dev/null "$base_url/api/state" \
    | tr -d '\r' | sed -n 's/^[Ss]et-[Cc]ookie: \(vote100_participant=[a-f0-9]*\).*/\1/p')"
  if [[ -z "$cookie" ]]; then
    printf 'No participant cookie received.\n' >&2
    exit 1
  fi

  # Mostly low numbers, as real players tend to pick them.
  if (( RANDOM % 10 < 7 )); then
    number=$((1 + RANDOM % 15))
  else
    number=$((1 + RANDOM % 100))
  fi
  name="${names[RANDOM % ${#names[@]}]} $i"
  # A distinct forwarded IP per vote avoids the per-IP rate limit (proxy is trusted on loopback).
  ip="10.$((RANDOM % 256)).$((RANDOM % 256)).$((1 + RANDOM % 254))"

  status="$(curl -sS -o /dev/null -w '%{http_code}' -X POST "$base_url/api/votes" \
    -H 'Content-Type: application/json' -H "Cookie: $cookie" -H "X-Forwarded-For: $ip" \
    --data "{\"number\":$number,\"name\":\"$name\"}")"
  if [[ "$status" != 201 ]]; then
    printf 'Vote %d rejected (HTTP %s). Is the server in vote mode?\n' "$i" "$status" >&2
    exit 1
  fi
  printf 'Vote %3d: %-10s -> %d\n' "$i" "$name" "$number"
done

printf '%d votes added.\n' "$count"
