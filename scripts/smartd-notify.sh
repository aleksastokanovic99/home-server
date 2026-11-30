#!/usr/bin/env bash
# smartd-notify.sh - called by smartd (-M exec) when it detects a disk problem.
# smartd passes details in SMARTD_* environment variables.
/usr/local/bin/notify.sh \
    "Disk warning: ${SMARTD_DEVICESTRING:-unknown disk}" \
    "${SMARTD_MESSAGE:-smartd reported a problem}" \
    urgent warning
