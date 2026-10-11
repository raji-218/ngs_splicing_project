#!/usr/bin/env bash
# Shared settings. Source this at the top of every other script:  source 00_config.sh
set -euo pipefail

export PROJ="$HOME/ad_splicing"
export THREADS=8
export READLEN=50                      # GSE125050 neurons: ~50 bp single-end
export REF="$PROJ/ref"
export FASTQ="$PROJ/fastq"
export TRIM="$PROJ/trimmed"
export QC="$PROJ/qc"
export BAM="$PROJ/bam"
export RMATS="$PROJ/rmats"
export SALMON="$PROJ/salmon"
export SUPPA="$PROJ/suppa"
export RES="$PROJ/results"

export GENOME_FA="$REF/GRCh38.p13.genome.fa"
export GTF="$REF/gencode.v39.annotation.gtf"
export TX_FA="$REF/gencode.v39.transcripts.fa"
export STAR_IDX="$REF/star_idx"

# samples.tsv columns (tab separated, with header):
# sample_id   srr   group   braak
# group is "AD" or "CTRL". Build it from the SRA run table + GEO metadata
# (neuron samples only: 21 AD, 21 control).
export SAMPLES="$PROJ/samples.tsv"

mkdir -p "$REF" "$FASTQ" "$TRIM" "$QC" "$BAM" "$RMATS" "$SALMON" "$SUPPA" "$RES"

# ---------------------------------------------------------------------------
# One-time environment setup (run these by hand once, not on every source):
#
#   mamba create -n adsplice -c conda-forge -c bioconda \
#       sra-tools fastqc multiqc trim-galore star=2.7.10a salmon samtools \
#       qualimap rmats suppa rseqc r-base
#   conda activate adsplice
#
# The paper used rMATS 4.1.2; the bioconda package may install a newer 4.x.
# That is fine, just record the version you used in your Methods subsection.
# ---------------------------------------------------------------------------
