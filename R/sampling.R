# Stratified validation sample (see `sampling` in config/config.yml).

# Give `n` slots to strata of the given sizes, one per pass, smallest strata
# first, never exceeding a stratum's size.
round_robin_allocate <- function(sizes, n) {
  alloc <- setNames(integer(length(sizes)), names(sizes))
  n <- min(n, sum(sizes))
  while (sum(alloc) < n) {
    open <- names(sizes)[alloc < sizes]
    open <- open[order(sizes[open])]
    for (k in open) {
      if (sum(alloc) >= n) break
      alloc[k] <- alloc[k] + 1L
    }
  }
  alloc
}

# First TRUE column in `priority` order for each row (NA if none).
first_true <- function(m, priority) {
  out <- rep(NA_character_, nrow(m))
  for (p in rev(priority)) out[m[, p]] <- p
  out
}

make_validation_sample <- function(rec, cfg) {
  sp <- cfg$sampling
  stopifnot(setequal(sp$state_priority, names(cfg$core$states)),
            setequal(sp$taxon_priority, names(cfg$taxa)))
  m_co <- as.matrix(rec[paste0("core_", names(cfg$core$states))]); colnames(m_co) <- names(cfg$core$states)
  m_tx <- as.matrix(rec[paste0("taxon_", names(cfg$taxa))]);       colnames(m_tx) <- names(cfg$taxa)
  rec$primary_core <- first_true(m_co, sp$state_priority)
  rec$primary_taxon <- first_true(m_tx, sp$taxon_priority)
  # Strata: each core block; "broad_only" = in the broad set but not in the core (what the core
  # leaves out, which says how much on-topic work it misses); "no_abstract" = judged by title only.
  no_abs <- is.na(rec$abstract)
  rec$stratum_block <- ifelse(no_abs, "no_abstract", ifelse(!is.na(rec$primary_core), rec$primary_core, "broad_only"))
  rec$primary_taxon[no_abs] <- NA        # tags from a title alone are unreliable

  set.seed(sp$seed)
  out <- list()
  for (b in c(sp$state_priority, "broad_only", "no_abstract")) {
    rb <- rec[rec$stratum_block == b, , drop = FALSE]
    if (nrow(rb) == 0) next
    n_b <- switch(b, broad_only = sp$n_broad_only, no_abstract = sp$n_no_abstract, sp$n_per_state_block)
    tx <- ifelse(is.na(rb$primary_taxon), "none", rb$primary_taxon)
    sizes <- table(tx); sizes <- setNames(as.integer(sizes), names(sizes))
    alloc <- round_robin_allocate(sizes, n_b)
    for (g in names(sizes)[alloc > 0]) {
      idx <- which(tx == g)
      s <- rb[idx[sample.int(length(idx), alloc[[g]])], , drop = FALSE]
      s$primary_taxon <- g
      s$stratum_N <- sizes[[g]]; s$stratum_n <- alloc[[g]]
      s$weight <- sizes[[g]] / alloc[[g]]
      out[[length(out) + 1]] <- s
    }
  }
  res <- do.call(rbind, out)
  res[sample.int(nrow(res)), , drop = FALSE]    # shuffle: the labeller should not see strata in order
}

# Records that were not drawn in an earlier round (ids in `ids_path`, the sample_ids.csv of that round).
# A fresh sample has to leave them out: the filters were designed after reading their labels.
exclude_sampled <- function(rec, ids_path) {
  if (!file.exists(ids_path)) stop("Earlier sample not found: ", ids_path, call. = FALSE)
  done <- utils::read.csv(ids_path, stringsAsFactors = FALSE)$openalex_id
  rec[!rec$openalex_id %in% done, , drop = FALSE]
}

# A random subsample of a labelled-by-hand sample, stratified like the sample itself (stratum_block x primary_taxon,
# the cells whose size the estimator uses as weight). Every cell keeps at least one paper, so no cell drops out of the
# estimate; the remaining places are shared in proportion to cell size (largest remainders), never above the cell size.
# `ids` is the sample_ids table of the sample; returns the ids of the subsample with stratum_n and weight of the subsample.
draw_subsample <- function(ids, n, seed) {
  cell <- paste(ids$stratum_block, ids$primary_taxon)
  size <- table(cell); size <- setNames(as.integer(size), names(size))
  if (n < length(size)) stop("A subsample of ", n, " cannot hold one paper of each of the ", length(size), " cells.", call. = FALSE)
  if (n >= nrow(ids)) stop("The subsample must be smaller than the sample (", nrow(ids), ").", call. = FALSE)
  target <- size * n / sum(size)
  alloc <- pmin(size, pmax(1L, floor(target)))
  while (sum(alloc) > n) {                       # the floor of 1 can overshoot: take from the cell most above its target
    k <- names(which.max(ifelse(alloc > 1L, alloc - target, -Inf))); alloc[k] <- alloc[k] - 1L
  }
  while (sum(alloc) < n) {                       # largest remainder first
    open <- names(size)[alloc < size]
    k <- open[which.max((target - alloc)[open])]; alloc[k] <- alloc[k] + 1L
  }
  set.seed(seed)
  keep <- unlist(lapply(names(size), function(g) { i <- which(cell == g); i[sample.int(length(i), alloc[[g]])] }))
  out <- ids[sort(keep), , drop = FALSE]
  g <- paste(out$stratum_block, out$primary_taxon)
  out$stratum_n <- as.integer(alloc[g]); out$weight <- out$stratum_N / out$stratum_n
  out$seed_sub <- seed
  out
}
