rule summary:
    """Per-sample read accounting + figure."""
    input:
        cutadapt=expand("log/cutadapt/{sample}.cutadapt.json", sample=SAMPLES),
        star=expand("out/star/{sample}/Log.final.out", sample=SAMPLES),
    output:
        tsv="results/summary.tsv",
        png="results/summary.png",
    params:
        samples=SAMPLES,
    log:
        "log/summary.log",
    conda:
        "../envs/report.yaml"
    script:
        "../scripts/summary.py"


rule multiqc:
    input:
        expand("log/cutadapt/{sample}.log", sample=SAMPLES),
        expand("out/star/{sample}/Log.final.out", sample=SAMPLES),
        _fastqc_reports(),
    output:
        "results/multiqc_report.html",
    log:
        "log/multiqc.log",
    conda:
        "../envs/report.yaml"
    shell:
        "multiqc -f -q -o results -n multiqc_report.html log out > {log} 2>&1"
