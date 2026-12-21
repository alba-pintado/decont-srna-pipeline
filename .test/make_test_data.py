"""Generate a tiny synthetic small-RNA dataset to test the pipeline.

Contaminants DB: rRNA, tRNA, snoRNA ("small nucleolar") and snRNA ("small nuclear").
Reads (22 nt insert + Illumina small-RNA adapter + random tail, 50 nt):
  - 40% from rRNA/tRNA/snoRNA  -> should be removed as contaminants
  - 15% from snRNA             -> must be KEPT (snRNA removed from the DB)
  - 35% miRNA-like random      -> clean
  - 10% without adapter        -> discarded by cutadapt (--discard-untrimmed)
"""
import gzip
import random
from pathlib import Path

random.seed(42)
HERE = Path(__file__).parent
ADAPTER = "TGGAATTCTCGGGTGCCAAGG"
rand = lambda n: "".join(random.choice("ACGT") for _ in range(n))  # noqa: E731

contaminants = {
    "rRNA_18S_like Mus musculus ribosomal RNA": rand(400),
    "tRNA_Gly Mus musculus transfer RNA": rand(150),
    "SNORD3A Mus musculus small nucleolar RNA": rand(200),
    "Rnu6 Mus musculus small nuclear RNA U6": rand(200),
    "Rnu1 Mus musculus small nuclear RNA U1": rand(200),
}
with gzip.open(HERE / "contaminants.fasta.gz", "wt") as fh:
    for i, (name, seq) in enumerate(contaminants.items()):
        fh.write(f">cont{i} {name}\n{seq}\n")

contam_seqs = [s for n, s in contaminants.items() if "small nuclear" not in n]
snrna_seqs = [s for n, s in contaminants.items() if "small nuclear" in n]
mirnas = [rand(22) for _ in range(50)]


def insert(pool):
    s = random.choice(pool)
    i = random.randrange(len(s) - 22)
    return s[i:i + 22]


(HERE / "data").mkdir(exist_ok=True)
for sample in ["C57BL_6NJ", "SPRET_EiJ"]:
    for rep in [1, 2]:
        fn = HERE / "data" / f"{sample}-12.5dpp.1.{rep}s_sRNA.fastq.gz"
        with gzip.open(fn, "wt") as fh:
            for r in range(1500):
                u = random.random()
                if u < 0.40:
                    seq = insert(contam_seqs) + ADAPTER
                elif u < 0.55:
                    seq = insert(snrna_seqs) + ADAPTER
                elif u < 0.90:
                    seq = random.choice(mirnas) + ADAPTER
                else:
                    seq = rand(50)
                seq = (seq + rand(50))[:50]
                fh.write(f"@{sample}.{rep}.{r}\n{seq}\n+\n{'I' * 50}\n")
print("test data written to", HERE)
