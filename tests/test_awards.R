# Offline tests for R/awards.R.   Rscript tests/test_awards.R
source("R/awards.R")
d <- read_awards_file("data/curated/iwrs_awards.csv")
stopifnot(all(d$program %in% AWARD_PROGRAMS), sum(d$n[d$year == 2026]) == 16, sum(d$n) == 27)
# a table with an invalid program, stage or number stops with the row
bad <- function(df) { f <- tempfile(fileext = ".csv"); utils::write.csv(df, f, row.names = FALSE); inherits(try(read_awards_file(f), silent = TRUE), "try-error") }
ok <- data.frame(year = 2025L, program = "Small Meetings", stage = "Report submitted", n = 1L, stringsAsFactors = FALSE)
stopifnot(!bad(ok), bad(transform(ok, program = "Other")), bad(transform(ok, stage = "Paid")), bad(transform(ok, n = 0L)), bad(rbind(ok, ok)))
f <- tempfile(fileext = ".js"); write_awards_data(ok, f, as_of = "2026-12-18")
js <- readLines(f); stopifnot(grepl("^window.IWRS_AWARDS = ", js[2]), grepl('"n":1', js[2]))
cat("test_awards.R: all checks passed\n")
