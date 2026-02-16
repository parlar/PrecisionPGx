//
// HLA calling subworkflow: OptiType (class I), HLA-HD (class I + II), T1K (class I + II + KIR)
//

include { OPTITYPE } from '../../modules/local/optitype/main'
include { HLAHD    } from '../../modules/local/hlahd/main'
include { T1K      } from '../../modules/local/t1k/main'

workflow HLA_CALLING {

    take:
        ch_bam_bai   // channel: [ val(meta), path(bam), path(bai) ] - for OptiType
        ch_reads     // channel: [ val(meta), path(reads) ] - FASTQ for HLA-HD and T1K

    main:
        ch_versions = Channel.empty()

        // OptiType - works from BAM input (HLA class I only)
        OPTITYPE (
            ch_bam_bai,
        )
        ch_versions = ch_versions.mix(OPTITYPE.out.versions)

        // HLA-HD - requires FASTQ input (HLA class I + II)
        ch_hlahd_gene_split = params.hlahd_gene_split_file
                              ? Channel.fromPath(params.hlahd_gene_split_file).collect()
                              : Channel.value([])
        ch_hlahd_dict       = params.hlahd_dict_dir
                              ? Channel.fromPath(params.hlahd_dict_dir).collect()
                              : Channel.value([])
        ch_hlahd_freq       = params.hlahd_freq_data
                              ? Channel.fromPath(params.hlahd_freq_data).collect()
                              : Channel.value([])

        HLAHD (
            ch_reads,
            ch_hlahd_gene_split,
            ch_hlahd_dict,
            ch_hlahd_freq,
        )
        ch_versions = ch_versions.mix(HLAHD.out.versions)

        // T1K - works from FASTQ input (HLA class I + II, optionally KIR)
        ch_t1k_reference = params.t1k_reference
                           ? Channel.fromPath(params.t1k_reference).collect()
                           : Channel.value([])

        T1K (
            ch_reads,
            ch_t1k_reference,
        )
        ch_versions = ch_versions.mix(T1K.out.versions)

        // Unified HLA output
        ch_hla_types = Channel.empty().mix(
            OPTITYPE.out.hla_type,
            HLAHD.out.results,
            T1K.out.genotype,
        )

    emit:
        optitype_hla  = OPTITYPE.out.hla_type       // channel: [ val(meta), path(tsv) ]
        optitype_pdf  = OPTITYPE.out.coverage_plot   // channel: [ val(meta), path(pdf) ]
        hlahd_results = HLAHD.out.results            // channel: [ val(meta), path(results) ]
        t1k_genotype  = T1K.out.genotype             // channel: [ val(meta), path(tsv) ]
        hla_types     = ch_hla_types                 // channel: [ val(meta), path(types) ] - unified
        versions      = ch_versions                  // channel: [ path(versions.yml) ]
}
