#!/usr/bin/env bash
# restore-test.sh - pick random files from the source and verify that the backup copies are identical.
# Usage: restore-test.sh [number_of_files]   (default: 20)
set -euo pipefail

SRC="/srv/data"
DEST="${BACKUP_DEST:-/mnt/eksterni}"
COUNT="${1:-20}"

if ! mountpoint -q "$SRC" || ! mountpoint -q "$DEST"; then
    echo "ERROR: $SRC or $DEST is not mounted" >&2
    exit 1
fi

checked=0
failed=0
while IFS= read -r -d '' file; do
    rel="${file#"$SRC"/}"
    if [[ ! -f "$DEST/$rel" ]]; then
        echo "MISSING in backup: $rel"
        failed=$((failed + 1))
    elif ! cmp -s "$file" "$DEST/$rel"; then
        echo "DIFFERENT in backup: $rel"
        failed=$((failed + 1))
    fi
    checked=$((checked + 1))
done < <(find "$SRC" -path "$SRC/lost+found" -prune -o -type f -print0 | shuf -z -n "$COUNT")

echo "Restore test: $checked files checked, $failed problems"
[[ $failed -eq 0 ]]
