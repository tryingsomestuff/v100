#!/usr/bin/env bash
set -euo pipefail

root_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$root_dir"

if [[ -s "$HOME/.nvm/nvm.sh" ]]; then
  . "$HOME/.nvm/nvm.sh"
  nvm use 24 >/dev/null
fi

node_major="$(node -p 'Number(process.versions.node.split(".")[0])')"
if (( node_major < 24 )); then
  printf 'Node.js 24 or later is required.\n' >&2
  exit 1
fi

database_path="${DATABASE_PATH:-$root_dir/data/votes.sqlite}"
if [[ "$database_path" != /* ]]; then
  database_path="$root_dir/$database_path"
fi
if [[ ! -f "$database_path" ]]; then
  printf 'Database not found: %s\n' "$database_path" >&2
  exit 1
fi

printf 'This permanently deletes all votes and participant names from:\n%s\n' "$database_path"
printf 'Stop the voting server first. Type RESET to continue: '
read -r confirmation
if [[ "$confirmation" != "RESET" ]]; then
  printf 'Reset cancelled.\n'
  exit 0
fi

export DATABASE_PATH="$database_path"
node --input-type=module <<'NODE'
import { DatabaseSync } from "node:sqlite";

const database = new DatabaseSync(process.env.DATABASE_PATH);
try {
  const result = database.prepare("DELETE FROM participants").run();
  console.log(`Reset complete. Removed ${result.changes} participant(s) and their votes.`);
} finally {
  database.close();
}
NODE