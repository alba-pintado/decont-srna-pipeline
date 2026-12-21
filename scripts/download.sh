#!/usr/bin/env bash
# Download a file and optionally uncompress it and/or filter FASTA records.
#
# Usage: download.sh <url> <outdir> [yes] [exclude_word]
#   $3 == "yes"   -> gunzip the downloaded file
#   $4            -> drop sequences whose header contains this word/regex
set -euo pipefail

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <url> <outdir> [yes] [exclude_word]" >&2
    exit 1
fi

url=$1; outdir=$2; uncompress=${3:-no}; exclude=${4:-}
mkdir -p "$outdir"
file="$outdir/$(basename "$url")"

if [ -s "$file" ]; then
    echo "[download] $file already exists, skipping"
else
    echo "[download] $url"
    wget -q -O "$file" "$url"
    # bonus: md5 check without saving the .md5 file
    if expected=$(wget -qO- "$url.md5" 2>/dev/null | cut -d' ' -f1) && [ -n "$expected" ]; then
        echo "$expected  $file" | md5sum -c --quiet - && echo "[download] md5 OK"
    fi
fi

if [ "$uncompress" == "yes" ]; then
    gunzip -kf "$file"
    file="${file%.gz}"
fi

if [ -n "$exclude" ]; then
    # -n: search the full header, -r: regex, -i: case-insensitive, -v: invert
    seqkit grep -n -r -i -v -p "$exclude" "$file" > "$file.tmp" && mv "$file.tmp" "$file"
    echo "[download] removed sequences matching '$exclude' -> $(grep -c '^>' "$file") kept"
fi
