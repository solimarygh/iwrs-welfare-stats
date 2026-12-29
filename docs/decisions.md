# Decisions and results log

Dated notes on what was decided and why, so the report can say how the numbers were made.

## 2026-11-21 Definitions
- Two steps: a broad OpenAlex search (animal name x state word, title or abstract), then a local
  strict *core* (animal word within 6 words of a state word of one of five blocks).
- Minimum cell for aggregated member data: 5.

## 2026-11-24 First validation (460 papers labelled by hand, stratified)
- Share of each block that is on topic (core or indirect): sentience 90%, welfare 29%,
  consciousness 33%, nociception_pain 29%, affect_emotion 16%. Whole core: 31% on topic
  (20% strictly core). The core catches about 74% of the on-topic papers that were retrieved.
- Most non-relevant papers are coded `other`: the animal word in another sense (crab mentality,
  algorithms named after animals, poetry), clinical case reports with a pain word, leech therapy,
  insects as disease vectors, welfare as human or economic welfare, `conscious` as an adjective.
  The rest is human emotion (affect_emotion) and venom pharmacology (nociception_pain).
- Decision: add two general filters, animal as subject and exclusion of fields far from biology
  (`core.filters` in the config). Medicine, Arts and Humanities, Social Sciences, Psychology and
  Pharmacology are not excluded until a fresh sample can test it, because the philosophy of
  sentience sits in some of them. A rule on human-context words for affect_emotion and
  nociception_pain (rule C) is held back until A and B have been reviewed.
- The filters were designed looking at the 460 labelled papers, so `04b` is optimistic. The
  figure to publish comes from a fresh sample (another `sampling.seed`) drawn with the filters on.

## 2026-11-25 Filters A and B on the labelled sample (script 04b)
- Both filters: share on topic in the core 31% -> 37%, 97% of the on-topic papers kept. The subject
  filter does most of it; the field filter adds about two points.
- By field (labelled papers on topic): Medicine 2 of 29, Pharmacology 0 of 11, Immunology and
  Microbiology 1 of 9, Biochemistry 0 of 5; Arts and Humanities 21 of 46, Social Sciences 22 of 43.
- Decision: also exclude Medicine, Pharmacology, Immunology and Microbiology, Biochemistry (3 of 54
  labelled papers on topic; about a third of the labelled papers that were not on topic are in these
  four fields). Chosen after reading the labels, so the fresh sample has to test it.

Result with the 18 excluded fields (04b, same labelled sample): share on topic in the core 31% -> 52%,
96% of the on-topic papers kept; core 2,361 -> 1,302 papers. By block: welfare 49%, nociception_pain 59%,
consciousness 44%, affect_emotion 25%, sentience 94%. Optimistic: the filters were designed on these labels.

