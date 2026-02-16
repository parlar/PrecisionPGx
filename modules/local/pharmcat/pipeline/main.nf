process PHARMCAT_PIPELINE {
    tag "$meta.id"
    label 'process_medium'

    conda "bioconda::pharmcat=3.1.1"
    container "${ workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/pharmcat:3.1.1' :
        'pgkb/pharmcat:3.1.1' }"

    input:
    tuple val(meta), path(vcf), path(outside_calls)
    path(positions_vcf)
    path(positions_vcf_tbi)

    output:
    tuple val(meta), path("*.json"),          emit: json_report
    tuple val(meta), path("*.html"),          emit: html_report
    tuple val(meta), path("*.phenotype.tsv"), emit: phenotype_tsv, optional: true
    tuple val(meta), path("*.match.json"),    emit: match_json,    optional: true
    path "versions.yml",                      emit: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args   = task.ext.args ?: ''
    def prefix = task.ext.prefix ?: "${meta.id}"
    def oc_arg = outside_calls ? "-po ${outside_calls}" : ""
    """
    pharmcat_pipeline \\
        ${args} \\
        -vcf ${vcf} \\
        ${oc_arg} \\
        -o . \\
        -bf ${prefix}

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        pharmcat: \$(pharmcat_pipeline --version 2>&1 | head -1 | sed 's/.*PharmCAT //' | sed 's/ .*//')
    END_VERSIONS
    """

    stub:
    def prefix = task.ext.prefix ?: "${meta.id}"
    """
    touch ${prefix}.json
    touch ${prefix}.html
    touch ${prefix}.phenotype.tsv
    touch ${prefix}.match.json

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        pharmcat: 3.1.1
    END_VERSIONS
    """
}
