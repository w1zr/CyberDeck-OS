#!/usr/bin/env bash
# Run build-iso.sh with a log file and a clear exit line (for unattended runs).
LOG=/var/tmp/cyberdeck-build.log
bash "$(dirname "${BASH_SOURCE[0]}")/build-iso.sh" > "$LOG" 2>&1
rc=$?
echo "BUILD_EXIT=$rc" >> "$LOG"
tail -n 30 "$LOG"
exit $rc
