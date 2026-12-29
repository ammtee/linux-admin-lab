#!/usr/bin/env bash
# Compressed, dated backups of a few folders, keeping the last N days.
# Usage: ./backup.sh /etc /home/muzammil/projects
#   BACKUP_DIR=/srv/backups KEEP_DAYS=7 ./backup.sh /etc
set -euo pipefail

BACKUP_DIR="${BACKUP_DIR:-/var/backups/lab}"
KEEP_DAYS="${KEEP_DAYS:-7}"
[[ $# -gt 0 ]] || { echo "Usage: $0 <folder> [folder...]"; exit 1; }

mkdir -p "$BACKUP_DIR"
stamp="$(date +%F_%H%M%S)"
archive="$BACKUP_DIR/$(hostname)_$stamp.tar.gz"

echo "Backing up: $*"
# tar drops the leading / so a restore goes wherever you extract it, not over the live system
tar -czf "$archive" --warning=no-file-changed "$@" 2> >(grep -v "Removing leading" >&2)

# a backup you can't read back isn't a backup
if tar -tzf "$archive" >/dev/null; then
  echo "Wrote $archive ($(du -h "$archive" | cut -f1))"
else
  echo "Archive check failed: $archive"
  exit 1
fi

old=$(find "$BACKUP_DIR" -name "*.tar.gz" -mtime +"$KEEP_DAYS" -print -delete | wc -l)
echo "Removed $old backup(s) older than $KEEP_DAYS days."
