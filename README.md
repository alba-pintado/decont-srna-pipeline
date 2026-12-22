# 🧬 decont-srna-pipeline

<p align="center"><img src="docs/banner.png" alt="Project banner" width="100%"></p>

[![CI](https://github.com/alba-pintado/decont-srna-pipeline/actions/workflows/ci.yml/badge.svg)](https://github.com/alba-pintado/decont-srna-pipeline/actions/workflows/ci.yml)
[![Snakemake](https://img.shields.io/badge/snakemake-≥8-039475.svg)](https://snakemake.github.io)
[![Bash](https://img.shields.io/badge/bash-pipeline-4EAA25.svg?logo=gnubash&logoColor=white)](scripts/pipeline.sh)
[![conda](https://img.shields.io/badge/conda-bioconda-44A833.svg?logo=anaconda&logoColor=white)](envs/decont.yaml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

**Decontamination of small-RNA sequencing data**: removes highly abundant, uninformative RNA species (rRNA, tRNA, snoRNA…) from small-RNA-seq reads before downstream analysis (e.g. miRNA quantification).

The pipeline comes in two flavours:

| | Version | Best for |
|---|---|---|
| 🐍 | **Snakemake** (`workflow/`) | Reproducible runs, parallelism, HPC/cluster, per-rule conda envs |
| 🐚 | **Bash** (`scripts/`) | Simple, dependency-light runs; easy to read step by step |

> 🇪🇸 *Pipeline de descontaminación de datos de small-RNA-seq desarrollado en la asignatura **Linux avanzado** del Máster en Bioinformática Aplicada a Medicina Personalizada y Salud (ISCIII). La versión original en bash se ha corregido y ampliado con una implementación en Snakemake, tests y CI.*

<p align="center">
  <img src="docs/workflow.svg" alt="decont-srna-pipeline workflow" width="100%">
</p>

---

## How it works

<details><summary>Text version (Mermaid)</summary>

```mermaid
flowchart LR
    A[Raw FASTQ<br/>technical replicates] -->|cat| B[Merged FASTQ<br/>per sample]
    B -->|cutadapt<br/>3' adapter, ≥18 nt| C[Trimmed reads]
    D[Contaminants DB<br/>rRNA · tRNA · snoRNA · snRNA] -->|seqkit grep -v<br/>'small nuclear'| E[Filtered DB<br/>snRNAs removed]
    E -->|STAR genomeGenerate| F[(STAR index)]
    C -->|STAR align| G{Aligns to<br/>contaminants?}
    F --> G
    G -->|yes| H[🗑️ discarded]
    G -->|no| I[✅ Clean reads]
    C & G & I --> J[📊 summary.tsv · summary.png · MultiQC]
```
</details>

1. **Download** the samples (with an MD5 check streamed from the server, without saving `.md5` files) and the contaminants database.
2. **Filter the contaminants DB**: snRNAs (*small nuclear* RNAs) are removed from it so their reads are **kept** in the samples. The regex is chosen so that **snoRNAs (*small nucleolar*) are not matched**: they stay in the DB and are removed from the reads.
3. **Merge technical replicates** of each sample (concatenated gzip streams are a valid gzip).
4. **Trim the Illumina small-RNA 3' adapter** (`TGGAATTCTCGGGTGCCAAGG`) with cutadapt; reads without adapter or shorter than 18 nt are discarded.
5. **Index the contaminants with STAR**, treating them as a genome (once).
6. **Align** the trimmed reads; the **unmapped** reads (`--outReadsUnmapped Fastx`) are the decontaminated output.
7. **Report**: per-sample read accounting table and figure, FastQC and MultiQC.

<details><summary>Snakemake rule graph</summary>

![rule graph](docs/rulegraph.png)
</details>

---

## Quick start

```bash
git clone https://github.com/alba-pintado/decont-srna-pipeline.git
cd decont-srna-pipeline

# Option A · Snakemake (recommended): each rule gets its own conda env
conda install -n base -c conda-forge -c bioconda snakemake-minimal
snakemake --use-conda -c 8

# Option B · single environment + bash
conda env create -f envs/decont.yaml
conda activate decont
bash scripts/pipeline.sh
```

Samples are discovered automatically: any number of samples and replicates works. The **sample ID** is the part of the file name before the first `-`:

```
C57BL_6NJ-12.5dpp.1.1s_sRNA.fastq.gz  ┐
C57BL_6NJ-12.5dpp.1.2s_sRNA.fastq.gz  ┘→ C57BL_6NJ
```

### Try it in 10 seconds (synthetic data)

```bash
snakemake --use-conda -c 2 --configfile .test/config.yaml
cat results/summary.tsv
```

---

## Configuration

Everything lives in [`config/config.yaml`](config/config.yaml):

| Key | Default | Meaning |
|---|---|---|
| `urls` | `data/urls` | One URL per line; `""` → use local `data/*.fastq.gz` |
| `contaminants` | CNIO course URL | URL or local path (`.fasta` / `.fasta.gz`) |
| `exclude_from_contaminants` | `small nuclear` | Header regex removed from the DB |
| `cutadapt.adapter` / `min_length` | `TGGAATTCTCGGGTGCCAAGG` / `18` | Trimming |
| `star.sa_index_nbases` | `9` | ≈ min(14, log2(genome length)/2 − 1) |
| `fastqc` | `true` | Run FastQC on merged and clean reads |

Bash version: set `CONTAMINANTS_URL`, `ADAPTER` and `THREADS` as environment variables.

---

## Outputs

```
out/clean/<sample>.clean.fastq.gz   ← decontaminated reads (main output)
results/summary.tsv                 ← read accounting per sample
results/summary.png                 ← read fate figure
results/multiqc_report.html         ← cutadapt + STAR + FastQC
res/contaminants.removed.txt        ← headers removed from the DB (audit)
log/                                ← one log per step
```

Example on the synthetic test dataset: about 40 % contaminant reads removed, snRNA and miRNA-like reads kept, and reads without adapter discarded.

| sample | raw | after trimming | contaminant | clean | % contaminant |
|---|---:|---:|---:|---:|---:|
| C57BL_6NJ | 3000 | 2706 | 1191 | 1515 | 44.0 |
| SPRET_EiJ | 3000 | 2680 | 1213 | 1467 | 45.3 |

<img src="docs/summary_test.png" width="380">

---

## Repository layout

```
├── workflow/            Snakemake: Snakefile, rules/*.smk, envs/, scripts/summary.py
├── scripts/             Bash version: pipeline.sh, download.sh, merge_fastqs.sh, index.sh, cleanup.sh
├── config/config.yaml
├── envs/decont.yaml     single conda env with every tool
├── .test/               synthetic dataset + generator (used by CI)
└── .github/workflows/   CI: ShellCheck, snakemake --lint, end-to-end tests of both versions
```

### Utilities

```bash
bash scripts/cleanup.sh                 # remove everything generated
bash scripts/cleanup.sh output logs     # or only some: data | resources | output | logs
snakemake -n                            # dry run
snakemake --rulegraph | dot -Tpng > dag.png
```

---

## Design notes

- **Why remove snRNAs from the contaminants DB?** Here they are biologically interesting, so their reads must survive decontamination. A careless `grep "small nucleolar\|small nuclear"`, or matching only the sequence ID, would get this wrong.
- **Why `--discard-untrimmed`?** Small-RNA inserts (~22 nt) are shorter than the read, so a genuine read *must* contain the adapter. Reads without it are likely degradation products or artifacts.
- **Idempotent:** both versions skip steps whose outputs already exist (Snakemake natively, Bash with explicit checks).
- **Tested:** CI runs both pipelines on a seeded synthetic dataset of known composition and asserts the expected contaminant fraction and that only *small nuclear* headers are removed.

## Tools

[cutadapt](https://cutadapt.readthedocs.io) · [STAR](https://github.com/alexdobin/STAR) · [SeqKit](https://bioinf.shenwei.me/seqkit/) · [FastQC](https://www.bioinformatics.babraham.ac.uk/projects/fastqc/) · [MultiQC](https://multiqc.info) · [Snakemake](https://snakemake.github.io)

## Acknowledgements

Based on the [`bioinfo-lessons/decont`](https://github.com/bioinfo-lessons/decont) practical (Advanced Unix shell for genomics, MSc in Bioinformatics, ISCIII).

---
*Author: **Alba Pintado Rodrigo** · MSc Bioinformatics & Data Science in Precision Medicine (ISCIII)*
