#!/bin/bash

__author__='Oshma Chakoory'
__email__='oshma.chakoory@uca.fr'
__credits__=("Oshma")
__status__='Development'
__version__='1.4'

# Handling errors
set -o errexit # ensure script will stop in case of ignored error

#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
#     Group Taxonomic tables from multiple samples
#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

#activate virtual environment for RiboTaxa
CONDA_BASE=$($CONDA_EXE info --base)
source $CONDA_BASE/etc/profile.d/conda.sh
conda activate RiboTaxa_py36

echo ""
echo "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~" >&2
echo ">Grouping multiple taxonomic tables starts...$(date)" >&2
echo "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~" >&2
echo ""

#echo "Set up directories ..." >&2

INPUT=$1
echo "Input files = " >&2
printf '%s\n' "$INPUT" >&2

#set up output directory
OUTPUT=$2
mkdir -p "$OUTPUT"
echo "Output files = " >&2
printf '%s\n' "$OUTPUT" >&2

Rscript group_taxonomy.sh $INPUT $OUTPUT

echo ">>Grouping multiple taxonomic tables ends successfully on : $(date)" >&2

conda deactivate
#echo "Qiime2 virtual environment has been deactivated successfully..." >&2
