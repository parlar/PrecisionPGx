# CLAUDE.md

## Project Overview

This repository contains an **nf-core–style pharmacogenomics (PGx) pipeline** implemented using **Nextflow DSL2**.

The pipeline is designed to:
- Process short-read sequencing data for pharmacogenomic analysis
- Perform variant calling and/or allele typing for pharmacogenes
- Produce clinically interpretable outputs (e.g. star alleles, diplotypes, predicted phenotypes)
- Follow nf-core best practices for reproducibility, portability, and maintainability

The pipeline may integrate tools such as (examples):
- Alignment: BWA / DRAGEN
- Variant calling: GATK / DeepVariant
- PGx-specific callers: Stargazer, Aldy, Cyrius, PGxPOP, or similar
- Annotation: VEP, PharmCAT
- QC and reporting: MultiQC

---

## Core Principles

When making changes or suggestions, **always** prioritize:

1. **nf-core compliance**
   - Follow nf-core pipeline structure and conventions
   - Respect `nextflow.config`, `conf/`, `modules/`, `subworkflows/`
   - Prefer reusable nf-core modules over custom processes
   - Keep pipeline lintable with `nf-core lint`

2. **Reproducibility**
   - No hard-coded paths
   - All tools must be version-pinned via containers or conda
   - Deterministic outputs where possible
   - Avoid non-deterministic random seeds unless explicitly required

3. **Clinical correctness**
   - Be conservative with assumptions
   - Clearly separate research outputs from clinically relevant interpretations
   - Preserve raw evidence (VCF, BAM, metrics) for traceability
   - Do not silently discard low-confidence or ambiguous calls

4. **Transparency**
   - Prefer explicit parameters over hidden logic
   - Log important decisions and tool versions
   - Outputs should be explainable and auditable

---

## Nextflow / nf-core Conventions

### Pipeline Structure

- Use **DSL2**
- Organize code into:
  - `modules/` (nf-core modules only)
  - `subworkflows/` (pipeline-specific logic)
  - `workflows/` (top-level orchestration)
- Avoid large monolithic processes

### Parameters

- All user-facing options must be defined in:
  - `nextflow.config`
  - `conf/schema.json`
- Provide sensible defaults
- Document parameters clearly

### Channels & Data Flow

- Prefer typed tuples: `(meta, file)`
- Use `meta` maps with keys like:
  - `id`
  - `sample`
  - `lane`
  - `platform`
- Never overload tuple positions with multiple meanings

---

## Containers & Environments

- Prefer **Docker/Singularity containers** provided by nf-core
- Conda environments should be:
  - Minimal
  - Version-pinned
  - One environment per module
- Never mix system tools with containerized tools

---

## Pharmacogenomics-Specific Guidance

When working on PGx-related logic:

- Assume complex loci (e.g. CYP2D6, CYP2C19, HLA)
- Be explicit about:
  - Reference genome (GRCh37 vs GRCh38)
  - Gene definitions
  - Allele databases and versions
- Star allele definitions must be versioned and traceable
- Avoid hard-coding allele rules into Nextflow logic when possible

If results are heuristic or probabilistic:
- Label them clearly
- Preserve confidence scores
- Do not over-interpret results

---

## Outputs

All outputs should be:

- Well-structured
- Sample-centric
- Machine-readable (CSV/TSV/JSON)
- Human-readable summaries where appropriate

Expected output categories:
- QC metrics
- Raw variant data
- PGx allele/diplotype calls
- Phenotype predictions
- Summary reports (e.g. MultiQC)

---

## Testing & Validation

- Prefer small test datasets
- Keep tests fast and deterministic
- When changing logic, consider:
  - Regression risk
  - Backward compatibility
  - Schema changes

---

## What Claude Should and Should Not Do

### DO:
- Refactor for clarity and nf-core compliance
- Suggest improvements to robustness and readability
- Point out potential biological or clinical pitfalls
- Ask clarifying questions if assumptions are unclear
- Document all changes to the code in the changes.txt file

### DO NOT:
- Invent biological rules or allele definitions
- Assume clinical validity without evidence
- Break nf-core conventions for convenience
- Introduce silent behavior changes
