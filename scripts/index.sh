#!/usr/bin/env bash
# Build a STAR index for the given FASTA.
#
# Usage: index.sh <genome.fasta> <outdir> [threads]
set -euo pipefail

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <genome.fasta> <outdir> [threads]" >&2
    exit 1
fi

fasta=$1; outdir=$2; threads=${3:-4}

if [ -s "$outdir/SA" ]; then
    echo "[index] $outdir already exists, skipping"
    exit 0
fi

mkdir -p "$outdir"
STAR --runThreadN "$threads" --runMode genomeGenerate \
     --genomeDir "$outdir" --genomeFastaFiles "$fasta" \
     --genomeSAindexNbases 9 --outFileNamePrefix "$outdir/" > "$outdir/index.log" 2>&1
echo "[index] done -> $outdir"
