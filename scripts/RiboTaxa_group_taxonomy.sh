#!/bin/bash

__author__='Oshma Chakoory'
__email__='oshma.chakoory@uca.fr'
__credits__=("Oshma")
__status__='Development'
__version__='1.4'

# Handling errors
set -o errexit # ensure script will stop in case of ignored error


function usage {
    echo -e "ERROR : script not ran as expected. Check bellow"
    echo "bash $0 InputDir OutputDir"

    echo -e "\nAlso, do not forget the file '${1}/sample.csv'!"
    exit 2
}

if [[ $# -ne 2 ]]; then
    # Not enough or too much argument
    usage "$@"
fi
if ! [[ -d $1 ]]; then
    # First is not a directory
    usage "$@"
fi

if [[ -d $2 ]]; then
    # Output directory exists
    echo "Output directory exists. We do not take the responsability to overwrite"
    echo "existing files. Please make sure the path you provide is available".
    echo "Bye"
    exit 2
fi
if ! [[ -f "$1/sample.csv" ]]; then
    # Dirs ok but sample.csv not present
    usage "$@"
fi

# Setup global variables
INPUT=$1
OUTPUT=$2
SCRIPTPATH=$(realpath "$0")
SCRIPTDIR=$(dirname "$SCRIPTPATH")

#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
#     Group Taxonomic tables from multiple samples
#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

#activate virtual environment for RiboTaxa
CONDA_BASE=$($CONDA_EXE info --base)
source $CONDA_BASE/etc/profile.d/conda.sh
conda activate rachis-qiime2-2026.1

echo ""
echo "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~" >&2
echo ">Grouping multiple taxonomic tables starts...$(date)" >&2
echo "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~" >&2
echo ""

#echo "Set up directories ..." >&2

echo -n "Input files = " >&2
printf '%s\n' "$INPUT" >&2

#set up output directory
mkdir -p "$OUTPUT"
echo -n "Output files = " >&2
printf '%s\n' "$OUTPUT" >&2

Rscript "$SCRIPTDIR"/group_taxonomy.R "$INPUT" "$OUTPUT"

Rscript --vanilla "$SCRIPTDIR"/group_taxonomy_readcount.R "$INPUT" \
    "$OUTPUT"/merged_taxonomy_and_readcount.tsv

echo ">>Grouping multiple taxonomic tables ends successfully on : $(date)" >&2

conda deactivate
#echo "Qiime2 virtual environment has been deactivated successfully..." >&2
