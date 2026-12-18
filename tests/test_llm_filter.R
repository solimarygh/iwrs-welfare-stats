# Offline test of R/llm_filter.R.   Rscript tests/test_llm_filter.R
source("R/queries.R"); source("R/outputs.R"); source("R/llm_filter.R")
cfg <- read_config()
tbl <- data.frame(openalex_id = paste0("W", 1:4), year = c(2025L, 2025L, 2026L, 2026L),
                  taxa = c("insects;ALL_ARTHROPODS", "cephalopods", "insects;crustaceans;ALL_ARTHROPODS", "other_invertebrates"),
                  themes = c("welfare", "sentience;welfare", "nociception_pain", "consciousness"), stringsAsFactors = FALSE)
lab <- data.frame(openalex_id = paste0("W", 1:4), relevance = c("2", "0", "1", "0"), reason_if_0 = c("", "other", "", "venom_pharm"),
                  confidence = c("high", "high", "low", "medium"), stringsAsFactors = FALSE)
t1 <- attach_labels(tbl, lab)
stopifnot(identical(t1$on_topic, c(TRUE, FALSE, TRUE, FALSE)), all(t1$label_by == "claude"))
# a person's decision replaces the model's label
t2 <- attach_labels(tbl, lab, data.frame(openalex_id = "W3", relevance = "0"))
stopifnot(!t2$on_topic[3], t2$label_by[3] == "person", t2$label_by[1] == "claude")
# a paper without a label stops the run
stopifnot(inherits(try(attach_labels(tbl, lab[1:3, ]), silent = TRUE), "try-error"))

cc <- core_counts_from_table(tbl, cfg, this_year = 2026L)
n <- function(d, g, b, y) d$n[d$taxon_group == g & d$state_block == b & d$year == y]
stopifnot(n(cc, "ALL_INVERTEBRATES", "ANY", 2025) == 2, n(cc, "ALL_INVERTEBRATES", "welfare", 2025) == 2,
          n(cc, "insects", "ANY", 2026) == 1, n(cc, "crustaceans", "nociception_pain", 2026) == 1,
          n(cc, "ALL_ARTHROPODS", "ANY", 2025) == 1, n(cc, "cephalopods", "sentience", 2025) == 1,
          !any(cc$state_block == "BROAD"), all(cc$partial_year == (cc$year == 2026)))
cf <- core_counts_from_table(t1[t1$on_topic, ], cfg, this_year = 2026L)
stopifnot(n(cf, "ALL_INVERTEBRATES", "ANY", 2025) == 1, n(cf, "cephalopods", "sentience", 2025) == 0,
          n(cf, "ALL_INVERTEBRATES", "ANY", 2026) == 1)
# where the papers of the reviewers' sample sit
hum <- data.frame(openalex_id = c("W1", "W2", "W3", "W9", "W8", "W7"), relevance = c("2", "1", "0", "1", "0", "?"), stringsAsFactors = FALSE)
sc <- sample_check_cells(hum, t1)
g <- function(r, o) sc$n[sc$region == r & sc$reviewers_on == o]
stopifnot(sum(sc$n) == 5, g("counted", TRUE) == 1, g("set_aside", TRUE) == 1, g("outside", TRUE) == 1, g("outside", FALSE) == 1,
          g("counted", FALSE) == 1, g("set_aside", FALSE) == 0)
cat("test_llm_filter: ok\n")
