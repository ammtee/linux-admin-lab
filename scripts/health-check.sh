#!/usr/bin/env bash
# Quick server health check: load, memory, disk, failed services.
# Prints a report, logs it, and exits 1 if anything is over the limit,
# so cron or a monitoring tool can act on the exit code.
set -uo pipefail

DISK_LIMIT="${DISK_LIMIT:-85}"     # % used
MEM_LIMIT="${MEM_LIMIT:-90}"       # % used
LOAD_LIMIT="${LOAD_LIMIT:-$(nproc)}"
LOG_FILE="${LOG_FILE:-/var/log/health-check.log}"

problems=0
report=()
add() { report+=("$1"); }
warn() { report+=("WARN  $1"); problems=$((problems + 1)); }

add "Health check on $(hostname) at $(date '+%F %T')"

load=$(cut -d' ' -f1 /proc/loadavg)
if awk -v l="$load" -v m="$LOAD_LIMIT" 'BEGIN{exit !(l > m)}'; then
  warn "load average $load is above $LOAD_LIMIT"
else
  add "OK    load average $load"
fi

mem_used=$(free | awk '/^Mem:/ {printf "%d", ($2 - $7) * 100 / $2}')
if (( mem_used > MEM_LIMIT )); then
  warn "memory ${mem_used}% used"
else
  add "OK    memory ${mem_used}% used"
fi

while read -r use mount; do
  pct=${use%\%}
  if (( pct > DISK_LIMIT )); then
    warn "disk $mount at $use"
  else
    add "OK    disk $mount at $use"
  fi
done < <(df -P -x tmpfs -x devtmpfs -x overlay -x squashfs 2>/dev/null | awk 'NR>1 {print $5, $6}')

if command -v systemctl >/dev/null && [[ -d /run/systemd/system ]]; then
  failed=$(systemctl --failed --no-legend 2>/dev/null | awk '{print $1}' | paste -sd, -)
  if [[ -n "$failed" ]]; then
    warn "failed services: $failed"
  else
    add "OK    no failed services"
  fi
fi

printf '%s\n' "${report[@]}"
if [[ -w "$(dirname "$LOG_FILE")" ]]; then
  printf '%s\n' "${report[@]}" >> "$LOG_FILE"
fi

if (( problems > 0 )); then
  echo "$problems problem(s) found."
  exit 1
fi
