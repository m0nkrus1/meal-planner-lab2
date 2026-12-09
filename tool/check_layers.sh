#!/usr/bin/env bash
# R10: only core/api and *_repository.dart may import package:http.
# Prints nothing and exits 0 when clean.
set -e
cd "$(dirname "$0")/.."
RESULT=$(grep -rl "package:http" lib/ | grep -vE "^lib/core/api/|_repository.dart$" || true)
if [ -n "$RESULT" ]; then
  echo "R10 violation:"; echo "$RESULT"; exit 1
fi
# nothing to print when clean
