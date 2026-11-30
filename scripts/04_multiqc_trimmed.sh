#!/bin/bash
#SBATCH --account=class-467713-ws-2026
#SBATCH --partition=pibu_el8
#SBATCH --job-name=multiqc_trimmed
#SBATCH --cpus-per-task=1
#SBATCH --mem=2000M
#SBATCH --time=00:30:00
#SBATCH --output=logs/04_multiqc_trimmed/%x_%j.out
#SBATCH --error=logs/04_multiqc_trimmed/%x_%j.err

# 04_multiqc_trimmed.sh
# Summary report of trimming (fastp) and QC of trimmed reads (FastQC)

# Combine fastp reports and FastQC reports of trimmed reads from 03_fastqc_trimmed.sh into one report across samples

# Tool: MultiQC 1.33 (Apptainer container)
# Input: results/03_trimmed_reads/*_fastp.json, results/03_fastqc_trimmed/*_fastqc.zip
# Output: results/04_multiqc_trimmed/multiqc_report.html
# Logs: logs/04_multiqc_trimmed/

# Usage: Submit from the project root after all array tasks of 03_fastqc_trimmed.sh have finished:
#   mkdir -p logs/04_multiqc_trimmed
#   sbatch scripts/04_multiqc_trimmed.sh

WORKDIR=${SLURM_SUBMIT_DIR:-$(pwd)}
CONTAINER=/containers/apptainer/multiqc-1.33.sif
OUTDIR=$WORKDIR/results/04_multiqc_trimmed

cd $WORKDIR
mkdir -p $OUTDIR

apptainer exec --bind /data:/data /containers/apptainer/multiqc-1.33.sif \
    multiqc results/03_trimmed_reads results/03_fastqc_trimmed -o $OUTDIR