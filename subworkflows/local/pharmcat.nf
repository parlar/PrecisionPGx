//
// Run PharmCAT for pharmacogenomic interpretation
// Optionally integrates "outside calls" from haplotype callers (Aldy, Stargazer,
// StellarPGx) and CNV callers (Cyrius) to supplement VCF-based variant data.
//

include { PHARMCAT_PIPELINE     } from '../../modules/local/pharmcat/pipeline/main'
include { CREATE_OUTSIDE_CALLS  } from '../../modules/local/create_outside_calls/main'

workflow PHARMCAT {

    take:
        ch_vcf                // channel: [ val(meta), path(vcf) ]
        ch_positions_vcf      // channel: [ path(positions_vcf) ]
        ch_positions_vcf_tbi  // channel: [ path(positions_vcf_tbi) ]
        ch_pgx_calls          // channel: [ val(meta), [path(call_files)] ] - grouped PGx tool outputs per sample

    main:
        ch_versions = Channel.empty()

        // Create outside calls TSV from PGx tool outputs (if any)
        CREATE_OUTSIDE_CALLS (
            ch_pgx_calls,
        )
        ch_versions = ch_versions.mix(CREATE_OUTSIDE_CALLS.out.versions)

        // Join VCF with outside calls; samples without outside calls get empty []
        ch_pharmcat_input = ch_vcf
            .join(CREATE_OUTSIDE_CALLS.out.outside_calls, remainder: true)
            .map { meta, vcf, outside_calls -> [meta, vcf, outside_calls ?: []] }

        PHARMCAT_PIPELINE (
            ch_pharmcat_input,
            ch_positions_vcf,
            ch_positions_vcf_tbi,
        )
        ch_versions = ch_versions.mix(PHARMCAT_PIPELINE.out.versions)

    emit:
        json_report    = PHARMCAT_PIPELINE.out.json_report     // channel: [ val(meta), path(json) ]
        html_report    = PHARMCAT_PIPELINE.out.html_report     // channel: [ val(meta), path(html) ]
        phenotype_tsv  = PHARMCAT_PIPELINE.out.phenotype_tsv   // channel: [ val(meta), path(tsv) ]
        match_json     = PHARMCAT_PIPELINE.out.match_json      // channel: [ val(meta), path(json) ]
        outside_calls  = CREATE_OUTSIDE_CALLS.out.outside_calls // channel: [ val(meta), path(tsv) ]
        versions       = ch_versions                           // channel: [ path(versions.yml) ]
}
