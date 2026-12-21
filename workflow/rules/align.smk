rule star_decontaminate:
    """Align to the contaminants; reads that do NOT align are the clean reads."""
    input:
        fastq="out/trimmed/{sample}.trimmed.fastq.gz",
        idx="res/contaminants_idx",
    output:
        clean="out/clean/{sample}.clean.fastq.gz",
        log_final="out/star/{sample}/Log.final.out",
    params:
        prefix="out/star/{sample}/",
        extra=config["star"].get("extra", ""),
    threads: THREADS
    log:
        "log/star/{sample}.log",
    conda:
        "../envs/align.yaml"
    shell:
        r"""
        STAR --runThreadN {threads} --genomeDir {input.idx} \
             --readFilesIn {input.fastq} --readFilesCommand gunzip -c \
             --outReadsUnmapped Fastx --outSAMtype None \
             --outFileNamePrefix {params.prefix} {params.extra} > {log} 2>&1
        gzip -c {params.prefix}Unmapped.out.mate1 > {output.clean}
        rm {params.prefix}Unmapped.out.mate1
        """
