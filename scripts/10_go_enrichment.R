# ---------------------------------------------------------------------------- #
# Script: 10_go_enrichment.R
# Overrepresentation analysis of GO terms (Biological Process) for DE genes of
# the main contrast (infected DKO vs. WT)
# ---------------------------------------------------------------------------- #
# Notes:
# - gene: Ensembl IDs of DE genes (padj < 0.05) from 09_deseq2.R
#   (all DE genes as required; additionally up- and down-regulated separately)
# - universe: Ensembl IDs of all genes tested in the main contrast (padj not NA)
# - enrichGO: OrgDb org.Mm.eg.db, keyType ENSEMBL, ont BP, BH-adjusted p-values
# - Input: results/09_deseq2/res_main.rds
# - Output: results/10_go_enrichment/ (GO tables, dot plots)
# - Packages: clusterProfiler, org.Mm.eg.db, enrichplot, tidyverse
# - Usage: run from the project root (RStudio project) after 09_deseq2.R
# ---------------------------------------------------------------------------- #

library(clusterProfiler)
library(org.Mm.eg.db)
library(enrichplot)
library(tidyverse)

source("scripts/00_plot_setup.R")

out_dir = file.path("results", "10_go_enrichment")
dir.create(out_dir, showWarnings = F, recursive = T)

padj_cutoff = 0.05

# Load data ####
res_main = readRDS("results/09_deseq2/res_main.rds")

# Gene sets ####
universe = res_main %>% filter(!is.na(padj)) %>% pull(Geneid)
de_all  = res_main %>% filter(padj < padj_cutoff) %>% pull(Geneid)
de_up   = res_main %>% filter(padj < padj_cutoff, log2FoldChange > 0) %>% pull(Geneid)
de_down = res_main %>% filter(padj < padj_cutoff, log2FoldChange < 0) %>% pull(Geneid)

cat("Universe:", length(universe), "| DE:", length(de_all),
    "| up:", length(de_up), "| down:", length(de_down), "\n")

# Overrepresentation analysis: all DE genes ####
ego_all = enrichGO(gene = de_all,
                   universe = universe,
                   OrgDb = org.Mm.eg.db,
                   keyType = "ENSEMBL",
                   ont = "BP",
                   pAdjustMethod = "BH",
                   pvalueCutoff = 0.05,
                   readable = T) # gene IDs -> gene symbols in the output

write_tsv(as.data.frame(ego_all), file.path(out_dir, "go_bp_all_de.tsv"))
head(as.data.frame(ego_all)[, c("Description", "GeneRatio", "BgRatio", "p.adjust")], 15)

p_all = dotplot(ego_all, showCategory = 15, label_format = 35) +
  theme(text = element_text(family = PLOT_FONT))
ggsave(file.path(out_dir, "Lung_go_bp_all_de.pdf"), p_all, width = 7, height = 6, units = "in")

# Overrepresentation analysis: up- vs. down-regulated genes ####
# Separately, because mixed lists hide which processes go up or down in DKO
ego_updown = compareCluster(geneClusters = list("up in DKO" = de_up, "down in DKO" = de_down),
                            fun = "enrichGO",
                            universe = universe,
                            OrgDb = org.Mm.eg.db,
                            keyType = "ENSEMBL",
                            ont = "BP",
                            pAdjustMethod = "BH",
                            pvalueCutoff = 0.05,
                            readable = T)

write_tsv(as.data.frame(ego_updown), file.path(out_dir, "go_bp_up_down.tsv"))

p_updown = dotplot(ego_updown, showCategory = 10) +
  theme(text = element_text(family = PLOT_FONT))
ggsave(file.path(out_dir, "Lung_go_bp_up_down.pdf"), p_updown, width = 7, height = 7, units = "in")
