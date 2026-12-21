rule download_fastq:
    """Download one raw FASTQ and verify it against the remote .md5 (without saving it)."""
    output:
        f"{DATA}/{{fname}}",
    params:
        url=lambda wc: FILES[wc.fname],
    log:
        "log/download/{fname}.log",
    conda:
        "../envs/base.yaml"
    retries: 2
    shell:
        r"""
        wget -q -O {output} {params.url} 2> {log}
        expected=$(wget -qO- {params.url}.md5 | cut -d' ' -f1 || true)
        if [ -n "$expected" ]; then
            echo "$expected  {output}" | md5sum -c - >> {log}
        else
            echo "no remote md5 available, skipping check" >> {log}
        fi
        """


ruleorder: download_fastq > merge_replicates


rule get_contaminants:
    """Fetch the contaminants database (URL or local path)."""
    output:
        "res/contaminants.raw.fasta",
    params:
        src=config["contaminants"],
    log:
        "log/contaminants/get.log",
    conda:
        "../envs/base.yaml"
    shell:
        r"""
        if [[ "{params.src}" =~ ^(https?|ftp):// ]]; then
            wget -qO- {params.src} | gunzip -c > {output} 2> {log}
        elif [[ "{params.src}" == *.gz ]]; then
            gunzip -c {params.src} > {output}
        else
            cp {params.src} {output}
        fi
        """
