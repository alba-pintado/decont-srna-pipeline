rule merge_replicates:
    """Concatenate technical replicates (gzip streams can be concatenated)."""
    input:
        lambda wc: [f"{DATA}/{f}" for f in SAMPLE_FILES[wc.sample]],
    output:
        "out/merged/{sample}.fastq.gz",
    log:
        "log/merge/{sample}.log",
    conda:
        "../envs/base.yaml"
    shell:
        "cat {input} > {output} 2> {log}"


rule cutadapt:
    """Trim the 3' adapter and drop reads that are too short."""
    input:
        "out/merged/{sample}.fastq.gz",
    output:
        fastq="out/trimmed/{sample}.trimmed.fastq.gz",
        json="log/cutadapt/{sample}.cutadapt.json",
    params:
        adapter=config["cutadapt"]["adapter"],
        min_len=config["cutadapt"]["min_length"],
        extra=config["cutadapt"].get("extra", ""),
    threads: THREADS
    log:
        "log/cutadapt/{sample}.log",
    conda:
        "../envs/preprocess.yaml"
    shell:
        r"""
        cutadapt -j {threads} -m {params.min_len} -a {params.adapter} {params.extra} \
                 --json {output.json} -o {output.fastq} {input} > {log}
        """


rule fastqc:
    """FastQC on merged (raw) and clean reads."""
    input:
        "out/{stage}/{name}.fastq.gz",
    output:
        html="out/fastqc/{stage}/{name}_fastqc.html",
        zip="out/fastqc/{stage}/{name}_fastqc.zip",
    wildcard_constraints:
        stage="merged|clean",
    log:
        "log/fastqc/{stage}/{name}.log",
    conda:
        "../envs/preprocess.yaml"
    shell:
        "fastqc -q -o out/fastqc/{wildcards.stage} {input} > {log} 2>&1"
