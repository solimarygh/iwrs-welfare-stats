# Offline tests for R/validation.R.   Rscript tests/test_validation.R
source("R/queries.R"); source("R/records.R"); source("R/validation.R")
ids <- data.frame(openalex_id = paste0("W", 1:12), stratum_block = rep(c("welfare", "broad_only"), each = 6),
                  primary_taxon = rep(c("insects", "insects", "insects", "crustaceans", "crustaceans", "crustaceans"), 2),
                  stratum_N = c(rep(300, 3), rep(60, 3), rep(1000, 3), rep(100, 3)), stratum_n = 3,
                  stringsAsFactors = FALSE)
ids$weight <- ids$stratum_N / ids$stratum_n
tmp <- tempfile(fileext = ".csv")
utils::write.csv(data.frame(openalex_id = paste0("W", 1:12),
  relevance = c("2", "2", "0", "1", "0", "?",     "0", "0", "1", "0", "0", ""),
  reason_if_0 = c("", "", "venom_pharm", "", "human_emotion", "",    "other", "other", "", "other", "plant_damage", ""),
  stringsAsFactors = FALSE), tmp, row.names = FALSE)
lab <- read_labels(tmp)
stopifnot(identical(lab$status, c(rep("ok", 11), "unlabeled")))
bad <- lab; bad$relevance[1] <- "3"; utils::write.csv(bad[, 1:3], tmp, row.names = FALSE)
stopifnot(identical(read_labels(tmp)$status[1], "invalid"))

est <- estimate_precision(lab, ids, B = 300)
w <- est[est$block == "welfare", ]
# welfare: insects 2 core, 1 not (N=300, n=3 -> w=100 each); crustaceans 1 indirect, 1 not, 1 unsure (unsure left out)
# crustaceans: 2 rows kept ('?' left out) -> weight 60/2 = 30 each
# strict = 100*2 / (300 + 60) = 200/360 ; on topic = (200 + 30)/360
stopifnot(abs(w$core_share - 200 / 360) < 1e-9, abs(w$on_topic_share - 230 / 360) < 1e-9, w$unsure == 1, w$labelled == 5)
stopifnot(w$core_lo <= w$core_share, w$core_share <= w$core_hi, w$on_topic_lo <= w$on_topic_share, w$on_topic_share <= w$on_topic_hi)
stopifnot(w$N == 360, abs(w$est_on_topic - 230) < 1e-6)
sm <- summarise_validation(est, "welfare")
b <- est[est$block == "broad_only", ]                                   # the last row has no label and is left out
stopifnot(b$labelled == 5, sm$core_papers == 360, !is.na(sm$recall_in_retrieved), sm$recall_in_retrieved > 0, sm$recall_in_retrieved < 1)
stopifnot(abs(sm$precision_on_topic - 230 / 360) < 1e-9)
rt <- reason_table(lab, ids)
stopifnot(rt["welfare", "venom_pharm"] == 1, rt["broad_only", "other"] == 3, rt["welfare", "human_emotion"] == 1)
# same seed, same intervals
stopifnot(identical(estimate_precision(lab, ids, B = 300), est))

# --- what the core filters would do to the labelled sample ---
ids <- NULL
ids <- data.frame(openalex_id=paste0("W",1:6), stratum_block=c("welfare","welfare","welfare","welfare","affect_emotion","affect_emotion"),
  primary_taxon="insects", stratum_N=c(40,40,40,40,20,20), stratum_n=4, weight=10)
ids$stratum_n <- c(4,4,4,4,2,2); ids$weight <- ids$stratum_N/ids$stratum_n
lab <- data.frame(openalex_id=paste0("W",1:6), relevance=c("2","0","0","1","0","2"), reason_if_0="", status="ok")
rec <- data.frame(openalex_id=paste0("W",1:6), pass_field=c(T,F,T,T,T,T), pass_subject=c(T,T,F,T,F,T), pass_human=T,
  topic_field=c("Veterinary","Computer Science","Medicine","Neuroscience",NA,"Veterinary"))
ev <- evaluate_core_rules(rec, lab, ids, c("welfare","affect_emotion"))
b <- ev$by_block; w <- b[b$variant=="field and subject" & b$block=="welfare",]
stopifnot(abs(w$papers_kept - 20) < 1e-9, abs(w$share_on_topic - 1) < 1e-9, abs(w$on_topic_kept - 1) < 1e-9)
n <- b[b$variant=="no filter" & b$block=="ALL",]; stopifnot(abs(n$share_on_topic - 3/6) < 1e-9)
cat("test_validation.R: all checks passed\n")

# subsample of the fresh sample: every cell keeps a paper, size is exact, weights recover the cell size, reproducible
source("R/sampling.R")
set.seed(1)
cells <- expand.grid(stratum_block = c("welfare", "sentience", "broad_only"), primary_taxon = c("insects", "crustaceans", "none"), stringsAsFactors = FALSE)
cells$stratum_N <- c(500, 200, 900, 40, 30, 10, 300, 12, 1); cells$k <- c(20, 12, 30, 8, 6, 3, 25, 4, 1)
ids <- cells[rep(seq_len(nrow(cells)), cells$k), ]; ids$openalex_id <- paste0("W", seq_len(nrow(ids)))
sb <- draw_subsample(ids, 55, 7)
stopifnot(nrow(sb) == 55, !anyDuplicated(sb$openalex_id), all(sb$openalex_id %in% ids$openalex_id),
          identical(sb$openalex_id, draw_subsample(ids, 55, 7)$openalex_id))
cell_all <- paste(ids$stratum_block, ids$primary_taxon); cell_sb <- paste(sb$stratum_block, sb$primary_taxon)
stopifnot(setequal(cell_all, cell_sb), all(table(cell_sb)[cell_sb] == sb$stratum_n),
          all(abs(sb$weight * sb$stratum_n - sb$stratum_N) < 1e-9))
stopifnot(inherits(try(draw_subsample(ids, 5, 7), silent = TRUE), "try-error"), inherits(try(draw_subsample(ids, nrow(ids), 7), silent = TRUE), "try-error"))
cat("subsample: ok\n")
