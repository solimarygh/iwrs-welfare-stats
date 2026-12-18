# Keeps, among the core papers, those that Claude's reading put on topic (label 1 or 2).
# Works from the tracked table data/processed/core_papers.csv (one row per core paper, with the animal groups and
# themes it matched) and the tracked labels (ids and codes only), so it needs neither the raw records nor the API.

# Adds the label columns. `labels` has openalex_id, relevance, reason_if_0, confidence. `resolved` (optional) has
# openalex_id and relevance: the decision of a person on a doubtful paper, which replaces the model's label.
attach_labels <- function(tbl, labels, resolved = NULL) {
  m <- match(tbl$openalex_id, labels$openalex_id)
  if (anyNA(m)) stop(sum(is.na(m)), " core papers have no label (they are new since the labels were made). Run scripts/14_export_for_reading.R with READ_SET = \"new\", ",
                     "have Claude read them, add the labels to data/validation/claude_labels_core.csv and run scripts/15_import_claude_labels.R.", call. = FALSE)
  tbl$label <- as.character(labels$relevance[m])
  tbl$label_confidence <- labels$confidence[m]
  tbl$label_reason <- ifelse(is.na(labels$reason_if_0[m]), "", labels$reason_if_0[m])
  tbl$label_by <- "claude"
  if (!is.null(resolved) && nrow(resolved)) {
    r <- match(tbl$openalex_id, resolved$openalex_id)
    has <- !is.na(r)
    tbl$label[has] <- as.character(resolved$relevance[r[has]])
    tbl$label_by[has] <- "person"
  }
  tbl$on_topic <- tbl$label %in% c("1", "2")
  tbl
}

# Counts per year in the format of data/processed/core_counts_by_year.csv, from a table of core papers
# (columns year, taxa and themes, with ";" between values). The BROAD rows are not defined by a table of
# core papers and are left out.
core_counts_from_table <- function(tbl, cfg, this_year) {
  has <- function(col, key) vapply(strsplit(ifelse(is.na(tbl[[col]]), "", tbl[[col]]), ";", fixed = TRUE), function(v) key %in% v, logical(1))
  rec <- data.frame(year = tbl$year, core_any = rep(TRUE, nrow(tbl)), is_arthropod = has("taxa", "ALL_ARTHROPODS"))
  for (b in names(cfg$core$states)) rec[[paste0("core_", b)]] <- has("themes", b)
  for (g in names(cfg$taxa)) rec[[paste0("taxon_", g)]] <- has("taxa", g)
  out <- core_counts_by_year(rec, cfg, this_year = this_year)
  out[out$state_block != "BROAD", ]
}

# Where each paper of the reviewers' sample sits, and what the reviewers said about it. `hum` has openalex_id and relevance
# (the codes of the reviewers: only the clear ones, 0, 1 or 2); `tbl` is the labelled table of core papers (columns
# openalex_id and on_topic). Regions: "outside" (not in the strict core), "set_aside" (core paper that the reading put at 0)
# and "counted" (core paper that the page counts). Returns the number of sample papers per region and answer of the reviewers.
sample_check_cells <- function(hum, tbl) {
  hum <- hum[hum$relevance %in% c("0", "1", "2"), ]
  m <- match(hum$openalex_id, tbl$openalex_id)
  region <- ifelse(is.na(m), "outside", ifelse(tbl$on_topic[m], "counted", "set_aside"))
  on <- hum$relevance %in% c("1", "2")
  out <- expand.grid(region = c("outside", "set_aside", "counted"), reviewers_on = c(TRUE, FALSE), stringsAsFactors = FALSE)
  out$n <- mapply(function(r, o) sum(region == r & on == o), out$region, out$reviewers_on)
  out
}
