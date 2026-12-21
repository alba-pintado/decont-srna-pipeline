#!/usr/bin/env bash
# Remove generated files.
#
# Usage: cleanup.sh [data] [resources] [output] [logs]
#   No arguments -> remove everything.
set -euo pipefail

targets=("$@")
[ "${#targets[@]}" -eq 0 ] && targets=(data resources output logs)

for t in "${targets[@]}"; do
    case "$t" in
        data)      find data -name '*.fastq.gz' -delete; echo "[cleanup] data" ;;
        resources) rm -rf res/*; echo "[cleanup] resources" ;;
        output)    rm -rf out results; echo "[cleanup] output" ;;
        logs)      rm -rf log Log.out; echo "[cleanup] logs" ;;
        *) echo "Unknown target '$t' (valid: data resources output logs)" >&2; exit 1 ;;
    esac
done
