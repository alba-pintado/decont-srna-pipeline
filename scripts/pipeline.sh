#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────
#  decont-srna-pipeline · bash version
#  Run from the repository root:  bash scripts/pipeline.sh
# ─────────────────────────────────────────────────────────────
set -euo pipefail

CONTAMINANTS_URL=${CONTAMINANTS_URL:-https://bioinformatics.cnio.es/data/courses/decont/contaminants.fasta.gz}
ADAPTER=${ADAPTER:-TGGAATTCTCGGGTGCCAAGG}
THREADS=${THREADS:-4}
LOG=log/pipeline.log

mkdir -p data res log/cutadapt out/{merged,trimmed,star}
echo "Pipeline run: $(date)" > "$LOG"

# 1) Download samples (skip if there is no URL list, e.g. local data)
if [ -s data/urls ]; then
    while read -r url; do
        [ -n "$url" ] && bash scripts/download.sh "$url" data
    done < data/urls
fi

# 2) Contaminants: download, uncompress and drop small nuclear RNAs
#    ("small nuclear" does not match "small nucleolar")
if [ ! -s res/contaminants.fasta ]; then
    if [ -f "$CONTAMINANTS_URL" ]; then
        gunzip -c "$CONTAMINANTS_URL" > res/contaminants.fasta
        seqkit grep -n -r -i -v -p 'small nuclear' res/contaminants.fasta > res/c.tmp && mv res/c.tmp res/contaminants.fasta
    else
        bash scripts/download.sh "$CONTAMINANTS_URL" res yes "small nuclear"
    fi
fi

# 3) Index contaminants (only once)
bash scripts/index.sh res/contaminants.fasta res/contaminants_idx "$THREADS"

# 4) Per-sample processing
SAMPLES=$(find data -maxdepth 1 -name "*.fastq.gz" -printf "%f\n" | cut -d- -f1 | sort -u)
echo "Samples: $(echo $SAMPLES)" | tee -a "$LOG"

for sid in $SAMPLES; do
    bash scripts/merge_fastqs.sh data out/merged "$sid"

    trimmed=out/trimmed/$sid.trimmed.fastq.gz
    if [ ! -s "$trimmed" ]; then
        cutadapt -j "$THREADS" -m 18 -a "$ADAPTER" --discard-untrimmed \
                 -o "$trimmed" "out/merged/$sid.fastq.gz" > "log/cutadapt/$sid.log"
    fi

    star_out=out/star/$sid
    if [ ! -s "$star_out/Log.final.out" ]; then
        mkdir -p "$star_out"
        STAR --runThreadN "$THREADS" --genomeDir res/contaminants_idx \
             --outReadsUnmapped Fastx --outSAMtype None \
             --readFilesIn "$trimmed" --readFilesCommand gunzip -c \
             --outFileNamePrefix "$star_out/" > /dev/null
    fi

    {
        echo "== $sid =="
        grep -E 'Total reads processed|Reads with adapters|Reads written' "log/cutadapt/$sid.log"
        grep -E 'Uniquely mapped reads %|% of reads mapped to (multiple|too many) loci' "$star_out/Log.final.out"
    } >> "$LOG"
done

echo "Pipeline finished: $(date)" >> "$LOG"
echo "Done. Summary in $LOG"
