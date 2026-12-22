#!/usr/bin/env bash
set -euo pipefail

if zrepl configcheck; then
    zrepl signal reload
fi