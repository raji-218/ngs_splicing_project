#!/usr/bin/env bash
# Step 1: reference files, FASTQ download, raw QC, trimming.
source "$(dirname "$0")/00_config.sh"

# ---- GENCODE v39 (same release as Farhadieh & Ghaedi 2023) ----------------
BASE=https://ftp.ebi.ac.uk/pub/databases/gencode/Gencode_human/release_39
cd "$REF"
[ -f "$(basename $GENOME_FA)" ] || { wget -q $BASE/GRCh38.p13.genome.fa.gz && gunzip GRCh38.p13.genome.fa.gz; }
[ -f "$(basename $GTF)" ]       || { wget -q $BASE/gencode.v39.annotation.gtf.gz && gunzip gencode.v39.annotation.gtf.gz; }
[ -f "$(basename $TX_FA)" ]     || { wget -q $BASE/gencode.v39.transcripts.fa.gz && gunzip gencode.v39.transcripts.fa.gz; }

# ---- Download neuron samples listed in samples.tsv -------------------------
cd "$FASTQ"
tail -n +2 "$SAMPLES" | while IFS=$'\t' read -r sid srr grp braak; do
    if [ ! -f "${sid}.fastq.gz" ]; then
        prefetch "$srr" -O "$FASTQ/sra"
        fasterq-dump "$FASTQ/sra/$srr" -O "$FASTQ" -e "$THREADS" --split-files
        # single-end: file is SRRxxxx.fastq
        mv "${srr}.fastq" "${sid}.fastq"
        gzip "${sid}.fastq"
    fi
done

# ---- Raw QC ----------------------------------------------------------------
mkdir -p "$QC/fastqc_raw"
fastqc -t "$THREADS" -o "$QC/fastqc_raw" "$FASTQ"/*.fastq.gz
multiqc "$QC/fastqc_raw" -o "$QC/multiqc_raw"

# ---- Trimming (paper: Trim Galore, minimum Phred 20) -----------------------
for f in "$FASTQ"/*.fastq.gz; do
    trim_galore --quality 20 --length 20 --cores 4 \
        --fastqc --fastqc_args "--outdir $QC/fastqc_trimmed" \
        -o "$TRIM" "$f"
done
mkdir -p "$QC/fastqc_trimmed"
multiqc "$QC/fastqc_trimmed" "$TRIM" -o "$QC/multiqc_trimmed"
