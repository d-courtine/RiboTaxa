#!/usr/bin/env bash

__author__='Oshma Chakoory'
__email__='oshma.chakoory@uca.fr'
__credits__=("Oshma")
__status__='Development'
__version__='1.4'

# Handling errors
set -o errexit # ensure script will stop in case of ignored error

#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
#
#       Taxonomic classification using sklearn classifier of QIIME
#
#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

# Activate virtual environment for RiboTaxa
CONDA_BASE=$($CONDA_EXE info --base)
source $CONDA_BASE/etc/profile.d/conda.sh
conda activate rachis-qiime2-2026.1 

echo ""
echo "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~" | tee /dev/fd/3
echo ">Taxonomic classification using sklearn classifier of QIIME ... $(date)" | tee /dev/fd/3
echo "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~" | tee /dev/fd/3
echo ""

#echo "Set up directories ..." | tee /dev/fd/3

CONFIG=$1

SHORTNAME=$2
echo "SHORTNAME = " >&2
printf '%s\n' "$SHORTNAME" >&2

RiboTaxa_DIR=$(awk '/^RiboTaxa_DIR/{print $3}' "${CONFIG}")

#Set up database directory
SKLEARN_DB=$(awk '/^SKLEARN_DB/{print $3}' "${CONFIG}")

#set up output directory
OUTPUT=$(awk '/^OUTPUT/{print $3}' "${CONFIG}")

RESULTS="$OUTPUT/$SHORTNAME"
TMPDIR="$RESULTS/data"
mkdir "$RESULTS/Taxonomy" $TMPDIR

THREAD=$(awk '/^THREAD/{print $3}' "${CONFIG}")
#echo "Number of threads used = $THREAD" | tee /dev/fd/3

CONFIDENCE=$(awk '/^CONFIDENCE/{print $3}' "${CONFIG}")
#echo "Confidence Threshold for taxonomic classification = $CONFIDENCE" | tee /dev/fd/3

BATCH=$(awk '/^BATCH/{print $3}' "${CONFIG}")
#echo "Number of reads to process per batch = $BATCH" | tee /dev/fd/3

TAXONOMY="$RESULTS"/Taxonomy/"$SHORTNAME"_SSU_taxonomy_abundance.tsv

if [ -f "$TAXONOMY" ]; then
    echo "Taxonomoy file : '${TAXONOMY}' is present."
