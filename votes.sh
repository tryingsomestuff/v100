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

export DATABASE_PATH="$database_path"
node --input-type=module <<'NODE'
import { DatabaseSync } from "node:sqlite";

const database = new DatabaseSync(process.env.DATABASE_PATH, { readOnly: true });
try {
  const votes = database.prepare(`
    SELECT COALESCE(NULLIF(name, ''), 'Anonymous') AS name, vote AS number
    FROM participants
    WHERE vote IS NOT NULL
    ORDER BY voted_seq IS NOT NULL, voted_seq, rowid
  `).all();
  console.log(`Total votes: ${votes.length}`);
  if (votes.length > 0) {
    console.log("\nVotes in voting order:");
    console.table(votes);

    const byNumber = new Map();
    for (const { name, number } of votes) {
      if (!byNumber.has(number)) byNumber.set(number, []);
      byNumber.get(number).push(name);
    }
    const results = [...byNumber.entries()]
      .sort(([left], [right]) => left - right)
      .map(([number, voters]) => ({
        number,
        occurrences: voters.length,
        voters: voters.join(", "),
        status: "",
      }));
    const winner = results.find((result) => result.occurrences === 1);
    if (winner) winner.status = ">>> CURRENT WINNER <<<";

    console.log("\nVotes by chosen number (ascending):");
    console.table(results);
    console.log(winner
      ? `>>> CURRENT WINNER: ${winner.voters}, number ${winner.number} (1 vote) <<<`
      : "No current winner: no number was picked exactly once.");
  } else {
    console.log("No votes yet.");
    console.log("No current winner: no number was picked exactly once.");
  }
} finally {
  database.close();
}
NODE