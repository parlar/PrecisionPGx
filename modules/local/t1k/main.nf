process T1K {
    tag "$meta.id"
    label 'process_medium'

    conda "bioconda::t1k=1.0.9"
    container "${ workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/t1k:1.0.9--h4ac6f70_0' :
        'biocontainers/t1k:1.0.9--h4ac6f70_0' }"

    input:
    tuple val(meta), path(reads)
    path(reference)

    output:
    tuple val(meta), path("*_genotype.tsv"),  emit: genotype
    tuple val(meta), path("*_allele.tsv"),    emit: allele, optional: true
    tuple val(meta), path("*_allele.vcf"),    emit: vcf, optional: true
    path "versions.yml",                      emit: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args   = task.ext.args ?: ''
    def prefix = task.ext.prefix ?: "${meta.id}"
    def preset = params.t1k_preset ?: 'hla-wgs'
    def fastq1 = reads[0]
    def fastq2 = reads.size() > 1 ? "-2 ${reads[1]}" : ""
    """
    run-t1k \\
        -1 ${fastq1} \\
        ${fastq2} \\
        --preset ${preset} \\
        -f ${reference} \\
        -t ${task.cpus} \\
        ${args} \\
        -o ${prefix}

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        t1k: \$(run-t1k --version 2>&1 | head -1 | sed 's/.*v//' || echo "1.0.9")
    END_VERSIONS
    """

    stub:
    def prefix = task.ext.prefix ?: "${meta.id}"
    """
    touch ${prefix}_genotype.tsv
    touch ${prefix}_allele.tsv
    touch ${prefix}_allele.vcf

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        t1k: 1.0.9
    END_VERSIONS
    """
}
