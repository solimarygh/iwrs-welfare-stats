# Preflight before updating the data: checks what the update needs and what could stop it half way.
#   source("scripts/00_preflight.R")
# Changes nothing. Each line says OK, WARN or FAIL. The order of the update is in docs/update_checklist.md.
ok <- function(x, msg, level = "FAIL") { cat(sprintf("%-5s %s\n", if (isTRUE(x)) "OK" else level, msg)); invisible(isTRUE(x)) }
source("R/queries.R")
cfg <- read_config()

cat("--- software\n")
ok(getRversion() >= "4.3", paste("R", format(getRversion()), "(4.3 or newer needed)"))
for (p in c("yaml", "httr2", "jsonlite", "readxl")) ok(requireNamespace(p, quietly = TRUE), paste("package", p))

cat("--- OpenAlex\n")
ok(nzchar(Sys.getenv("OPENALEX_API_KEY")), "OPENALEX_API_KEY is set (steps 2, 2c and 9 stop without it)")
ok(nzchar(Sys.getenv("OPENALEX_MAILTO")) || !grepl("CHANGE_ME", cfg$openalex$mailto), "a contact address is set (OPENALEX_MAILTO)")
reach <- tryCatch({ httr2::req_perform(httr2::req_timeout(httr2::request(paste0(cfg$openalex$base_url, "/works?per-page=1")), 15)); TRUE }, error = function(e) FALSE)
ok(reach, "api.openalex.org answers", "WARN")

cat("--- files that the update keeps\n")
lab <- utils::read.csv("data/validation/claude_labels_core.csv", stringsAsFactors = FALSE, colClasses = "character")
ok(!anyDuplicated(lab$openalex_id) && all(lab$relevance %in% c("0", "1", "2")), sprintf("claude_labels_core.csv: %d labels, no repeated id, valid codes", nrow(lab)))
rs <- utils::read.csv("data/validation/doubtful_resolved.csv", stringsAsFactors = FALSE, colClasses = "character")
ok(all(rs$openalex_id %in% lab$openalex_id), sprintf("doubtful_resolved.csv: %d decisions, all on papers that have a label", nrow(rs)))
ok(file.exists("data/validation/sample_ids_2s.csv") && file.exists("data/validation/labels_2s.csv") && file.exists("data/validation/claude_labels_sample_2.csv"),
   "the files of the validation sample are there (they are not redrawn)")
core <- "data/processed/core_papers.csv"
if (file.exists(core)) {
  ids <- utils::read.csv(core, stringsAsFactors = FALSE, colClasses = "character")$openalex_id
  ok(all(ids %in% lab$openalex_id), sprintf("every core paper of the current table has a label (%d of %d)", sum(ids %in% lab$openalex_id), length(ids)), "WARN")
}
raw <- list.files("data/raw", "^records_.*\\.rds$")
ok(length(raw) > 0, if (length(raw)) paste("records downloaded before:", paste(raw, collapse = ", ")) else "no records in data/raw: step 2 downloads them all (a few minutes)", "WARN")

cat("--- git\n")
st <- tryCatch(system("git status --porcelain --untracked-files=no", intern = TRUE), error = function(e) "?")
ok(length(st) == 0, "no uncommitted changes (commit or stash them before the update, so that its changes can be read)", "WARN")
br <- tryCatch(system("git rev-parse --abbrev-ref HEAD", intern = TRUE), error = function(e) "?")
ok(identical(br, "main"), paste("branch:", br))

cat("\nDo NOT run in an update: 03, 03b, 03c, 04, 12 (they draw or read the validation sample, which stays fixed).\n")
