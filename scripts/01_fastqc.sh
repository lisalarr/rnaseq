#!/bin/bash
#SBATCH --account=class-467713-ws-2026
#SBATCH --partition=pibu_el8
#SBATCH --job-name=fastqc
#SBATCH --cpus-per-task=4
#SBATCH --mem=2000M
#SBATCH --time=02:00:00
#SBATCH --output=logs/01_fastqc/fastqc_%j.out
#SBATCH --error=logs/01_fastqc/fastqc_%j.err

# 01_fastqc.sh 
# Quality control of raw reads 

# Run FastQC on all raw PE fastq-files to assess read counts, per-base quality, adapter content and other QC metrics
# Results summarised across samples by 02_multiqc.sh

# Tool: FastQC 0.12.1 (Apptainer container)
# Input: raw_data/*.fastq.gz (link to course read directory)
# Output: results/01_fastqc/<sample>_<mate>_fastqc.html / .zip
# Logs: logs/01_fastqc/

# Usage: Submit from the project root: 
#   mkdir -p logs/01_fastqc
#   sbatch scripts/01_fastqc.sh 

WORKDIR=${SLURM_SUBMIT_DIR:-$(pwd)}
CONTAINER=/containers/apptainer/fastqc-0.12.1.sif 
OUTDIR=$WORKDIR/results/01_fastqc

mkdir -p "$OUTDIR" 

apptainer exec --bind /data:/data "$CONTAINER" \
    fastqc --threads "$SLURM_CPUS_PER_TASK" --outdir "$OUTDIR" "$WORKDIR/raw_data"/*.fastq.gz 