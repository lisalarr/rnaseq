#!/bin/bash
#SBATCH --account=class-467713-ws-2026
#SBATCH --partition=pibu_el8
#SBATCH --job-name=hisat2_map
#SBATCH --array=1-15
#SBATCH --cpus-per-task=8
#SBATCH --mem=16G
#SBATCH --time=04:00:00
#SBATCH --output=logs/06_map/%x_%A_%a.out
#SBATCH --error=logs/06_map/%x_%A_%a.err

# 06_map.sh
# Map trimmed reads to the mouse reference genome, convert to BAM, sort and index

# One array task per sample (row in metadata/samples.tsv, header skipped)
# HISAT2 with strandedness RF (strand-specific library); SAM output is piped directly into
# samtools sort, which converts to BAM, sorts by coordinate and writes the index in one step (no SAM stored)

# Tools: HISAT2 2.2.1, Samtools 1.20 (Apptainer container)
# Input: results/03_trimmed_reads/<sample>_1/2.trimmed.fastq.gz, reference/hisat2_index/genome.*.ht2
# Output: results/06_mapping/<sample>.sorted.bam/.bai, <sample>_hisat2_summary.txt (alignment statistics)
# Logs: logs/06_map/

# Usage: Submit from the project root after 03_fastqc_trimmed.sh and 05_build.sh have finished:
#   mkdir -p logs/06_map
#   sbatch scripts/06_map.sh

WORKDIR=${SLURM_SUBMIT_DIR:-$(pwd)}
INDEX=$WORKDIR/reference/hisat2_index/genome
TRIMDIR=$WORKDIR/results/03_trimmed_reads
OUTDIR=$WORKDIR/results/06_mapping
SIF=/containers/apptainer/hisat2_samtools_408dfd02f175cd88.sif

cd $WORKDIR
mkdir -p $OUTDIR

# Get sample ID for this array task (skip header line)
SAMPLE=$(awk -v i=$SLURM_ARRAY_TASK_ID 'NR == i + 1 {print $1}' metadata/samples.tsv)
echo "Processing sample: $SAMPLE"

TMPDIR_SORT=$OUTDIR/tmp_${SAMPLE}
mkdir -p $TMPDIR_SORT

apptainer exec --bind /data:/data $SIF /bin/bash -c "
set -o pipefail
hisat2 -p 8 -x $INDEX \
    -1 $TRIMDIR/${SAMPLE}_1.trimmed.fastq.gz \
    -2 $TRIMDIR/${SAMPLE}_2.trimmed.fastq.gz \
    --rna-strandness RF \
    --summary-file $OUTDIR/${SAMPLE}_hisat2_summary.txt \
| samtools sort -m 1G -@ 4 -T $TMPDIR_SORT/${SAMPLE} \
    -o $OUTDIR/${SAMPLE}.sorted.bam##idx##$OUTDIR/${SAMPLE}.sorted.bam.bai \
    --write-index
"

rm -rf $TMPDIR_SORT