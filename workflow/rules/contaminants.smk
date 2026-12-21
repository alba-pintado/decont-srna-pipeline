rule filter_contaminants:
    """Remove sequences whose header matches the exclusion regex (e.g. snRNAs)."""
    input:
        "res/contaminants.raw.fasta",
    output:
        fasta="res/contaminants.fasta",
        removed="res/contaminants.removed.txt",
    params:
        pattern=config["exclude_from_contaminants"],
    log:
        "log/contaminants/filter.log",
    conda:
        "../envs/base.yaml"
    shell:
        r"""
        # -n: match full header  -r: regex  -i: ignore case  -v: invert
        seqkit grep -n -r -i -v -p '{params.pattern}' {input} > {output.fasta} 2> {log}
        seqkit grep -n -r -i    -p '{params.pattern}' {input} | grep '^>' > {output.removed} || true
        echo "kept: $(grep -c '^>' {output.fasta})  removed: $(wc -l < {output.removed})" >> {log}
        """


rule star_index:
    """Index the contaminants as if they were a genome (runs once)."""
    input:
        "res/contaminants.fasta",
    output:
        directory("res/contaminants_idx"),
    params:
        nbases=config["star"]["sa_index_nbases"],
    threads: THREADS
    log:
        "log/star/index.log",
    conda:
        "../envs/align.yaml"
    shell:
        r"""
        mkdir -p {output}
        STAR --runThreadN {threads} --runMode genomeGenerate \
             --genomeDir {output} --genomeFastaFiles {input} \
             --genomeSAindexNbases {params.nbases} \
             --outFileNamePrefix {output}/ > {log} 2>&1
        """
