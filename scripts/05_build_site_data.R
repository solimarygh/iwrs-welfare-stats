# Step 5: exports the processed counts to site/data.js, the file the static site reads.
#   source("scripts/05_build_site_data.R")
# Open site/index.html in a browser afterwards (double-click works; no server needed).
source("R/site.R")

counts <- utils::read.csv("data/processed/counts_by_year.csv", stringsAsFactors = FALSE)
snaps <- sort(list.files("data/snapshots", "^queries_.*\\.json$", full.names = TRUE))
if (length(snaps) == 0) stop("No query snapshot found; run scripts/01_publication_counts.R first.")
run_date <- jsonlite::read_json(snaps[length(snaps)])$run_date

# Step 16 writes the counts of the papers that Claude's reading kept; when they exist, the page uses them.
filtered_path <- "data/processed/core_counts_by_year_filtered.csv"
core_path <- if (file.exists(filtered_path)) filtered_path else "data/processed/core_counts_by_year.csv"
if (file.exists(core_path)) {
  # the figures on the page are the strict (core) counts; the all-papers denominators come from the API counts
  core <- utils::read.csv(core_path, stringsAsFactors = FALSE)
  data <- build_site_data_core(core, counts, run_date)
  message("Using the strict (core) counts", if (core_path == filtered_path) " filtered by the labels of step 16." else ".")
  if (core_path == filtered_path && file.exists("data/processed/label_filter.csv")) {
    lf <- utils::read.csv("data/processed/label_filter.csv")
    data$meta$labels <- list(by = "Claude", kept = lf$kept, total = lf$core_total, kept_core = lf$kept_core,
                             doubtful_pending = lf$doubtful_pending, resolved_by_person = lf$resolved_by_person,
                             agreement_measured = lf$agreement_measured)
    # the figure "How the numbers were checked": the retrieved papers, the strict core, the papers counted and where the reviewers' sample sits
    if (file.exists("data/processed/sample_check_cells.csv") && file.exists("data/processed/records_meta.csv")) {
      cells <- utils::read.csv("data/processed/sample_check_cells.csv", stringsAsFactors = FALSE)
      n_retrieved <- length(utils::count.fields("data/processed/records_meta.csv", sep = ",", quote = "\"", skip = 1))
      data$meta$check <- list(retrieved = n_retrieved, core = lf$core_total, counted = lf$kept,
                              cells = lapply(seq_len(nrow(cells)), function(i) as.list(cells[i, ])))
    }
    for (k in c("sample_n", "agree_n", "agree_pct", "kappa", "found_n", "found_k", "claim_n", "claim_k", "adjusted_n")) if (!is.null(lf[[k]])) data$meta$labels[[k]] <- lf[[k]]
  }
} else {
  data <- build_site_data(counts, run_date)
  message("core_counts_by_year.csv not found: using the broad counts (upper bound).")
}
write_site_data(data)
message("Wrote site/data.js (OpenAlex counts of ", run_date, ")")
