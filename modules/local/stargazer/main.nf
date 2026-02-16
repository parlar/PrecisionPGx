process STARGAZER {
    tag "$meta.id"
    label 'process_medium'

    conda "bioconda::stargazer-pgx=1.0.8"
    container "${ workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/stargazer-pgx:1.0.8' :
        'biocontainers/stargazer-pgx:1.0.8' }"

    input:
    tuple val(meta), path(bam), path(bai)
    tuple val(meta2), path(vcf)
    tuple val(meta3), path(fasta)
    path(data_dir)

    output:
    tuple val(meta), path("*_genotype.txt"), emit: genotype
    tuple val(meta), path("*_report.txt"),   emit: report, optional: true
    path "versions.yml",                     emit: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args   = task.ext.args ?: ''
    def prefix = task.ext.prefix ?: "${meta.id}"
    def gene   = params.stargazer_target_gene ?: 'CYP2D6'
    """
    stargazer \\
        ${args} \\
        --target_gene ${gene} \\
        --vcf ${vcf} \\
        --bam ${bam} \\
        --ref ${fasta} \\
        --data_dir ${data_dir} \\
        --output_prefix ${prefix} \\
        --threads ${task.cpus}

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        stargazer: \$(stargazer --version 2>&1 | head -1 | sed 's/.*v//' || echo "1.0.8")
    END_VERSIONS
    """

    stub:
    def prefix = task.ext.prefix ?: "${meta.id}"
    """
    touch ${prefix}_genotype.txt
    touch ${prefix}_report.txt

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        stargazer: 1.0.8
    END_VERSIONS
    """
}
