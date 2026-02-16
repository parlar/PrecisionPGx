# SMD-Bioinformatics-Lund/precisionpgx

## Introduction

**PrecisionPGx** is an nf-core-style Nextflow DSL2 pipeline for pharmacogenomic (PGx) analysis of short-read sequencing data. It takes FASTQ files as input, performs alignment, variant calling, and a suite of PGx-specific analyses — including star allele calling, CNV detection, HLA typing, and clinical PGx interpretation via PharmCAT — to produce clinically actionable reports with predicted drug-response phenotypes.

### Pipeline Overview

```
FASTQ ─→ Alignment ─→ BAM QC ─→ Variant Calling ─→ PGx Analysis ─→ Reports
                                       │
                         ┌──────────────┼──────────────┐
                         ▼              ▼              ▼
                   Haplotype       CNV Calling     HLA Calling
                    Calling        (Cyrius)        (HLA-HD)
                  (Aldy, etc.)         │              │
                         │             │              │
                         ▼             ▼              ▼
                    Outside Calls ─→ PharmCAT ─→ PGx Reports
                                                       │
                                                       ▼
                                                    MultiQC
```

### Pipeline Steps

1. **Alignment** — BWA-MEM2 (default), BWA, BWA-MEME, or Sentieon BWA
2. **BAM QC** — Picard metrics, Mosdepth coverage, Qualimap, VerifyBamID2
3. **Variant Calling** — Sentieon Haplotyper (default), GATK4 HaplotypeCaller, or DeepVariant
4. **Haplotype / Star Allele Calling** — Stargazer, Aldy, or StellarPGx for pharmacogene star allele genotyping
5. **CNV Calling** — Cyrius for CYP2D6-specific copy number detection (CNVkit scaffold available)
6. **HLA Calling** — OptiType (class I), HLA-HD (class I+II), or T1K (class I+II + KIR)
7. **PharmCAT** — Clinical PGx interpretation producing diplotype calls, predicted phenotypes, and drug-response reports. Integrates results from haplotype callers and CNV callers via the "outside calls" mechanism.
8. **MultiQC** — Aggregated QC report with software versions

## Usage

