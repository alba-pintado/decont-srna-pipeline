"""Per-sample read accounting: raw -> trimmed -> contaminant / clean.

Reads cutadapt JSON reports and STAR Log.final.out files and writes
a TSV table plus a stacked bar chart.
"""

import json
import sys

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402


def parse_star(path):
    vals = {}
    with open(path) as fh:
        for line in fh:
            if "|" in line:
                key, val = (x.strip() for x in line.split("|", 1))
                vals[key] = val
    n = lambda k: int(vals.get(k, 0) or 0)  # noqa: E731
    return {
        "input": n("Number of input reads"),
        "unique": n("Uniquely mapped reads number"),
        "multi": n("Number of reads mapped to multiple loci")
        + n("Number of reads mapped to too many loci"),
    }


def parse_cutadapt(path):
    with open(path) as fh:
        d = json.load(fh)
    rc = d["read_counts"]
    return {"raw": rc["input"], "trimmed": rc["output"], "with_adapter": rc["read1_with_adapter"]}


def main(samples, cutadapt_files, star_files, out_tsv, out_png):
    rows = []
    for s, cj, st in zip(samples, cutadapt_files, star_files):
        c, a = parse_cutadapt(cj), parse_star(st)
        contaminant = a["unique"] + a["multi"]
        clean = c["trimmed"] - contaminant
        rows.append(
            dict(
                sample=s,
                raw_reads=c["raw"],
                with_adapter=c["with_adapter"],
                too_short_or_untrimmed=c["raw"] - c["trimmed"],
                after_trimming=c["trimmed"],
                contaminant_reads=contaminant,
                clean_reads=clean,
                pct_contaminant=round(100 * contaminant / c["trimmed"], 2) if c["trimmed"] else 0,
                pct_clean_of_raw=round(100 * clean / c["raw"], 2) if c["raw"] else 0,
            )
        )

    cols = list(rows[0])
    with open(out_tsv, "w") as fh:
        fh.write("\t".join(cols) + "\n")
        for r in rows:
            fh.write("\t".join(str(r[c]) for c in cols) + "\n")

    # stacked bar: fate of every raw read
    fig, ax = plt.subplots(figsize=(1.6 + 1.3 * len(rows), 4.2))
    names = [r["sample"] for r in rows]
    parts = [
        ("clean_reads", "Clean (kept)", "#2a9d8f"),
        ("contaminant_reads", "Contaminant (rRNA/tRNA/snoRNA…)", "#e76f51"),
        ("too_short_or_untrimmed", "Discarded by cutadapt", "#b0b0b0"),
    ]
    bottom = [0] * len(rows)
    for key, label, color in parts:
        vals = [100 * r[key] / r["raw_reads"] if r["raw_reads"] else 0 for r in rows]
        ax.bar(names, vals, bottom=bottom, label=label, color=color, width=0.6)
        bottom = [b + v for b, v in zip(bottom, vals)]
    ax.set_ylabel("% of raw reads")
    ax.set_ylim(0, 100)
    ax.set_title("Read fate per sample")
    ax.spines[["top", "right"]].set_visible(False)
    ax.legend(frameon=False, fontsize=8, loc="upper center", bbox_to_anchor=(0.5, -0.12), ncol=1)
    fig.tight_layout()
    fig.savefig(out_png, dpi=150)


if __name__ == "__main__":
    if "snakemake" in globals():
        sm = snakemake  # noqa: F821
        main(sm.params.samples, sm.input.cutadapt, sm.input.star, sm.output.tsv, sm.output.png)
    else:  # standalone: summary.py out.tsv out.png sample1 sample2 ...
        tsv, png, *ss = sys.argv[1:]
        main(ss, [f"log/cutadapt/{s}.cutadapt.json" for s in ss],
             [f"out/star/{s}/Log.final.out" for s in ss], tsv, png)
