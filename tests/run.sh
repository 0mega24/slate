#!/usr/bin/env bash
# Fast tests (no real service): each bad fixture must fail with the text on its "# expect:" line;
# each good fixture must plan to exactly its golden JSON, which must pass `tofu validate`.
# UPDATE=1 rewrites the golden files. The harness is bedrock's (bedrock-fixtures, in the dev shell).
set -euo pipefail
cd "$(dirname "$0")/.."

exec bedrock-fixtures '(builtins.getFlake (toString ./.)).lib' tests/fixtures tests/golden
