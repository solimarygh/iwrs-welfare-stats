# Step 16: counts, list and downloads of the page from the core papers that Claude's reading kept (label 1 or 2).
#   source("scripts/16_apply_labels_to_site.R")        # after step 9 (core_papers.csv) and step 15 (the labels)
# Reads only tracked files: data/processed/core_papers.csv, data/processed/core_counts_by_year.csv (the unfiltered
# counts, which it checks itself against) and data/validation/claude_labels_core.csv. If
# data/validation/doubtful_resolved.csv exists (columns openalex_id, relevance: the decision of a person on a doubtful
# paper, or a correction of a confident label), that decision replaces the model's label.
# Writes data/processed/core_papers_labelled.csv (all core papers with their label), core_papers_filtered.csv (the
# kept ones), core_counts_by_year_filtered.csv and label_filter.csv (the figures the page quotes), site/papers.js
# (the kept papers of the latest year) and the files of site/downloads/. Then run step 5 to rebuild site/data.js.
source("R/queries.R"); source("R/outputs.R"); source("R/papers.R"); source("R/llm_filter.R")
cfg <- read_config()
tbl <- utils::read.csv("data/processed/core_papers.csv", stringsAsFactors = FALSE, colClasses = c(year = "integer"), encoding = "UTF-8")
labels <- utils::read.csv("data/validation/claude_labels_core.csv", stringsAsFactors = FALSE, colClasses = "character")
if (anyDuplicated(labels$openalex_id)) stop("Some papers have two labels.", call. = FALSE)
if (!all(labels$relevance %in% c("0", "1", "2"))) stop("The labels must be 0, 1 or 2 (resolve the ? first).", call. = FALSE)
rs_path <- "data/validation/doubtful_resolved.csv"
resolved <- if (file.exists(rs_path)) utils::read.csv(rs_path, stringsAsFactors = FALSE, colClasses = "character") else NULL
if (!is.null(resolved)) message(nrow(resolved), " doubtful papers resolved by a person.")
tbl <- attach_labels(tbl, labels, resolved)

old <- utils::read.csv("data/processed/core_counts_by_year.csv", stringsAsFactors = FALSE)
this_year <- max(old$year[old$partial_year])
# the recount from the table must reproduce the counts of the pipeline before it is trusted to filter
chk <- core_counts_from_table(tbl, cfg, this_year)
ref <- old[old$state_block != "BROAD", ]
key <- function(d) paste(d$taxon_group, d$state_block, d$year)
if (!identical(sort(key(chk)), sort(key(ref))) || !all(chk$n[match(key(ref), key(chk))] == ref$n))
  stop("The recount of the unfiltered table does not reproduce core_counts_by_year.csv: run steps 2c and 9 again.", call. = FALSE)
message("The recount of the unfiltered table reproduces core_counts_by_year.csv.")

kept <- tbl[tbl$on_topic, ]
cc <- core_counts_from_table(kept, cfg, this_year)
cc <- rbind(cc, old[old$state_block == "BROAD", ])
utils::write.csv(cc, "data/processed/core_counts_by_year_filtered.csv", row.names = FALSE)
cols <- setdiff(names(tbl), c("on_topic", "label_reason"))
utils::write.csv(tbl[, c(cols, "label_reason")], "data/processed/core_papers_labelled.csv", row.names = FALSE, na = "", fileEncoding = "UTF-8")
utils::write.csv(kept[, setdiff(names(kept), c("on_topic", "label_reason"))], "data/processed/core_papers_filtered.csv", row.names = FALSE, na = "", fileEncoding = "UTF-8")

doubtful <- tbl$label_confidence == "low" & tbl$label_by == "claude"
sm <- data.frame(core_total = nrow(tbl), kept = nrow(kept), not_on_topic = sum(!tbl$on_topic),
                 kept_core = sum(tbl$label == "2"), kept_indirect = sum(tbl$label == "1"),
                 doubtful_pending = sum(doubtful), resolved_by_person = sum(tbl$label_by == "person" & tbl$label_confidence == "low"),
                 corrected_by_person = sum(tbl$label_by == "person" & tbl$label_confidence != "low"),
                 agreement_measured = FALSE)
# agreement of the reviewers' labels with Claude's on the random sample (steps 4 and 15 produce the two files)
hum_path <- "data/validation/labels_2s.csv"; cls_path <- "data/validation/claude_labels_sample_2.csv"
if (file.exists(hum_path) && file.exists(cls_path)) {
  hum <- utils::read.csv(hum_path, stringsAsFactors = FALSE, colClasses = "character")
  cls <- utils::read.csv(cls_path, stringsAsFactors = FALSE, colClasses = "character")
  both <- merge(hum[, c("openalex_id", "relevance")], cls[, c("openalex_id", "relevance")], by = "openalex_id", suffixes = c("_h", "_c"))
  both <- both[both$relevance_h %in% c("0", "1", "2"), ]
  h_on <- both$relevance_h %in% c("1", "2"); c_on <- both$relevance_c %in% c("1", "2")
  po <- mean(h_on == c_on); pe <- mean(h_on) * mean(c_on) + (1 - mean(h_on)) * (1 - mean(c_on))
  sm$sample_n <- nrow(utils::read.csv("data/validation/sample_ids_2s.csv", stringsAsFactors = FALSE))    # papers drawn for the reviewers
  sm$agree_n <- nrow(both); sm$agree_pct <- round(100 * po); sm$kappa <- round((po - pe) / (1 - pe), 2)
  sm$found_n <- sum(h_on); sm$found_k <- sum(h_on & c_on); sm$claim_n <- sum(c_on); sm$claim_k <- sum(h_on & c_on)
  adj_path <- "data/validation/sample_adjusted.csv"      # unclear or blank answers that the project author settled afterwards
  sm$adjusted_n <- if (file.exists(adj_path)) nrow(utils::read.csv(adj_path, stringsAsFactors = FALSE)) else 0L
  sm$agreement_measured <- TRUE
  # where the sample papers sit (outside the core, set aside, counted) and what the reviewers said: the figure "How the numbers were checked"
  utils::write.csv(sample_check_cells(hum, tbl), "data/processed/sample_check_cells.csv", row.names = FALSE)
}
utils::write.csv(sm, "data/processed/label_filter.csv", row.names = FALSE)
print(sm)

snaps <- sort(list.files("data/snapshots", "^queries_.*\\.json$", full.names = TRUE))
run_date <- jsonlite::read_json(snaps[length(snaps)])$run_date
latest <- max(tbl$year)
write_papers_js(papers_site_data(kept, latest, run_date))
message("site/papers.js: ", sum(kept$year == latest), " papers of ", latest, " (of ", sum(tbl$year == latest), " in the unfiltered core)")

dir.create("site/downloads", showWarnings = FALSE, recursive = TRUE)
file.copy("data/processed/core_papers_filtered.csv", "site/downloads/core_papers.csv", overwrite = TRUE)
file.copy("data/processed/core_papers_labelled.csv", "site/downloads/core_papers_all_with_labels.csv", overwrite = TRUE)
file.copy("data/processed/core_counts_by_year_filtered.csv", "site/downloads/core_counts_by_year.csv", overwrite = TRUE)
message("Now run source(\"scripts/05_build_site_data.R\") to rebuild site/data.js, and commit data/processed, site/data.js, site/papers.js and site/downloads/.")
