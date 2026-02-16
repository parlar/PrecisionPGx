//
// CNV calling subworkflow: CNVkit (general) + Cyrius (CYP2D6-specific)
//

// NOTE: cnvkit/batch must be installed via `nf-core modules install cnvkit/batch`
// include { CNVKIT_BATCH } from '../../modules/nf-core/cnvkit/batch/main'
include { CYRIUS       } from '../../modules/local/cyrius/main'

workflow CNV_CALLING {

    take:
        ch_bam_bai        // channel: [ val(meta), path(bam), path(bai) ]
        ch_ref_fasta      // channel: [ val(meta), path(fasta) ]
        ch_ref_fasta_fai  // channel: [ val(meta), path(fai) ]
        ch_target_bed     // channel: [ val(meta), path(bed), path(tbi) ]

    main:
        ch_versions   = Channel.empty()
        ch_cnvkit_cns = Channel.empty()
        ch_cnvkit_cnr = Channel.empty()

        // CNVkit - general-purpose CNV calling
        // NOTE: Uncomment after running `nf-core modules install cnvkit/batch`
        // ch_cnvkit_reference = params.cnvkit_reference
        //                       ? Channel.fromPath(params.cnvkit_reference).collect()
        //                       : Channel.value([])
        // CNVKIT_BATCH (
        //     ch_bam_bai.map { meta, bam, bai -> [meta, bam, []] },
        //     ch_ref_fasta.map { _meta, fasta -> fasta },
        //     ch_cnvkit_reference,
        //     ch_target_bed.map { _meta, bed, _tbi -> bed },
        // )
        // ch_cnvkit_cns = CNVKIT_BATCH.out.cns
        // ch_cnvkit_cnr = CNVKIT_BATCH.out.cnr
        // ch_versions   = ch_versions.mix(CNVKIT_BATCH.out.versions)

        // Cyrius - CYP2D6-specific CNV calling
        CYRIUS (
            ch_bam_bai,
            ch_ref_fasta,
            ch_ref_fasta_fai,
        )
        ch_versions = ch_versions.mix(CYRIUS.out.versions)

        // Unified CNV output
        ch_cnv_calls = Channel.empty().mix(
            ch_cnvkit_cns,
            CYRIUS.out.genotype,
        )

    emit:
        cnvkit_cns      = ch_cnvkit_cns           // channel: [ val(meta), path(cns) ]
        cnvkit_cnr      = ch_cnvkit_cnr           // channel: [ val(meta), path(cnr) ]
        cyrius_genotype = CYRIUS.out.genotype      // channel: [ val(meta), path(tsv) ]
        cnv_calls       = ch_cnv_calls             // channel: [ val(meta), path(calls) ] - unified
        versions        = ch_versions              // channel: [ path(versions.yml) ]
}
