process CREATE_OUTSIDE_CALLS {
    tag "$meta.id"
    label 'process_single'

    input:
    tuple val(meta), path(call_files)

    output:
    tuple val(meta), path("*.outside.tsv"), emit: outside_calls
    path "versions.yml",                    emit: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def prefix = task.ext.prefix ?: "${meta.id}"
    """
    #!/usr/bin/env python3
    \"\"\"
    Parse PGx tool outputs and create PharmCAT outside calls TSV.
    Processes files in priority order: Aldy, Stargazer, StellarPGx, Cyrius.
    For the same gene, later tools override earlier ones.
    \"\"\"
    import os
    import glob

    def parse_aldy(filepath):
        \"\"\"Parse Aldy .aldy output. Extract gene and genotype from comment headers.\"\"\"
        gene = None
        diplotype = None
        with open(filepath) as f:
            for line in f:
                line = line.strip()
                if line.startswith('#Gene:'):
                    gene = line.split(':', 1)[1].strip()
                elif line.startswith('#Genotype:'):
                    diplotype = line.split(':', 1)[1].strip()
        if gene and diplotype:
            return [(gene, diplotype)]
        return []

    def parse_stargazer(filepath):
        \"\"\"Parse Stargazer _genotype.txt output. Tab-separated with header row.\"\"\"
        results = []
        with open(filepath) as f:
            header = None
            for line in f:
                line = line.strip()
                if not line or line.startswith('#'):
                    continue
                fields = line.split('\\t')
                if header is None:
                    header = [h.lower() for h in fields]
                    continue
                # Look for gene and genotype/diplotype columns
                gene_idx = None
                geno_idx = None
                for i, h in enumerate(header):
                    if 'gene' in h:
                        gene_idx = i
                    if any(k in h for k in ['genotype', 'diplotype', 'haplotype']):
                        geno_idx = i
                if gene_idx is not None and geno_idx is not None:
                    if gene_idx < len(fields) and geno_idx < len(fields):
                        gene = fields[gene_idx].strip()
                        diplotype = fields[geno_idx].strip()
                        if gene and diplotype and diplotype != '.':
                            results.append((gene, diplotype))
        return results

    def parse_stellarpgx(filepath):
        \"\"\"Parse StellarPGx .stellarpgx.txt output.\"\"\"
        results = []
        with open(filepath) as f:
            header = None
            for line in f:
                line = line.strip()
                if not line or line.startswith('#'):
                    continue
                fields = line.split('\\t')
                if header is None:
                    header = [h.lower() for h in fields]
                    continue
                # Look for gene and diplotype columns
                gene_idx = None
                geno_idx = None
                for i, h in enumerate(header):
                    if 'gene' in h:
                        gene_idx = i
                    if any(k in h for k in ['diplotype', 'genotype', 'call']):
                        geno_idx = i
                if gene_idx is not None and geno_idx is not None:
                    if gene_idx < len(fields) and geno_idx < len(fields):
                        gene = fields[gene_idx].strip()
                        diplotype = fields[geno_idx].strip()
                        if gene and diplotype and diplotype != '.':
                            results.append((gene, diplotype))
                elif len(fields) >= 2:
                    # Fallback: assume first=gene, second=diplotype
                    gene = fields[0].strip()
                    diplotype = fields[1].strip()
                    if gene and diplotype and diplotype != '.' and not gene.startswith('sample'):
                        results.append((gene, diplotype))
        return results

    def parse_cyrius(filepath):
        \"\"\"Parse Cyrius .tsv output. Format: Sample, Genotype, Filter.\"\"\"
        results = []
        with open(filepath) as f:
            header = None
            for line in f:
                line = line.strip()
                if not line or line.startswith('#'):
                    continue
                fields = line.split('\\t')
                if header is None:
                    header = [h.lower() for h in fields]
                    continue
                # Cyrius output: Sample, Genotype, Filter
                geno_idx = None
                filter_idx = None
                for i, h in enumerate(header):
                    if 'genotype' in h:
                        geno_idx = i
                    if 'filter' in h:
                        filter_idx = i
                if geno_idx is not None and geno_idx < len(fields):
                    genotype = fields[geno_idx].strip()
                    filter_val = fields[filter_idx].strip() if filter_idx is not None and filter_idx < len(fields) else 'PASS'
                    if genotype and genotype != '.' and filter_val == 'PASS':
                        results.append(('CYP2D6', genotype))
        return results

    # Collect all input files
    input_files = glob.glob('*')

    # Sort into priority groups: Aldy first, then Stargazer, StellarPGx, Cyrius last (highest priority)
    aldy_files = sorted(f for f in input_files if f.endswith('.aldy'))
    stargazer_files = sorted(f for f in input_files if f.endswith('_genotype.txt'))
    stellarpgx_files = sorted(f for f in input_files if f.endswith('.stellarpgx.txt'))
    cyrius_files = sorted(f for f in input_files if f.endswith('.tsv') and not f.endswith('.outside.tsv') and f != 'versions.yml')

    # Process in priority order (later overrides earlier for same gene)
    gene_calls = {}
    for filepath in aldy_files:
        for gene, diplotype in parse_aldy(filepath):
            gene_calls[gene] = diplotype

    for filepath in stargazer_files:
        for gene, diplotype in parse_stargazer(filepath):
            gene_calls[gene] = diplotype

    for filepath in stellarpgx_files:
        for gene, diplotype in parse_stellarpgx(filepath):
            gene_calls[gene] = diplotype

    for filepath in cyrius_files:
        for gene, diplotype in parse_cyrius(filepath):
            gene_calls[gene] = diplotype

    # Write PharmCAT outside calls TSV
    with open('${prefix}.outside.tsv', 'w') as f:
        f.write('#PharmCAT Outside Calls - generated by PrecisionPGx\\n')
        for gene in sorted(gene_calls.keys()):
            f.write(f'{gene}\\t{gene_calls[gene]}\\n')

    # Write versions
    with open('versions.yml', 'w') as f:
        f.write('"${task.process}":\\n')
        f.write('    create_outside_calls: 1.0.0\\n')
    """

    stub:
    def prefix = task.ext.prefix ?: "${meta.id}"
    """
    touch ${prefix}.outside.tsv

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        create_outside_calls: 1.0.0
    END_VERSIONS
    """
}
