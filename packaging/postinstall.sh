#!/bin/sh
set -e

if [ "$1" = configure ] && [ -n "${2:-}" ] && [ -d /run/systemd/system ]; then
    systemctl try-restart evcc.service
fi
