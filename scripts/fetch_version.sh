#!/bin/bash
set -eu

UPSTREAM_URL="https://github.com/grafana/pyroscope-rs.git"
EXISTED_FILE="${EXISTED_FILE:-existed.txt}"

latest_tag="$(
  git ls-remote --tags --refs "$UPSTREAM_URL" 'refs/tags/lib-[0-9]*.[0-9]*.[0-9]*' \
    | sed 's#.*refs/tags/##' \
    | sort -V \
    | tail -n 1
)"

if [ -z "$latest_tag" ]; then
  exit 0
fi

if [ -f "$EXISTED_FILE" ] && grep -Fxq "$latest_tag" "$EXISTED_FILE"; then
  exit 0
fi

printf '%s\n' "$latest_tag"