else
    echo "Importing data ..." | tee /dev/fd/3
    echo "command line :" | tee /dev/fd/3
    echo "qiime tools import \
  --input-path $RESULTS/SSU_sequences/"$SHORTNAME"_SSU_sequences.fasta \
  --output-path $RESULTS/Taxonomy/"$SHORTNAME"_SSU_sequences_qiime2.qza \
  --type FeatureData[Sequence]" | tee /dev/fd/3

    #--------Importation des données dans QIIME 2
    qiime tools import \
        --input-path "$RESULTS"/SSU_sequences/"$SHORTNAME"_SSU_sequences.fasta \
        --output-path "$RESULTS"/Taxonomy/"$SHORTNAME"_SSU_sequences_qiime2.qza \
        --type FeatureData[Sequence]

    echo ">Classifying reconstructed sequences using sklearn_classifer..." | tee /dev/fd/3

    echo "command line :" | tee /dev/fd/3
    echo "qiime feature-classifier classify-sklearn \
  --i-classifier $SKLEARN_DB \
  --i-reads $RESULTS/Taxonomy/${SHORTNAME}_SSU_sequences_qiime2.qza  \
  --o-classification $RESULTS/Taxonomy/${SHORTNAME}_renamed_16S18S_recons_qiime2_taxonomy \
  --p-n-jobs $THREAD \
  --p-confidence $CONFIDENCE \
  --p-reads-per-batch $BATCH \
  --verbose \
  --p-read-orientation same" | tee /dev/fd/3

    qiime feature-classifier classify-sklearn \
        --i-classifier "$SKLEARN_DB" \
        --i-reads "$RESULTS"/Taxonomy/"$SHORTNAME"_SSU_sequences_qiime2.qza \
        --o-classification "$RESULTS"/Taxonomy/"$SHORTNAME"_renamed_16S18S_recons_qiime2_taxonomy \
        --p-n-jobs "$THREAD" \
        --p-confidence "$CONFIDENCE" \
        --p-reads-per-batch "$BATCH" \
        --verbose \
        --p-read-orientation same

    # Start to merge taxonomy and abundance info
    if [[ -f taxonomy.tsv ]]; then
        rm taxonomy.tsv
    fi
    # Extract taxonomy table from Qiime2 results archive
    unzip -j "$RESULTS"/Taxonomy/"$SHORTNAME"_renamed_16S18S_recons_qiime2_taxonomy.qza \
        '*/*/*taxonomy.tsv'
    mv taxonomy.tsv "$RESULTS"/Taxonomy/"$SHORTNAME"_taxonomy.tsv
    chmod 644 "$RESULTS"/Taxonomy/"$SHORTNAME"_taxonomy.tsv

    if [[ ${SKLEARN_DB[@]} =~ "GTDB" ]]; then
        #echo "$FILE is gzipped"
        cat "$RESULTS"/Taxonomy/"$SHORTNAME"_taxonomy.tsv | sed 1d | sort -k1 | tr ' ' '_' | awk '{ print $1,$2 }' | tr ' ' \\t >"$RESULTS"/Taxonomy/"$SHORTNAME"_sorted_taxonomy.tsv
    else
        sed 1d "$RESULTS"/Taxonomy/"$SHORTNAME"_taxonomy.tsv \
        | sort -k1 \
        | tr -d ' ' \
        | awk '{OFS="\t"}{ print $1,$2 }' \
            >"$RESULTS"/Taxonomy/"$SHORTNAME"_sorted_taxonomy.tsv
    fi

    # Replace ";" by tabs and clean multi-tab
    tr ';' \\t < "$RESULTS"/Taxonomy/"$SHORTNAME"_sorted_taxonomy.tsv \
        | sed 's/\t\+/\t/g;s/^\t//' \
            >"$RESULTS"/Taxonomy/"$SHORTNAME"_sorted_tab_taxonomy.tsv

    # WTF ? Ah ok... extra tabs were prunned before, but we need taxonomy as 8 fields.
    # This awk command make sure of that.
    # A F**king simple Python script would have outperformed this...
    awk -v c=8 'BEGIN{FS=OFS="\t"} {for(i=NF+1; i<=c; i++) $i="\t"} 1' \
        "$RESULTS"/Taxonomy/"$SHORTNAME"_sorted_tab_taxonomy.tsv \
        >"$RESULTS"/Taxonomy/"$SHORTNAME"_sorted_taxonomy.tsv

    # Extract confidence
    sed 1d "$RESULTS"/Taxonomy/"$SHORTNAME"_taxonomy.tsv \
        | awk '{OFS="\t"}{print $1,$3 }' \
        | sort -k1 >"$RESULTS"/Taxonomy/"$SHORTNAME"_sorted_confidence.tsv

    # Merge both intermediate tables
    join "$RESULTS"/Taxonomy/"$SHORTNAME"_sorted_confidence.tsv \
        "$RESULTS"/Taxonomy/"$SHORTNAME"_sorted_taxonomy.tsv \
        | tr ' ' \\t \
            >"$RESULTS"/Taxonomy/"$SHORTNAME"_renamed_16S18S_recons_qiime2_taxonomy.tsv

    rm "$RESULTS"/Taxonomy/"$SHORTNAME"_sorted_taxonomy.tsv \
        "$RESULTS"/Taxonomy/"$SHORTNAME"_sorted_confidence.tsv \
        "$RESULTS"/Taxonomy/"$SHORTNAME"_sorted_tab_taxonomy.tsv

    # Get the Abundance value
    sed 1d "$RESULTS"/SSU_sequences/"$SHORTNAME"_Abundance.tsv \
        | sort -k1 >"$RESULTS"/Taxonomy/"$SHORTNAME"_abundance.tsv

    # Join taxonomy and abundance
    join "$RESULTS"/Taxonomy/"$SHORTNAME"_abundance.tsv \
        "$RESULTS"/Taxonomy/"$SHORTNAME"_renamed_16S18S_recons_qiime2_taxonomy.tsv \
        | awk -v c=12 'BEGIN{FS=OFS="\t"} {for(i=NF+1; i<=c; i++) $i="\t"} 1' \
        | awk '{OFS="\t"}{print $1,$6,$7,$8,$9,$10,$11,$12,$5,$2,$3,$4}' \
        | awk 'BEGIN{OFS="\t"; print "ID\tDomain\tPhylum\tClass\tOrder\tFamily\tGenus\tSpecies\tConfidence\tLength\tAssigned_reads\tRelative_abundance "}1' \
            >"$RESULTS"/Taxonomy/"$SHORTNAME"_SSU_taxonomy_abundance.tsv

    #cleaning
    rm "$RESULTS"/Taxonomy/"$SHORTNAME"_renamed_16S18S_recons_qiime2_taxonomy.tsv \
        "$RESULTS"/Taxonomy/"$SHORTNAME"_taxonomy.tsv \
        "$RESULTS"/Taxonomy/"$SHORTNAME"_SSU_sequences_qiime2.qza \
        "$RESULTS"/Taxonomy/"$SHORTNAME"_abundance.tsv
    rm -r "$RESULTS"/data

fi

echo "Finalising abundance table..." | tee /dev/fd/3

# WTF...
cp "$RiboTaxa_DIR"/scripts/PostRiboTaxa.R "$RESULTS"/Taxonomy

cd "$RESULTS"/Taxonomy

Rscript ./PostRiboTaxa.R "$SHORTNAME"

rm PostRiboTaxa.R

echo ">Taxonomic classification using sklearn_classifer ends successfully on : $(date)" \
    | tee /dev/fd/3

conda deactivate
#echo "Qiime2 virtual environment has been deactivated successfully..." | tee /dev/fd/3
