# Updating the data (a new download of OpenAlex)

Run from the repository root, in this order. `scripts/00_preflight.R` first: it changes nothing and says what would stop the update.

| # | Step | Needs | What to look at afterwards |
|---|------|-------|----------------------------|
| 0 | `00_preflight.R` | | No FAIL lines. WARN about uncommitted changes: commit first, so that the update shows up as a diff. |
| 1 | `01_publication_counts.R` | OpenAlex | `counts_by_year.csv` and a new query snapshot in `data/snapshots/`. |
| 2 | `02_fetch_records.R` | OpenAlex | A few minutes. Records go to `data/raw/` (not tracked). |
| 3 | `02b_recover_abstracts.R` | Crossref, Europe PMC | 10 to 30 minutes; interruptions are safe (answers are cached). |
| 4 | `02c_fetch_topics.R` | OpenAlex | Adds the OpenAlex field, re-tags and rewrites `core_counts_by_year.csv`. |
| 5 | `09_build_papers.R` | OpenAlex | Rewrites `core_papers.csv` (the unfiltered core). `git diff --stat` shows how many papers entered or left. |
| 6 | Label the new core papers | Claude | `Sys.setenv(READ_SET = "new"); source("scripts/14_export_for_reading.R")` writes only the papers without a label. Attach the files to the conversation; Claude adds the labels to `data/validation/claude_labels_core.csv`. Then `source("scripts/15_import_claude_labels.R")`. |
| 7 | Decide the new doubtful papers | A person | Papers that Claude labels with low confidence go to a person (`data/raw/llm_doubtful.csv`). Add the decisions to `data/validation/doubtful_resolved.csv`. If this is left undone the page says that a person will decide the rest. |
| 8 | `16_apply_labels_to_site.R`, then `07_journal_distribution.R`, then `05_build_site_data.R` | | Step 16 stops if a core paper has no label, and says what to do. It also checks that its recount of the unfiltered table reproduces `core_counts_by_year.csv`. |
| 9 | `06_build_member_map_data.R`, `08_build_events_data.R`, `17_build_awards_data.R` | Files of IWRS | Only when IWRS has sent new files. |
| 10 | `for (t in list.files("tests", full.names = TRUE)) source(t)` | | All tests pass. |
| 11 | Commit and push | | One commit for the data, one for the code, if both changed. |

## Do not run in an update

`03`, `03b`, `03c`, `04`, `12`. They draw or read the validation sample (140 papers read by the reviewers, 460 read by Claude). It stays fixed: its ids are tracked, and a new download would draw a different sample and break the comparison with the reviewers' labels.

## What changes, and what does not

- The papers of the report year grow with each download, and OpenAlex can add older papers, merge duplicates (an id then disappears) or change a paper's field. The core can therefore gain or lose papers at any year, not only the latest.
- Labels and decisions are kept by paper id. A label whose paper left the core is harmless. A paper that entered the core has no label until step 6.
- The figures that describe the validation sample (agreement with the reviewers, the nested squares) keep describing the sample drawn in 2026-11. The squares use the new number of retrieved and counted papers, and the sample dots keep their places; a sample paper that left the core is shown outside it.
- Claude's labelling is not exactly repeatable: of 303 papers that were labelled twice (once in the batches of the core and once blind in the sample), 8 changed between on topic and not on topic (2.6%) and 18 changed code (5.9%). A new label for a paper that already has one can therefore differ; keep the existing labels unless there is a reason to read the paper again.

## Known limits of the search that an update does not fix

- Papers without an abstract (about 5% of the records) cannot match the core rule, which needs a state word near an animal word. In the sample of 140, one of 18 papers without abstract was on topic for the reviewers (a study of eyestalk ablation in prawns).
- Claude is stricter than the reviewers on indirect papers (code 1). In the core part of the sample, the reviewers put 6 of the 45 papers that Claude set aside on topic, and 4 of the 7 misses in Claude's blind labels were indirect.
- Ways to reduce that, none of them urgent: a second independent reading of the papers that were set aside and of those labelled 1, with the disagreements sent to a person (like the 42 doubtful papers); or a looser guide on indirect papers, which would need the reviewers to agree with it first.
