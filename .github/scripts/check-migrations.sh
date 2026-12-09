#!/usr/bin/env bash
# Checks the Flyway migration files changed between $BASE and $HEAD.
# Run by .github/workflows/migration-check.yml. To try it locally:
#   BASE=origin/develop HEAD=HEAD bash .github/scripts/check-migrations.sh

set -euo pipefail

DIR=backend/src/main/resources/db/migration
NAME_RULE='^V[0-9]{8}_[0-9]+__[A-Za-z0-9_]+\.sql$'
failed=0

fail() {
  echo "::error file=$1::$2"
  failed=1
}

# --no-renames reports a rename as a delete plus an add, so it fails too.
changes=$(git diff --name-status --no-renames "$BASE...$HEAD" -- "$DIR" | grep '\.sql$' || true)

while IFS=$'\t' read -r status file; do
  [ -z "$status" ] && continue
  name=$(basename "$file")
  case "$status" in
    A)
      if ! [[ "$name" =~ $NAME_RULE ]]; then
        fail "$file" "$name doesn't follow the naming rule V<yyyyMMdd>_<n>__short_description.sql (e.g. V20261210_1__create_animals.sql)."
      fi
      ;;
    M)
      fail "$file" "$name was edited. Migration files must never change once they exist: undo the edit and add a new migration file instead."
      ;;
    D)
      fail "$file" "$name was deleted or renamed. Migration files must never be removed once they exist: put it back and add a new migration file instead."
      ;;
    *)
      fail "$file" "$name was changed (git status $status). Migration files must never change once they exist."
      ;;
  esac
done <<< "$changes"

# Two files with the same version would stop Flyway from starting.
if [ -d "$DIR" ]; then
  dups=$(find "$DIR" -name '*.sql' -printf '%f\n' | sed 's/__.*//' | sort | uniq -d)
  for version in $dups; do
    fail "$DIR" "Version $version is used by more than one migration file. Give the newer file the next free number."
  done
fi

if [ "$failed" -ne 0 ]; then
  echo "Migration check failed. See the errors above."
  exit 1
fi
echo "Migration files are OK."
