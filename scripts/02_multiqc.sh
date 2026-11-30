#!/bin/bash
#SBATCH --account=class-467713-ws-2026
#SBATCH --partition=pibu_el8
#SBATCH --job-name=multiqc
#SBATCH --cpus-per-task=1
#SBATCH --mem=2000M
#SBATCH --time=00:30:00
#SBATCH --output=logs/02_multiqc/multiqc_%j.out
#SBATCH --error=logs/02_multiqc/multiqc_%j.err

# 02_multiqc.sh
# Summary report of FastQC results (raw reads)

# Combine all FastQC reports from 01_fastqc.sh into one report across samples

# Tool: MultiQC 1.33 (Apptainer container)
# Input: results/01_fastqc/*_fastqc.zip
# Output: results/02_multiqc/multiqc_report.html
# Logs: logs/02_multiqc/

# Usage: Submit from the project root after 01_fastqc.sh has finished:
#   mkdir -p logs/02_multiqc
#   sbatch scripts/02_multiqc.sh

WORKDIR=${SLURM_SUBMIT_DIR:-$(pwd)}
CONTAINER=/containers/apptainer/multiqc-1.33.sif
OUTDIR=$WORKDIR/results/02_multiqc

mkdir -p "$OUTDIR"

apptainer exec --bind /data:/data "$CONTAINER" \
    multiqc "$WORKDIR/results/01_fastqc" -o "$OUTDIR"