process ALDY {
    tag "${meta.id}_${gene}"
    label 'process_low'

    conda "bioconda::aldy=4.6"
    container "${ workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/aldy:4.6--pyhdfd78af_0' :
        'biocontainers/aldy:4.6--pyhdfd78af_0' }"

    input:
    tuple val(meta), path(bam), path(bai), val(gene)

    output:
    tuple val(meta), path("*.aldy"), emit: genotype
    tuple val(meta), path("*.tsv"),  emit: tsv, optional: true
    path "versions.yml",             emit: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args   = task.ext.args ?: ''
    def prefix = task.ext.prefix ?: "${meta.id}.${gene}"
    """
    aldy genotype \\
        ${args} \\
        -p ${gene} \\
        -o ${prefix}.aldy \\
        ${bam}

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        aldy: \$(aldy --version 2>&1 | head -1 | sed 's/aldy v//')
    END_VERSIONS
    """

    stub:
    def prefix = task.ext.prefix ?: "${meta.id}.${gene}"
    """
    touch ${prefix}.aldy
    touch ${prefix}.tsv

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        aldy: 4.6
    END_VERSIONS
    """
}