## 2026-11-25 Subject filter exempt for sentience and consciousness; rule C for affect_emotion
- The 13 on-topic labelled papers lost in the core strata were mostly general papers on animal
  sentience that mention an invertebrate once ("Animal sentience", "The sentience shift in animal
  research", "Precis of The Edge of Sentience"), removed by the subject filter, plus a few in
  Medicine, Immunology, Engineering and Nursing removed by the field filter.
- Decision: the subject filter no longer applies to sentience (90% on topic without it) nor to
  consciousness (33% -> 35% with it). `core.filters.subject_exempt_blocks`.
- Rule C (`core.filters.human_context`): in affect_emotion a paper fails when title + abstract hold
  at least 2 words about people (patients, consumers, students, participants...). The word list was
  written before measuring it; first test is 04b ("all rules") on the labelled sample.

## 2026-11-25 All rules on the labelled sample (round 1)
- Share on topic in the core 31% -> 56%, 97% of the on-topic papers kept. By block: sentience 92%,
  nociception_pain 59%, welfare 49%, affect_emotion 48% (88% of its on-topic papers kept),
  consciousness 42%. Core after step 02c: 1,225 papers (2,361 match the word pattern).
- Next: a fresh sample (round 2, script 03b, seed 2027, without the papers of round 1) gives the
  figure to publish. Its estimate describes the papers not drawn in round 1.

## 2026-11-25 The papers of the latest year are read in full
- The page opens on the current year to date. Its list has about 150 papers, so all of them are read by hand
  (scripts 10 and 11): by the author and, if they agree, by volunteers of IWRS, which gives the agreement between
  reviewers and a list of disagreements to resolve. Earlier years stay estimates, measured with the fresh sample
  (round 2). The two do not replace each other: the review gives the verified count of the year, the sample gives
  the precision of the method for all years.
- Abstracts are not published on the page or in the downloads (publisher text); the DOI leads to them.

## 2026-11-25 A language model reads the core papers (scripts 12 and 13)
- Idea of the author: instead of labelling a sample to estimate precision and leaving the core as it is, have a model read
  title and abstract of every core paper (about 1,200, 97% with abstract) and label it 2, 1, 0 or ?; papers labelled 0 leave
  the core, 1 and 2 stay, and a person reads only the doubtful ones (? or low confidence).
- The labels of the model are trusted only as far as they agree with the author's: the fresh sample (round 2) is labelled by
  hand and script 12 compares. It reports agreement, kappa and, for the part the model decides alone, how many on-topic papers
  it would drop and how much noise it would keep. The sample is therefore still needed: it is the measure of the model.
- The model can only remove papers from the core. What the core misses (papers in the broad set that it leaves out) is still
  estimated from the sample.
- The page will have to say how the number was made (a model with the labelling guide, checked against N labels, agreement X).
- Scripts were tested offline against a mock; the first real call (LLM_LIMIT=5) is the test of the request.

## 2026-11-25 The reading is done in a conversation first
- No API key for now. Claude reads the papers in batches of 100 that the author attaches to the conversation (script 14),
  and writes the labels to the repository (`data/validation/claude_labels_core.csv`, ids and labels only); script 15 checks
  them and builds the same outputs as the API path (steps 12 and 13). The sample is read blind: its files carry none of the
  author's labels. When the pipeline works and IWRS sees the result, IWRS can pay for the API so that next year's rerun does
  not need a conversation.
- The labels are Claude's and the report must say so. The doubtful ones (? or low confidence) are read by people.

## 2026-12-01 The page shows the papers that Claude's reading kept (provisional)
- At the author's request the page was published with what exists: of the 1,225 core papers, the 501 labelled 1 or 2 by Claude
  (353 core, 148 indirect) are counted and listed; the 724 labelled 0 are not. Script 16 does it from tracked files only.
- Provisional on the page, in its notice and in the method section, because the agreement with a person has not been measured and
  the 42 papers where the reader had low confidence (37 of them labelled 1) have not been decided by a person. They are counted
  with the label Claude gave. Their decisions go to `data/validation/doubtful_resolved.csv` and script 16 applies them.
- The unfiltered core stays in `data/processed/core_counts_by_year.csv` and `core_papers.csv`; every paper's label is in the download
  `core_papers_all_with_labels.csv`.
- Agreement measure: a random subsample of 140 of the 460 papers of the fresh sample, labelled by the author without seeing
  Claude's labels; Claude labels all 460 blind.

## 2026-12-07 The events and theses section covers the report year only
- The section shows the entries of 2026 ("so far" while the year is partial), as bars by category, and no longer a series
  2016 to 2025. The example numbers are invented for 2026 and labelled as such. `site/events.js` still holds every year.
- Audit of the published files against the 501 papers kept by the reading: every download, `site/data.js`, `site/papers.js`
  and `site/journals.js` agree with them (per year, per animal group and theme, per journal).

## 2026-12-07 The 42 doubtful papers are decided by a person, from the sheet of 42
- The sample of 140 measures how far Claude's labels can be trusted. The 42 papers where Claude was unsure are a different
  set: their label goes straight into the published counts (39 of them are counted; 11 of the 76 papers of 2026).
- Both sheets went to IWRS as they were, so five of the 42 are also in the 140 (`data/validation/doubtful_in_sample_140.csv`,
  ids only) and have two labels from the reviewer. The decision for each of the 42 is the label from the sheet of 42, and it
  goes to `data/validation/doubtful_resolved.csv`, which step 16 applies. The agreement with Claude uses only the labels of
  the 140, given blind. If the two labels of the same reviewer on one of the five differ, the paper is reported apart and
  counts neither as agreement nor as disagreement.

## 2026-12-08 Who labels what: one reviewer for the sample of 140, another for the 42 doubtful
- One IWRS reviewer labels the 140 in the order of the `row` column of `validation_sample_2s.csv`, as far as time allows,
  and returns the file with the rest empty. The sheet is shuffled, so the rows completed are a random part of the 140, and the
  agreement with Claude is measured on them (script 04 leaves unlabelled rows out). With one reviewer there is no agreement
  between reviewers to report; the report says that one IWRS expert labelled the sample.
- Another IWRS reviewer decides the 42 doubtful papers when able. For the five that are also in the 140, the two reviewers'
  labels can be compared with each other.
- A wrong file (the table of identifiers and strata, `sample_ids_2s`) reached the first reviewer; he was asked to redo the first
  10 papers on `validation_sample_2s.csv`.

## 2026-12-18 Result of the sample of 140 (labelled by IWRS reviewers)
- Two IWRS reviewers divided the 140 between them, with no overlap, so the agreement between reviewers could not be measured.
- The sheet came back with 140 rows, all of them the drawn subsample. Six rows could not be compared: two with `?`, three
  with an answer that carried a doubt ("2/?", "0/?", "1?"), counted as `?` by a rule fixed before looking at any agreement, and
  one blank. Free-text reasons outside the list were mapped to the closest code and kept in the notes. 134 papers compared.
- Agreement with Claude on "on topic" (1 or 2 against 0): 94%, kappa 0.88 (all 134); 93%, kappa 0.86 in the 89 papers drawn
  from the core. Exact agreement on 0, 1, 2: 88% and 84%. Counting the three doubtful answers with their first code gives 93%
  (kappa 0.85) and 91% (kappa 0.82).
- Where they differ: of the 56 papers the reviewers put on topic, Claude put 49 on topic (87.5%); five of the seven it missed were
  reviewers' 1. Of the 50 papers Claude put on topic, 49 were on topic for the reviewers (98%). Claude's counts are therefore
  more likely to be too low than too high, mostly through papers that are indirect.
- Do not quote the whole-core percentage that step 4 prints for this sample (75% with the reviewers' labels). With Claude's labels
  on the same 140 papers and the same estimator it gives 58%, and Claude's labels on the whole core give 41%: the estimator
  weights each paper by the size of its cell, many cells hold one to three papers, and so a few papers move the figure by
  tens of points (in the welfare block, 56% with Claude's labels on the sample against 27% on the whole core). The agreement
  and the error rates above are what the sample is used for; the counts come from the labels of the whole core.

## 2026-12-18 The 42 doubtful papers decided by a person; the page now reports the agreement
- A reviewer decided the 42 papers where Claude had low confidence (the decision is in the column `human_label` of the sheet;
  `relevance` was left empty). Of the 37 that Claude had as 1: 10 became 0, 23 stayed 1 and 4 became 2. Of the 3 that Claude
  had as 0: 2 stayed 0 and 1 became 2. The 2 that Claude had as 2 stayed 2. Counted papers: 501 to 492 (core 358, indirect 134);
  2026: 76 to 73; 2025: 69 to 67. The decisions are in `data/validation/doubtful_resolved.csv`.
- Step 16 now computes the agreement with the reviewers from `data/validation/labels_2s.csv` and Claude's blind labels of the
  sample, and the page quotes it (140 papers drawn, 134 with a clear answer, 94% agreement, kappa 0.88; 49 of the 56 papers on
  topic for the reviewers were on topic for Claude, and 49 of Claude's 50). The notice at the top no longer says "Preliminary"
  and the saved images no longer carry the preliminary line.
- If the doubtful answers of the sample are resolved later, the agreement is recomputed by running steps 4, 16, 7 and 5.

## 2026-12-18 The "Relative to 2016" view of the By theme chart is removed
- The author asked to remove it completely. The toggle, its formula text, the code that drew the indexed lines, the reference line at 100, the `metric` part of the address of the page and the styles of the toggle are gone. The chart shows the number of papers per year by theme, with the total line. An old link with `metric=index` still opens the page and the parameter is ignored.

## 2026-12-18 Four unclear or blank answers of the 140 settled by the project author
- Of the 6 papers without a clear answer, the author settled 4 (listed in `data/validation/sample_adjusted.csv`, with the reviewer's original answer): row 19 ("2/?") became 2, row 31 ("0/?") became 0, row 140 ("1?") became 1, and row 105 (blank) became 0. Rows 7 and 115 stay "?" and are left out of the comparison (both are artworks about insect or octopus sentience; row 115 is "Tentacular Aesthetics").
- This was not done blind by the original reviewer, so the page says that 4 of the answers were settled by the author. The agreement went from 94% (kappa 0.88, 134 papers) to 93% (kappa 0.85, 138 papers): of the 58 papers on topic for the reviewers, Claude put 49 on topic; of Claude's 50, 49 were on topic for the reviewers.
- Step 16 reads the count from `sample_adjusted.csv` (`adjusted_n`) and the page quotes it.

## 2026-12-18 All 140 answers are now clear: rows 7 and 115 settled as 0
- After the consultation on artworks (below), the two papers still left as "?" (row 7 "Beyond the needle", row 115 "Tentacular Aesthetics") were set to 0 by the author, following the rule that the philosopher confirmed. With the four settled earlier, six of the 140 answers were settled by the author (`data/validation/sample_adjusted.csv` lists each with the reviewer's original answer).
- The 140 papers are all compared. Agreement on "on topic": 92% (kappa 0.84); exact agreement on 0, 1 and 2: 121 of 140 (86%). Of the 58 papers on topic for the reviewers, Claude put 49 on topic; of Claude's 51, 49 were on topic for the reviewers. The page quotes these figures and says that 6 answers were settled by the author.

## 2026-12-18 Student Research 2026: applications by theme and animal group
- The section on the awards has two more panels, from the 16 applications of Student Research 2026 and the 3 awards: by theme (the category the applicant chose: 7 sentience, 9 welfare; awarded 2 and 1) and by animal group (11 insects, 2 crustaceans, 2 other arthropods, 1 that does not name the animal; the 3 awarded study insects). Only sums are in the repository (`data/curated/iwrs_student_awards.csv`); the titles, names and scores of the private sheet are not.
- The animal group was coded from the title of each application by Claude with the groups of the dashboard (woodlouse as crustacean, ants, bees, aphids, leafhoppers and beetle and fly larvae as insects, spiders and vinegaroon as other arthropods). The one application that speaks of "parasites" in a wild host-parasite system does not name the animal in its title and stays as "Not named in the title". The author should check this coding before it is quoted.
- The page says that the theme of an application is not the theme of the papers counted in the rest of the page, so the two are not compared number to number.
- This shows how many applications Student Research received and how many were awarded. IWRS should see it before the page is shared; to hide it, delete `data/curated/iwrs_student_awards.csv` and run step 17.

## 2026-12-18 Section on the IWRS awards
- IWRS shared its tracking workbook of the awards. Two of its four sheets hold e-mail addresses, applicants' affiliations and the private scores and notes of the reviewers: they are not used and the workbook is not committed (`*.xlsx` is ignored).
- The page shows two things from the two sheets of awardees: the awards of 2026 by program and stage, and the awards per year of the programs that have records before 2026 (Small Meetings and Student Research, 2023 to 2026). Counts only. No amounts, because IWRS may not want to show money; no names, because nothing says that the awardees agreed to be listed.
- The data live in `data/curated/iwrs_awards.csv`, typed from the sheets as year, program, stage and number of awards; `scripts/17_build_awards_data.R` checks it and writes `site/awards.js`. Update the table when IWRS updates its sheet.
- Left out on purpose: whether reports came on time (it would point to single people), the sentence about amounts, and the selectivity of the programs (applications received against awards), which needs IWRS's agreement.
- Questions for IWRS: the sheet says six Small Meetings were funded and lists five; Student Research has three awardees with no amount yet; the meaning of "Funds+Report Sent" (funds and report form sent, or funds sent and report received) is taken as written.

## 2026-12-18 Figure of squares within squares: how the numbers were checked
- New section of the page, drawn from `meta.check` of `site/data.js`: the papers retrieved by the broad search (records of `records_meta.csv`), the strict core and the papers counted, with each of the 140 sample papers as a dot placed in the part where it belongs (outside the core, core set aside, counted) and coloured by the reviewers' answer. Squares are not to scale, and the figure says so. Step 16 writes `data/processed/sample_check_cells.csv` (counts only) and step 5 puts it in `data.js`.
- The sample holds 94 core papers and 46 outside it. In the core: of the 49 counted, the reviewers put 48 on topic; of the 45 set aside, 6. These shares come from the dashboard's final labels (Claude's plus the person's decisions on the doubtful ones), so they differ slightly from the rates measured on Claude's blind labels.

## 2026-12-18 Artistic, literary and media works
- Rule added to `docs/labeling_guide.md`: the medium does not decide. A work that only uses the word welfare, or uses the animal as a symbol or metaphor, is 0 (`other`); a work whose subject is the animal's experience or how it should be treated is judged by the same questions as any paper.
- Check on the data: of the 1,225 core papers, 40 have an art, literature or media word in the title; 30 are 0, 3 are 1 and 7 are 2. None of the 10 counted is an artwork (the words are "novel", "narrative review", "literature review" and "play" in the sense of animal play). The one clear case, "Tentacular Aesthetics: Artistic Encounters beyond the Human" (art about octopuses), is 0 after Claude's low-confidence 1 was decided by a person. The reviewers of the 140 also gave 0 to art, fiction, literature and interview papers, so the rule matches what was done and no label changes.

## 2026-12-18 Consultation on artworks: the rule is confirmed
- Two reviewers had left in doubt the two artworks on invertebrate sentience ("Beyond the needle", "Tentacular Aesthetics"). A philosopher outside the project, consulted by the author, answered that they should be excluded and agreed with the rule: a work of art or literature about how art makes people feel about the animal does not count, and only a work that argues about the animal's own experience does. The fact that such works show the topic spreading to other areas is not a reason to count them.
- No label changes: both papers were already 0. The rule is now stated in `docs/labeling_guide.md`.
- Applied the rule to the one counted humanities paper: the 2017 literary study of lobster pain in Beckett's "Dante and the Lobster" (Claude had 1, medium confidence) became 0 by decision of the author. It is in `data/validation/doubtful_resolved.csv` although Claude was not unsure of it; step 16 counts it apart (`corrected_by_person`), so the page still says that a person decided the 42 papers where Claude was unsure. Counted papers: 492 to 491 (core 358, indirect 134 to 133; 2017 loses one).

## 28 December 2026: events and theses loaded
- IWRS sent the filled template (146 events, 21 theses; sheets `Events` and `Theses`; the two `Drosophila_` sheets are not read). Step 8 counts 9 talks and 9 symposia, workshops and panels at major conferences, 37 academic events of any kind and 8 theses, on topic, 2016 to 2026. Checked by hand against the sheet: same totals. 47 events and 13 theses marked "Related" stay in the list and are not counted. The template file stays out of git (`*.xlsx`).

## 28 December 2026: Drosophila section
- The workbook of IWRS has two more sheets, `Drosophila_Events` (25 talks and posters at fly-genetics and neuroscience conferences) and `Drosophila_Theses` (15 theses), all on nociception in *Drosophila* and all marked "Related". The author asked for them to have a section of their own. Step 8 reads them when they exist and writes them under `drosophila` in `site/events.js`; the page shows one chart per sheet (entries per year) and the list. They are not counted in the section above, and notes are not published. Some entries are posters that the template records as talks; the page says so.

## 28 December 2026: the nested-squares figure is removed
- The author asked to drop the figure of squares within squares and to explain the check more simply. The section "How the numbers were checked" is now three short paragraphs, with every number taken from `site/data.js` (`meta.check`): papers retrieved, kept by the strict rule and counted; the 140 read by the reviewers, how many they judged on topic among the counted and among the not counted; and the answers settled by the author. `sample_check_cells.csv` and `meta.check` stay, because the text uses them.

## 28 December 2026: the page has four tabs
- Requested by the author: (1) Papers and journals, with the filters, the headline figures, the list of papers and the downloads; (2) Awards, events and theses, with the Drosophila list; (3) Members map; (4) How the numbers were made, with the check of the reading. The filter bar belongs to the first tab only, so it cannot cover other sections.
- The address keeps the tab with the filters (`#tab=events&taxon=...&range=...`). Every tab is drawn once while visible, then hidden; after a change of window width, a tab is redrawn when it is opened. The page still opens from the disk, so the zipped `site/` folder works.

## 29 December 2026: the notice under the title is removed
- The box "How these numbers were checked" under the title is gone. What only it said now sits in the section of the same name (tab 4): the labelling guide, what Claude set aside, the papers that a person decided, the agreement with the reviewers (per cent, kappa, the 58 and 51 papers on topic) and the explanation of kappa. All the numbers come from `site/data.js`.

## Open
- Final list of excluded fields, after reading `04b`.
- Result of rule C on the labelled sample.
- Fresh validation sample.
- IWRS to confirm two counted theses whose year or institution is not checked (2017, Queen's University Belfast; 2023, Queen Mary University of London) and the 9 theses marked speculative in the template (all "Related", so not counted).
- Study-type ratio (conceptual vs empirical) is deferred.
