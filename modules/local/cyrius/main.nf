process CYRIUS {
    tag "$meta.id"
    label 'process_medium'

    conda "bioconda::cyrius=1.1.1"
    container "${ workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/cyrius:1.1.1--pyhdfd78af_0' :
        'biocontainers/cyrius:1.1.1--pyhdfd78af_0' }"

    input:
    tuple val(meta), path(bam), path(bai)
    tuple val(meta2), path(fasta)
    tuple val(meta3), path(fai)

    output:
    tuple val(meta), path("*.tsv"), emit: genotype
    path "versions.yml",            emit: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args   = task.ext.args ?: ''
    def prefix = task.ext.prefix ?: "${meta.id}"
    def genome = params.cyrius_genome_build ?: '38'
    """
    echo -e "${meta.id}\\t${bam}" > manifest.txt

    star_caller.py \\
        --manifest manifest.txt \\
        --genome ${genome} \\
        --reference ${fasta} \\
        --prefix ${prefix} \\
        --outDir . \\
        --threads ${task.cpus} \\
        ${args}

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        cyrius: \$(python -c "import cyrius; print(cyrius.__version__)" 2>/dev/null || echo "1.1.1")
    END_VERSIONS
    """

    stub:
    def prefix = task.ext.prefix ?: "${meta.id}"
    """
    touch ${prefix}.tsv

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        cyrius: 1.1.1
    END_VERSIONS
    """
}
