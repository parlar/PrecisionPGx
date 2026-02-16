process OPTITYPE {
    tag "$meta.id"
    label 'process_medium'

    conda "bioconda::optitype=1.3.5"
    container "${ workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/optitype:1.3.5--hdfd78af_2' :
        'biocontainers/optitype:1.3.5--hdfd78af_2' }"

    input:
    tuple val(meta), path(bam), path(bai)

    output:
    tuple val(meta), path("${prefix}/*.tsv"),  emit: hla_type
    tuple val(meta), path("${prefix}/*.pdf"),  emit: coverage_plot, optional: true
    path "versions.yml",                       emit: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args   = task.ext.args ?: ''
    prefix     = task.ext.prefix ?: "${meta.id}"
    """
    mkdir -p ${prefix}

    OptiTypePipeline.py \\
        -i ${bam} \\
        --dna \\
        ${args} \\
        -v \\
        -o ${prefix} \\
        -p ${prefix}

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        optitype: \$(OptiTypePipeline.py --version 2>&1 | head -1 | sed 's/.*version //' || echo "1.3.5")
    END_VERSIONS
    """

    stub:
    prefix = task.ext.prefix ?: "${meta.id}"
    """
    mkdir -p ${prefix}
    touch ${prefix}/${prefix}_result.tsv
    touch ${prefix}/${prefix}_coverage_plot.pdf

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        optitype: 1.3.5
    END_VERSIONS
    """
}
