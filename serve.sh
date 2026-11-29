#!/usr/bin/env bash
set -euo pipefail

case "${1:-}" in
  vote)
    mode=voting
    ;;
  results|resultat|resultats)
    mode=results
    ;;
  *)
    printf 'Usage: %s {vote|results}\n' "$0" >&2
    exit 2
    ;;
esac

root_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$root_dir"

# node:sqlite requires Node 24; the default shell Node is older.
if [ -s "$HOME/.nvm/nvm.sh" ]; then
  . "$HOME/.nvm/nvm.sh"
  nvm use 24 >/dev/null
fi

npm run build -- --base=/vote100/
exec env \
  VOTE_MODE="$mode" \
  PORT="${PORT:-3003}" \
  HOST="${HOST:-127.0.0.1}" \
  COOKIE_SECURE="${COOKIE_SECURE:-true}" \
  npm start