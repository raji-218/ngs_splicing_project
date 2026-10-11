#!/usr/bin/env bash
# Step 3: rMATS, AD (group 1) vs control (group 2).
source "$(dirname "$0")/00_config.sh"

# Build the comma-separated BAM lists rMATS expects.
awk -F'\t' -v bam="$BAM" 'NR>1 && $3=="AD"   {printf "%s%s/%s.bam", (n++?",":""), bam, $1}' "$SAMPLES" > "$RMATS/b1.txt"
awk -F'\t' -v bam="$BAM" 'NR>1 && $3=="CTRL" {printf "%s%s/%s.bam", (n++?",":""), bam, $1}' "$SAMPLES" > "$RMATS/b2.txt"

# -t single            : single-end reads
# --readLength 50      : max read length; --variableReadLength because trimming shortens some reads
# --libType            : change to fr-firststrand / fr-secondstrand if infer_experiment says stranded
# Annotated splice sites only (no --novelSS), matching the paper's use of rMATS + maser.
rmats.py \
    --b1 "$RMATS/b1.txt" \
    --b2 "$RMATS/b2.txt" \
    --gtf "$GTF" \
    -t single \
    --readLength "$READLEN" \
    --variableReadLength \
    --libType fr-unstranded \
    --nthread "$THREADS" \
    --od "$RMATS/out_AD_vs_CTRL" \
    --tmp "$RMATS/tmp_AD_vs_CTRL"

# Output: SE/A3SS/A5SS/MXE/RI .MATS.JC.txt and .MATS.JCEC.txt in out_AD_vs_CTRL/
# Positive IncLevelDifference = higher inclusion in group 1 (AD).
# Use JCEC (junction counts + exon body counts) as the main table, as maser does by default.

# ---------------------------------------------------------------------------
# Optional stage analysis (exploratory): rerun with different group lists, e.g.
#   AD Braak VI  vs  AD Braak V
#   AD (all)     vs  CTRL with Braak 0-II
# Write alternative b1/b2 files by filtering column 4 of samples.tsv, then
# call rmats.py again with a different --od / --tmp. For Braak as a continuous
# variable, do not use rMATS; take the PSI of your top events from the
# JCEC tables and correlate with Braak in R.
# ---------------------------------------------------------------------------
