# Step 3c: the part of the fresh sample (step 3b) that the author labels by hand.
#   source("scripts/03c_draw_subsample.R")
# The 460 papers of step 3b are read by Claude blind; the author labels a random subsample (config sampling_round2.subsample:
# size = 140, seed 2028), stratified like the sample with one paper at least in every cell. The agreement on the subsample
# measures how far Claude's labels can stand in for the author's on the rest. Draw it BEFORE Claude labels anything.
# Needs data/raw/validation_sample_2.csv (step 3b; your labels not needed) and data/validation/sample_ids_2.csv.
# Writes data/raw/validation_sample_2s.csv (blank label columns, NOT tracked) and data/validation/sample_ids_2s.csv (tracked).
# Label the sheet with docs/labeling_guide.md, then read it with
#   Sys.setenv(VALIDATION_ROUND = "_2s"); source("scripts/04_read_labels.R")
source("R/queries.R"); source("R/sampling.R")
cfg <- read_config(); r2 <- cfg$sampling_round2; sb <- r2$subsample
ids <- utils::read.csv(sprintf("data/validation/sample_ids%s.csv", r2$suffix), stringsAsFactors = FALSE)
sheet <- utils::read.csv(sprintf("data/raw/validation_sample%s.csv", r2$suffix), stringsAsFactors = FALSE, encoding = "UTF-8", colClasses = "character")
stopifnot(setequal(ids$openalex_id, sheet$openalex_id))
sub <- draw_subsample(ids, sb$size, sb$seed)
message(sprintf("Subsample: %d of %d papers, %d cells.", nrow(sub), nrow(ids), length(unique(paste(sub$stratum_block, sub$primary_taxon)))))
print(table(sub$stratum_block))
utils::write.csv(sub, sprintf("data/validation/sample_ids%ss.csv", r2$suffix), row.names = FALSE)
out <- sheet[match(sub$openalex_id, sheet$openalex_id), ]
out[, intersect(c("relevance", "reason_if_0", "notes"), names(out))] <- ""
out <- out[sample.int(nrow(out)), ]; out$row <- seq_len(nrow(out))
utils::write.csv(out, sprintf("data/raw/validation_sample%ss.csv", r2$suffix), row.names = FALSE, na = "", fileEncoding = "UTF-8")
message(sprintf("Open data/raw/validation_sample%ss.csv and fill `relevance`, `reason_if_0`, `notes` (without looking at Claude's labels).", r2$suffix))
