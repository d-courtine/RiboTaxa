#!/usr/bin/env bash

# Program configuration
__author__='Oshma Chakoory'
__email__='oshma.chakoory@uca.fr'
__credits__=("Oshma")
__status__='Development'
__version__='1.5'

echo ""
echo "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~"
echo "Creating virtual environment and installing RiboTaxa... $(date)"
echo "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~"
echo ""

# First env
mamba env create -y -n RiboTaxa_py27 bbmap bcftools biopython bowtie emirge \
    fastqc openjdk pandas perl pillow=6.2.1=py27hd70f55b_1 pysam python=2.7.15 \
    samtools scipy sortmerna=2.1b sqlite vsearch=2.22.1

# Second env
mamba env create -y -n mm --file mm.yml
mamba install -y -c bioconda matam -n mm

# Third env - As Qiime 2022.11 had import issues during activation, I switched
# to 2026.1
mamba env create -y --channel-priority flexible \
    --name rachis-qiime2-2026.1 \
    --file https://raw.githubusercontent.com/qiime2/distributions/refs/heads/dev/2026.1/amplicon/released/qiime2-amplicon-ubuntu-latest-conda.yml
