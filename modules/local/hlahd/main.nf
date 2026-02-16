process HLAHD {
    tag "$meta.id"
    label 'process_high'

    container "${ workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container ?
        'docker://kazukiyoshida/hlahd:1.7.0' :
        'kazukiyoshida/hlahd:1.7.0' }"

    input:
    tuple val(meta), path(reads)
    path(gene_split_file)
    path(dict_dir)
    path(freq_data)

    output:
    tuple val(meta), path("${prefix}/result/*"), emit: results
    path "versions.yml",                         emit: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args    = task.ext.args ?: ''
    prefix      = task.ext.prefix ?: "${meta.id}"
    def min_len = task.ext.args2 ?: '100'
    def fastq1  = reads[0]
    def fastq2  = reads.size() > 1 ? reads[1] : ''
    """
    mkdir -p ${prefix}

    hlahd.sh \\
        -t ${task.cpus} \\
        -m ${min_len} \\
        ${args} \\
        -f ${freq_data} \\
        ${fastq1} \\
        ${fastq2} \\
        ${gene_split_file} \\
        ${dict_dir} \\
        ${meta.id} \\
        ${prefix}

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        hlahd: \$(hlahd.sh --version 2>&1 | head -1 | sed 's/.*version //' || echo "1.7.0")
    END_VERSIONS
    """

    stub:
    prefix = task.ext.prefix ?: "${meta.id}"
    """
    mkdir -p ${prefix}/result
    touch ${prefix}/result/${meta.id}_final.result.txt

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        hlahd: 1.7.0
    END_VERSIONS
    """
}
