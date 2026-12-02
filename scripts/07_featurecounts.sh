#!/bin/bash
#SBATCH --account=class-467713-ws-2026
#SBATCH --partition=pibu_el8
#SBATCH --job-name=featurecounts
#SBATCH --cpus-per-task=4
#SBATCH --mem=4G
#SBATCH --time=02:00:00
#SBATCH --output=logs/07_featurecounts/%x_%j.out
#SBATCH --error=logs/07_featurecounts/%x_%j.err

# 07_featurecounts.sh
# Count read pairs (fragments) per gene from all sorted BAM files

# Paired-end, reversely stranded library (RF = -s 2); reads counted on exons, summarised per gene_id
# Multimapping and ambiguous fragments are not counted (featureCounts default)

# Tool: featureCounts, Subread 2.0.6 (Apptainer container)
# Input: results/06_mapping/*.sorted.bam, reference/Mus_musculus.GRCm39.116.gtf
# Output: results/07_featurecounts/gene_counts.txt (count table), gene_counts.txt.summary (assignment statistics)
# Logs: logs/07_featurecounts/

# Usage: Submit from the project root after 06_map.sh has finished:
#   mkdir -p logs/07_featurecounts
#   sbatch scripts/07_featurecounts.sh

WORKDIR=${SLURM_SUBMIT_DIR:-$(pwd)}
BAMDIR=${WORKDIR}/results/06_mapping
GTF=${WORKDIR}/reference/Mus_musculus.GRCm39.116.gtf
OUTDIR=${WORKDIR}/results/07_featurecounts
CONTAINER=/containers/apptainer/subread_2.0.6.sif

mkdir -p "${OUTDIR}"

apptainer exec --bind /data:/data $CONTAINER \
    featureCounts \
        -T $SLURM_CPUS_PER_TASK \
        -p --countReadPairs \
        -s 2 \
        -t exon \
        -g gene_id \
        --extraAttributes gene_name,gene_biotype \
        -a $GTF \
        -o $OUTDIR/gene_counts.txt \
        $BAMDIR/*.sorted.bam