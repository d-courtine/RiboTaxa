#!/usr/bin/env Rscript

library(dplyr, warn.conflicts = FALSE)
library(tidyr, warn.conflicts = FALSE)

# Arguments
# - Input directory with the input files
# - output file, taxonomy and number of read per sample
args <- commandArgs(trailingOnly = TRUE)

# test if there is at least one argument: if not, return an error
if (length(args) != 2) {
  stop(
    paste0(
      "Two arguments are needed:\n",
      "\t- the directory with input files\n",
      "\t- the output file (TSV)\n"
    ),
    call. = FALSE
  )
}
input_dir <- args[1]
outfile <- args[2]

# List files
files <- list.files(
  input_dir,
  pattern = "*_SSU_taxonomy_abundance.tsv",
  full.names = TRUE
)

# This piece of code read files from a list, drop two columns,
# merge them so each new file add a single column named after the corresponding
# sample, remove unwanted character, replace empty values from taxonomy
# concatenate all ranks as a single value
# transform as a long table, replace the NA by 0s, sum number of reads across the
# same sequence ID within a sample, and make a wide table :
#     Name, taxo, template sequence Length, ReadCount for all samples

df <- bind_rows(lapply(files, function(file) {
  read.delim(file, na.strings = "") %>%
    select(!all_of(c("Confidence", "Relative_abundance"))) %>%
    rename(
      !!sub("_SSU_taxonomy_abundance.tsv", "", basename(file)) := Assigned_reads
    ) %>%
    mutate(
      ID = gsub("^[0-9|]+", "", ID),
      Domain = Domain %>% replace_na("d__"),
      Phylum = Phylum %>% replace_na("p__"),
      Class = Class %>% replace_na("c__"),
      Order = Order %>% replace_na("o__"),
      Family = Family %>% replace_na("f__"),
      Genus = Genus %>% replace_na("g__"),
      Species = Species %>% replace_na("s__"),
    ) %>%
    unite("taxonomy", Domain:Species, sep = ";")
})) %>%
  pivot_longer(!all_of(c("ID", "taxonomy", "Length"))) %>%
  mutate(value = value %>% replace_na(0)) %>%
  summarise(.by = c(ID, taxonomy, Length, name), value = sum(value)) %>%
  pivot_wider()

write.table(df, file = outfile, row.names = FALSE, sep = '\t', quote = FALSE)
