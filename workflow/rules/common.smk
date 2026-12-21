import os
from glob import glob
from collections import defaultdict


DATA = config["data_dir"]
SEP = config.get("sample_sep", "-")
URLS = config.get("urls") or ""
THREADS = config.get("threads", 4)


# ── Discover samples ─────────────────────────────────────────
def _fastq_names():
    """File names come from the URL list if there is one, otherwise from data_dir."""
    if URLS and os.path.exists(URLS):
        with open(URLS) as fh:
            return {os.path.basename(u.strip()): u.strip() for u in fh if u.strip()}
    return {os.path.basename(f): None for f in glob(f"{DATA}/*.fastq.gz")}


FILES = _fastq_names()
SAMPLE_FILES = defaultdict(list)
for fname in sorted(FILES):
    SAMPLE_FILES[fname.split(SEP)[0]].append(fname)
SAMPLES = sorted(SAMPLE_FILES)

if not SAMPLES:
    raise WorkflowError(f"No samples found (urls: '{URLS}', data_dir: '{DATA}')")


def _fastqc_reports():
    if str(config.get("fastqc", True)).lower() in ("false", "0", "no"):
        return []
    return expand("out/fastqc/merged/{sample}_fastqc.zip", sample=SAMPLES) + expand(
        "out/fastqc/clean/{sample}.clean_fastqc.zip", sample=SAMPLES
    )
