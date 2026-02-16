process STELLARPGX {
    tag "$meta.id"
    label 'process_medium'

    container "${ workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container ?
        'docker://stellarpgx/stellarpgx:1.2.5' :
        'stellarpgx/stellarpgx:1.2.5' }"

    input:
    tuple val(meta), path(bam), path(bai)
    tuple val(meta2), path(fasta)
    tuple val(meta3), path(fai)

    output:
    tuple val(meta), path("*.stellarpgx.txt"), emit: calls
    tuple val(meta), path("*.cn_states.txt"),  emit: cn_states, optional: true
    path "versions.yml",                       emit: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args   = task.ext.args ?: ''
    def prefix = task.ext.prefix ?: "${meta.id}"
    def gene   = params.stellarpgx_target_gene ?: 'CYP2D6'
    """
    stellarpgx.py \\
        ${args} \\
        --bam ${bam} \\
        --ref ${fasta} \\
        --gene ${gene} \\
        --sample ${meta.id} \\
        --output_prefix ${prefix} \\
        --threads ${task.cpus}

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        stellarpgx: \$(stellarpgx.py --version 2>&1 | head -1 | sed 's/.*v//' || echo "1.2.5")
    END_VERSIONS
    """

    stub:
    def prefix = task.ext.prefix ?: "${meta.id}"
    """
    touch ${prefix}.stellarpgx.txt
    touch ${prefix}.cn_states.txt

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        stellarpgx: 1.2.5
    END_VERSIONS
    """
}
