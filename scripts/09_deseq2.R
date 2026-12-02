# ---------------------------------------------------------------------------- #
# Script: 09_deseq2.R
# Differential expression analysis: DE counts of all pairwise contrasts, main
# contrast (infected DKO vs. WT) with volcano plot and genes of interest
# ---------------------------------------------------------------------------- #
# Notes:
# - Uses dds from 08_exploratory_analysis.R
#   (design ~ genotype + infection + genotype:infection; reference WT, Control)
# - DE: padj < 0.05 (Wald test, BH-adjusted; no log2 fold change cutoff)
# - Overview: DE counts for all four pairwise contrasts of the 2x2 design
# - Main contrast: DKO vs. WT in infected mice (research question: effect of
#   missing type I/II IFN signalling on the lung response to T. gondii)
# - Genes of interest: normalised counts (counts(dds, normalized = T))
# - Input: results/08_exploratory/dds.rds, gene_info.rds
# - Output: results/09_deseq2/ (DE summary, main result table, plots, res_main.rds)
# - Packages: DESeq2, tidyverse, ggrepel
# - Usage: run from the project root (RStudio project) after 08_exploratory_analysis.R
# ---------------------------------------------------------------------------- #

library(DESeq2)
library(tidyverse)
library(ggrepel)

source("scripts/00_plot_setup.R")

out_dir = file.path("results", "09_deseq2")
dir.create(out_dir, showWarnings = F, recursive = T)

padj_cutoff = 0.05

# Load data ####
dds = readRDS("results/08_exploratory/dds.rds")
gene_info = readRDS("results/08_exploratory/gene_info.rds")
resultsNames(dds) # coefficients of the model

# Contrasts ####
# - genotype_DKO_vs_WT = genotype effect in uninfected mice
# - infection_Case_vs_Control = infection effect in WT mice
# - genotypeDKO.infectionCase = interaction (difference between the two effects)
contrasts = list(
  "WT: infected vs. uninfected" = list(name = "infection_Case_vs_Control"),
  "DKO: infected vs. uninfected" = list(contrast = list(c("infection_Case_vs_Control", "genotypeDKO.infectionCase"))),
  "Uninfected: DKO vs. WT" = list(name = "genotype_DKO_vs_WT"),
  "Infected: DKO vs. WT" = list(contrast = list(c("genotype_DKO_vs_WT", "genotypeDKO.infectionCase")))
)
main_contrast = "Infected: DKO vs. WT"

# alpha = padj cutoff, so independent filtering is optimised for the same threshold
res_list = lapply(contrasts, function(x) do.call(results, c(list(object = dds, alpha = padj_cutoff), x)))

# DE summary for all contrasts ####
de_summary = map_dfr(names(res_list), function(n) {
  res = res_list[[n]]
  de = !is.na(res$padj) & res$padj < padj_cutoff
  tibble(contrast = n,
         tested = sum(!is.na(res$padj)),
         DE = sum(de),
         up = sum(de & res$log2FoldChange > 0),
         down = sum(de & res$log2FoldChange < 0))
})
print(de_summary)
write_tsv(de_summary, file.path(out_dir, "de_summary.tsv"))

# Main contrast ####
res_main = as.data.frame(res_list[[main_contrast]]) %>%
  rownames_to_column("Geneid") %>%
  left_join(gene_info, by = "Geneid") %>%
  mutate(status = case_when(padj < padj_cutoff & log2FoldChange > 0 ~ "up",
                            padj < padj_cutoff & log2FoldChange < 0 ~ "down",
                            TRUE ~ "n.s."),
         status = factor(status, levels = c("up", "down", "n.s."))) %>%
  arrange(padj)

write_tsv(res_main, file.path(out_dir, "res_infected_DKO_vs_WT.tsv"))

## Volcano plot ####
# padj = 0 set to 1e-300 so these genes stay visible (-> machine precisioN)
# Labels: 10 most significant down- and up-regulated genes
df_volcano = res_main %>%
  filter(!is.na(padj)) %>%
  mutate(neg_log_padj = -log10(pmax(padj, 1e-300)))

df_labels = df_volcano %>%
  filter(status != "n.s.") %>%
  group_by(status) %>%
  slice_min(padj, n = 10, with_ties = F) %>%
  ungroup()

p_volcano = ggplot(df_volcano, aes(x = log2FoldChange, y = neg_log_padj, colour = status)) +
  geom_point(size = .6) +
  geom_hline(yintercept = -log10(padj_cutoff), linetype = "dashed", linewidth = .3) +
  geom_text_repel(data = df_labels, aes(label = gene_name), colour = "black", size = 3,
                  family = PLOT_FONT, fontface = "italic", max.overlaps = Inf,
                  segment.size = .2, show.legend = F) +
  scale_colour_manual(values = colours_de, name = NULL) +
  labs(x = expression(log[2]~"fold change (DKO vs. WT, infected)"),
       y = expression(-log[10]~"adjusted p-value")) +
  guides(colour = guide_legend(override.aes = list(size = 3)))

ggsave(file.path(out_dir, "Lung_volcano_infected_DKO_vs_WT.pdf"), p_volcano, width = 5.5, height = 5, units = "in")

# Genes of interest ####
# Normalised counts for all four groups
plot_genes = function(genes, file_name, width) {
  ids = gene_info$Geneid[match(genes, gene_info$gene_name)]
  stopifnot(!anyNA(ids))
  
  norm_counts = counts(dds, normalized = T)[ids, , drop = F]
  rownames(norm_counts) = genes
  
  df = as.data.frame(norm_counts) %>%
    rownames_to_column("gene") %>%
    pivot_longer(-gene, names_to = "sample", values_to = "count") %>%
    left_join(as.data.frame(colData(dds)) %>% select(sample, genotype, infection), by = "sample") %>%
    mutate(gene = factor(gene, levels = genes))
  
  p = ggplot(df, aes(x = infection, y = count, colour = genotype, shape = infection)) +
    geom_point(size = 2.5, position = position_jitterdodge(jitter.width = .15, dodge.width = .6, seed = 1)) +
    scale_x_discrete(labels = labels_infection) +
    scale_colour_manual(values = colours_genotype, name = "Genotype") +
    scale_shape_manual(values = shapes_infection, guide = "none") +
    scale_y_log10() +
    facet_wrap(~ gene, scales = "free_y", nrow = 1) +
    labs(x = NULL, y = "Normalised counts") +
    theme(strip.text = element_text(face = "italic"))
  
  ggsave(file.path(out_dir, file_name), p, width = width, height = 3.5, units = "in")
}

# Candidate genes from papers
genes_of_interest = c("Gbp2", "Irf7", "Pf4")
plot_genes(genes_of_interest, "Lung_genes_of_interest.pdf", width = 6.5)

# Knocked-out receptors genotype check
genes_receptors = c("Ifnar1", "Ifngr1")
plot_genes(genes_receptors, "Lung_receptors.pdf", width = 4.5)

# DE results of these genes in all contrasts
goi_table = map_dfr(res_list, ~ as.data.frame(.x) %>% rownames_to_column("Geneid"), .id = "contrast") %>%
  left_join(gene_info, by = "Geneid") %>%
  filter(gene_name %in% c(genes_of_interest, genes_receptors)) %>%
  select(contrast, gene_name, baseMean, log2FoldChange, padj)
print(as_tibble(goi_table), n = Inf)
write_tsv(goi_table, file.path(out_dir, "genes_of_interest_de.tsv"))

# Save####
saveRDS(res_main, file.path(out_dir, "res_main.rds"))