#!/usr/bin/env bash
# Frees space taken by old logs: rotated .gz files and the systemd journal.
# Run with DRY_RUN=1 first to see what it would delete.
set -euo pipefail

DAYS="${DAYS:-14}"
JOURNAL_MAX="${JOURNAL_MAX:-200M}"
DRY_RUN="${DRY_RUN:-0}"

[[ $EUID -eq 0 ]] || { echo "Run with sudo."; exit 1; }

before=$(du -sh /var/log 2>/dev/null | cut -f1)
echo "/var/log is $before"

files=$(find /var/log -type f \( -name "*.gz" -o -name "*.[0-9]" -o -name "*.old" \) -mtime +"$DAYS")
count=$(printf '%s' "$files" | grep -c . || true)

if [[ "$DRY_RUN" == "1" ]]; then
  echo "Would delete $count rotated log file(s) older than $DAYS days:"
  printf '%s\n' "$files"
  echo "Would shrink the journal to $JOURNAL_MAX"
  exit 0
fi

printf '%s\n' "$files" | grep . | xargs -r rm -f
journalctl --vacuum-size="$JOURNAL_MAX" >/dev/null 2>&1 || true

echo "Deleted $count old file(s). /var/log is now $(du -sh /var/log | cut -f1) (was $before)."
