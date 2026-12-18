# Step 17: awards of IWRS (number per year, program and stage) for the page.
#   source("scripts/17_build_awards_data.R")
# Reads data/curated/iwrs_awards.csv (aggregated: no names, no amounts, no votes; see R/awards.R), checks it and writes
# site/awards.js. Update the table when the tracking sheet of IWRS changes, then run this script and commit both files.
source("R/awards.R")
d <- read_awards_file("data/curated/iwrs_awards.csv")
sp <- "data/curated/iwrs_student_awards.csv"          # optional: Student Research applications of the year by theme and animal group
student <- if (file.exists(sp)) read_student_awards(sp) else NULL
write_awards_data(d, student = student)
message("Awards: ", sum(d$n), " in ", length(unique(d$year)), " years; wrote site/awards.js")
print(stats::xtabs(n ~ program + year, d))
