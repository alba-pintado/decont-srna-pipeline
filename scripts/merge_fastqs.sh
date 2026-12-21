#!/usr/bin/env bash
# Merge all technical replicates of one sample into a single file.
#
# Usage: merge_fastqs.sh <samples_dir> <outdir> <sample_id>
set -euo pipefail

if [ "$#" -ne 3 ]; then
    echo "Usage: $0 <samples_dir> <outdir> <sample_id>" >&2
    exit 1
fi

indir=$1; outdir=$2; sid=$3
out="$outdir/$sid.fastq.gz"
mkdir -p "$outdir"

if [ -s "$out" ]; then
    echo "[merge] $out already exists, skipping"
    exit 0
fi

# concatenated gzip streams are a valid gzip file
cat "$indir/$sid"-*.fastq.gz > "$out"
echo "[merge] $sid <- $(ls "$indir/$sid"-*.fastq.gz | wc -l) files"
