# ---------------------------------------------------------------------------- #
# Script: 08_exploratory_analysis.R
# Exploratory data analysis (sample clustering) of lung samples
# ---------------------------------------------------------------------------- #
# Notes:
# - Samples: WT vs. Ifnar1/Ifngr1 DKO, infected (Case) vs. uninfected (Control)
# - DESeqDataSet (design ~ genotype + infection + genotype:infection) -> DESeq()
#   -> vst(blind = T) -> PCA + scree plot, heatmap of top 500 variable genes
# - Input: results/07_featurecounts/gene_counts.txt, metadata/samples.tsv
# - Output: results/08_exploratory/ (plots, dds.rds, gene_info.rds)
# - Packages: DESeq2, tidyverse, pheatmap
# - Usage: run from the project root (RStudio project)
# ---------------------------------------------------------------------------- #

library(DESeq2)
library(tidyverse)
library(pheatmap)

source("scripts/00_plot_setup.R")

out_dir = file.path("results", "08_exploratory")
dir.create(out_dir, showWarnings = F, recursive = T)

# Load data ####

## Counts ####
# Remove first line and annotation columns
fc = read.delim("results/07_featurecounts/gene_counts.txt", comment.char = "#", check.names = F)
gene_info = fc[, c("Geneid", "gene_name", "gene_biotype")]

counts = fc[, 9:ncol(fc)]
rownames(counts) = fc$Geneid
colnames(counts) = sub("\\.sorted\\.bam$", "", basename(colnames(counts)))
dim(counts) # genes x 15 samples

## Sample information ####
samples = read.delim("metadata/samples.tsv", stringsAsFactors = F)
rownames(samples) = samples$sample

# Reference levels: WT and control 
samples$genotype = factor(samples$genotype, levels = c("WT", "DKO"))
samples$infection = factor(samples$infection, levels = c("Control", "Case"))

# Check: column order of counts = row order of sample information
counts = counts[, rownames(samples)]
stopifnot(identical(colnames(counts), rownames(samples)))

# DESeq2 ####

# Model with two factors as discussed in qna session (having interaction term) 
dds = DESeqDataSetFromMatrix(
  countData = as.matrix(counts),
  colData = samples,
  design = ~ genotype + infection + genotype:infection
)
dds = DESeq(dds)

## VST ####
vsd = vst(dds, blind = T) 
vst_mat = assay(vsd)

# 500 most variable genes 
top_genes = order(apply(vst_mat, 1, var), decreasing = T)[1:500]

# PCA ####
pca_df = plotPCA(vsd, intgroup = c("genotype", "infection"), returnData = T)
var_exp = round(100 * attr(pca_df, "percentVar"), 2)

# Colour = genotype, circle/triangle = uninfected/infected
p_pca = ggplot(pca_df, aes(x = PC1, y = PC2, color = genotype, shape = infection)) +
  geom_point(size = 4) +
  scale_color_manual(values = colours_genotype, name = "Genotype") +
  scale_shape_manual(values = shapes_infection, labels = labels_infection, name = "Infection") +
  labs(x = paste0("PC1 (", var_exp[1], "%)"), y = paste0("PC2 (", var_exp[2], "%)")) +
  guides(color = guide_legend(order = 1, override.aes = list(shape = 16, size = 4)),
         shape = guide_legend(order = 2, override.aes = list(colour = "grey35", size = 4))) +
  theme(legend.box = "vertical", legend.box.just = "left", legend.margin = margin(0, 0, 0, 0))

ggsave(file.path(out_dir, "Lung_pca.pdf"), p_pca, width = 5, height = 4.5, units = "in")

## Scree plot ####
pca_res = prcomp(t(vst_mat[top_genes, ]))
n_pcs = min(10, length(pca_res$sdev))
df_scree = data.frame(PC = 1:n_pcs, Var = (100 * pca_res$sdev^2 / sum(pca_res$sdev^2))[1:n_pcs])

p_scree = ggplot(df_scree, aes(x = PC, y = Var)) +
  geom_bar(stat = "identity", fill = "lightgrey") +
  geom_point() + geom_line() +
  scale_x_continuous(breaks = 1:n_pcs) +
  labs(x = "Principal component", y = "Variance explained (%)")

ggsave(file.path(out_dir, "Lung_scree.pdf"), p_scree, width = 3.5, height = 2.8, units = "in")

# Heatmap of top 500 variable genes ####
anno = data.frame(
  Genotype = vsd$genotype,
  Infection = factor(labels_infection[as.character(vsd$infection)], levels = labels_infection),
  row.names = colnames(vsd)
)
anno_colours = list(Genotype = colours_genotype, Infection = colours_infection)

pdf(file.path(out_dir, "Lung_heatmap_top500.pdf"), width = 6.3, height = 7)
pheatmap(vst_mat[top_genes, ],
         scale = "row",
         color = colorRampPalette(c(colours_de["down"], "white", colours_de["up"]))(100),
         breaks = seq(-3, 3, length.out = 101),
         annotation_col = anno,
         annotation_colors = anno_colours,
         show_rownames = F,
         show_colnames = T,
         angle_col = 90,
         border_color = NA,
         fontsize = 10,
         fontfamily = PLOT_FONT)
dev.off()

# Save   ####
saveRDS(dds, file.path(out_dir, "dds.rds"))
saveRDS(gene_info, file.path(out_dir, "gene_info.rds"))
