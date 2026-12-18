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
st <- read_student_awards("data/curated/iwrs_student_awards.csv")
stopifnot(sum(st$applications) == 16, sum(st$awarded) == 3, sum(st$applications[st$theme == "Sentience"]) == 7, sum(st$awarded[st$theme == "Sentience"]) == 2)
badst <- function(df) { f <- tempfile(fileext = ".csv"); utils::write.csv(df, f, row.names = FALSE); inherits(try(read_student_awards(f), silent = TRUE), "try-error") }
s1 <- data.frame(year = 2026L, theme = "Welfare", taxon_group = "insects", applications = 2L, awarded = 1L, stringsAsFactors = FALSE)
stopifnot(!badst(s1), badst(transform(s1, theme = "Other")), badst(transform(s1, taxon_group = "birds")), badst(transform(s1, awarded = 3L)), badst(rbind(s1, s1)))
f2 <- tempfile(fileext = ".js"); write_awards_data(ok, f2, student = s1)
stopifnot(grepl('"group":"Insects"', readLines(f2)[2], fixed = TRUE))
cat("test_awards.R: all checks passed\n")