> [!NOTE]
> If you are new to Nextflow and nf-core, please refer to [this page](https://nf-co.re/docs/usage/installation) on how to set-up Nextflow.

### Input Samplesheet

Prepare a samplesheet with your input data:

`samplesheet.csv`:

```csv
sample,fastq_1,fastq_2
SAMPLE1,SAMPLE1_R1_001.fastq.gz,SAMPLE1_R2_001.fastq.gz
SAMPLE2,SAMPLE2_R1_001.fastq.gz,SAMPLE2_R2_001.fastq.gz
```

Each row represents a pair of FASTQ files (paired-end).

### Basic Run

```bash
nextflow run SMD-Bioinformatics-Lund/precisionpgx \
   -profile <docker/singularity> \
   --input samplesheet.csv \
   --fasta /path/to/reference.fasta \
   --outdir results
```

### Enabling PGx Features

PGx features are disabled by default. Enable them with the corresponding parameters:

```bash
nextflow run SMD-Bioinformatics-Lund/precisionpgx \
   -profile docker \
   --input samplesheet.csv \
   --fasta /path/to/reference.fasta \
   --outdir results \
   --pharmcat true \
   --haplotype_caller aldy \
   --aldy_target_genes 'CYP2D6,CYP2C19,CYP2C9' \
   --cnv_caller cyrius \
   --hla_caller hlahd \
   --hlahd_gene_split_file /path/to/gene_split_file \
   --hlahd_dict_dir /path/to/dict/ \
   --hlahd_freq_data /path/to/freq_data/
```

### PGx Parameters

| Parameter | Values | Description |
|-----------|--------|-------------|
| `--pharmcat` | `true` / `null` | Enable PharmCAT clinical PGx interpretation |
| `--haplotype_caller` | `stargazer`, `aldy`, `stellarpgx` | Star allele / haplotype caller |
| `--cnv_caller` | `cyrius`, `cnvkit`, `both` | CNV calling tool(s) |
| `--hla_caller` | `optitype`, `hlahd`, `t1k`, `all` | HLA typing tool |
| `--variant_caller` | `sentieon`, `gatk4`, `deepvariant` | Variant caller |

When haplotype callers and/or CNV callers are active alongside PharmCAT, their results are automatically passed to PharmCAT as "outside calls" — providing more accurate star allele and copy number information for complex pharmacogenes like CYP2D6.

### Test Profiles

```bash
# Minimal test (alignment + variant calling only)
nextflow run main.nf -profile test,docker --outdir results

# Stub test for all PGx features (validates channel wiring, no real tools)
nextflow run main.nf -profile test_pgx_stub,docker -stub --outdir results

# PharmCAT-only test
nextflow run main.nf -profile test_pharmcat,docker --outdir results

# CNV calling test (Cyrius)
nextflow run main.nf -profile test_cnv,docker --outdir results
```

> [!WARNING]
> Please provide pipeline parameters via the CLI or Nextflow `-params-file` option. Custom config files including those provided by the `-c` Nextflow option can be used to provide any configuration _**except for parameters**_; see [docs](https://nf-co.re/docs/usage/getting_started/configuration#custom-configuration-files).

## Output

Results are organized by analysis type:

```
results/
  alignment/          # BAM/CRAM files
  qc_bam/             # BAM QC metrics (Picard, Mosdepth, Qualimap)
  variant_calling/    # VCF files from variant caller
  haplotype_calling/  # Star allele calls (Stargazer/Aldy/StellarPGx)
  cnv_calling/        # CNV results (Cyrius/CNVkit)
  hla_calling/        # HLA typing results (HLA-HD/OptiType)
  pharmcat/           # PharmCAT reports (JSON, HTML, phenotype TSV)
  multiqc/            # Aggregated QC report
  pipeline_info/      # Pipeline execution metadata
```

## Credits

PrecisionPGx was originally written by Ram Nanduri, Sailendra Pradhananga, Johan Fredriksson.

## Contributions and Support

If you would like to contribute to this pipeline, please see the [contributing guidelines](.github/CONTRIBUTING.md).

## Citations

If you use PrecisionPGx, please cite the tools used in your analysis:

- **PharmCAT**: Sangkuhl K, et al. _Clin Pharmacol Ther._ 2020. doi: [10.1002/cpt.1890](https://doi.org/10.1002/cpt.1890)
- **Aldy**: Ilic K, et al. _Nat Commun._ 2023. doi: [10.1038/s41467-023-36526-x](https://doi.org/10.1038/s41467-023-36526-x)
- **Cyrius**: Chen X, et al. _Pharmacogenomics J._ 2021. doi: [10.1038/s41397-021-00244-y](https://doi.org/10.1038/s41397-021-00244-y)
- **Stargazer**: Lee SB, et al. _Clin Pharmacol Ther._ 2019. doi: [10.1002/cpt.1552](https://doi.org/10.1002/cpt.1552)
- **StellarPGx**: Twesigomwe D, et al. _GigaScience._ 2022. doi: [10.1093/gigascience/giac091](https://doi.org/10.1093/gigascience/giac091)
- **HLA-HD**: Kawaguchi S, et al. _Hum Mol Genet._ 2017. doi: [10.1093/hmg/ddx382](https://doi.org/10.1093/hmg/ddx382)
- **OptiType**: Szolek A, et al. _Bioinformatics._ 2014. doi: [10.1093/bioinformatics/btu548](https://doi.org/10.1093/bioinformatics/btu548)
- **T1K**: Song L, et al. _Genome Res._ 2023. doi: [10.1101/gr.277585.122](https://doi.org/10.1101/gr.277585.122)

This pipeline uses code and infrastructure developed and maintained by the [nf-core](https://nf-co.re) community, reused here under the [MIT license](https://github.com/nf-core/tools/blob/main/LICENSE).

> **The nf-core framework for community-curated bioinformatics pipelines.**
>
> Philip Ewels, Alexander Peltzer, Sven Fillinger, Harshil Patel, Johannes Alneberg, Andreas Wilm, Maxime Ulysse Garcia, Paolo Di Tommaso & Sven Nahnsen.
>
> _Nat Biotechnol._ 2020 Feb 13. doi: [10.1038/s41587-020-0439-x](https://dx.doi.org/10.1038/s41587-020-0439-x).
