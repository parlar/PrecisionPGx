//
// Star allele / haplotype calling subworkflow: Stargazer, Aldy, StellarPGx
//

include { STARGAZER  } from '../../modules/local/stargazer/main'
include { ALDY       } from '../../modules/local/aldy/main'
include { STELLARPGX } from '../../modules/local/stellarpgx/main'

workflow HAPLOTYPE_CALLING {

    take:
        ch_bam_bai        // channel: [ val(meta), path(bam), path(bai) ]
        ch_vcf            // channel: [ val(meta), path(vcf) ]
        ch_ref_fasta      // channel: [ val(meta), path(fasta) ]
        ch_ref_fasta_fai  // channel: [ val(meta), path(fai) ]

    main:
        ch_versions = Channel.empty()

        // Stargazer - needs BAM + VCF + reference + data directory
        ch_stargazer_data = params.stargazer_data_dir
                            ? Channel.fromPath(params.stargazer_data_dir).collect()
                            : Channel.value([])

        STARGAZER (
            ch_bam_bai,
            ch_vcf,
            ch_ref_fasta,
            ch_stargazer_data,
        )
        ch_versions = ch_versions.mix(STARGAZER.out.versions)

        // Aldy - scatter per gene from comma-separated gene list
        ch_aldy_genes = params.aldy_target_genes
                        ? Channel.fromList(params.aldy_target_genes.tokenize(',').collect { it.trim() })
                        : Channel.empty()

        ch_aldy_input = ch_bam_bai
            .combine(ch_aldy_genes)
            .map { meta, bam, bai, gene -> [meta, bam, bai, gene] }

        ALDY (
            ch_aldy_input,
        )
        ch_versions = ch_versions.mix(ALDY.out.versions)

        // StellarPGx - CYP2D6-focused
        STELLARPGX (
            ch_bam_bai,
            ch_ref_fasta,
            ch_ref_fasta_fai,
        )
        ch_versions = ch_versions.mix(STELLARPGX.out.versions)

        // Unified star allele output
        ch_star_allele_calls = Channel.empty().mix(
            STARGAZER.out.genotype,
            ALDY.out.genotype,
            STELLARPGX.out.calls,
        )

    emit:
        stargazer_genotype = STARGAZER.out.genotype     // channel: [ val(meta), path(txt) ]
        aldy_genotype      = ALDY.out.genotype          // channel: [ val(meta), path(aldy) ]
        stellarpgx_calls   = STELLARPGX.out.calls       // channel: [ val(meta), path(txt) ]
        star_allele_calls  = ch_star_allele_calls       // channel: [ val(meta), path(calls) ] - unified
        versions           = ch_versions                // channel: [ path(versions.yml) ]
}
