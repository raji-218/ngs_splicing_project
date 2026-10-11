#!/usr/bin/env bash
# Step 2: STAR index, alignment, BAM QC, strandedness check, Salmon quantification.
source "$(dirname "$0")/00_config.sh"

# ---- STAR index (needs roughly 30 GB RAM) ----------------------------------
# sjdbOverhang = read length - 1
if [ ! -f "$STAR_IDX/SA" ]; then
    mkdir -p "$STAR_IDX"
    STAR --runMode genomeGenerate --runThreadN "$THREADS" \
         --genomeDir "$STAR_IDX" \
         --genomeFastaFiles "$GENOME_FA" \
         --sjdbGTFfile "$GTF" \
         --sjdbOverhang $((READLEN - 1))
fi

# ---- Align each trimmed sample ---------------------------------------------
tail -n +2 "$SAMPLES" | while IFS=$'\t' read -r sid srr grp braak; do
    [ -f "$BAM/${sid}.bam" ] && continue
    STAR --runThreadN "$THREADS" \
         --genomeDir "$STAR_IDX" \
         --readFilesIn "$TRIM/${sid}_trimmed.fq.gz" \
         --readFilesCommand zcat \
         --outSAMtype BAM SortedByCoordinate \
         --outSAMstrandField intronMotif \
         --outFileNamePrefix "$BAM/${sid}_"
    mv "$BAM/${sid}_Aligned.sortedByCoord.out.bam" "$BAM/${sid}.bam"
    samtools index "$BAM/${sid}.bam"
done

# ---- BAM QC ----------------------------------------------------------------
mkdir -p "$QC/qualimap"
tail -n +2 "$SAMPLES" | while IFS=$'\t' read -r sid srr grp braak; do
    qualimap rnaseq -bam "$BAM/${sid}.bam" -gtf "$GTF" \
        -outdir "$QC/qualimap/$sid" --java-mem-size=8G
done
multiqc "$BAM" "$QC/qualimap" -o "$QC/multiqc_bam"

# ---- Strandedness check (decides the rMATS --libType value) ----------------
# Convert the GTF to BED12 first:  gtf2bed or UCSC gtfToGenePred + genePredToBed
# Then, on one or two BAMs:
#   infer_experiment.py -r gencode.v39.bed12 -i $BAM/<sample>.bam
# "1++,1--,2+-,2-+" ~ 0.5/0.5 means unstranded -> use --libType fr-unstranded.

# ---- Salmon (transcript abundances; used for DTU and for the SUPPA2 check) --
if [ ! -d "$SALMON/idx" ]; then
    # decoy-aware index is better; this simple version is fine for a term paper
    salmon index -t "$TX_FA" -i "$SALMON/idx" -k 31 -p "$THREADS" --gencode
fi
tail -n +2 "$SAMPLES" | while IFS=$'\t' read -r sid srr grp braak; do
    [ -d "$SALMON/$sid" ] && continue
    salmon quant -i "$SALMON/idx" -l A -r "$TRIM/${sid}_trimmed.fq.gz" \
        -p "$THREADS" --validateMappings -o "$SALMON/$sid"
done
