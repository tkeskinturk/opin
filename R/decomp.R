
#' Decompose Aggregate Change
#'
#' This function decomposes the change in means between consecutive time periods into three components: composition effects (changing group shares), within-group change (groups shifting their outcomes), and an interaction effect (covariance of share and outcome changes).
#' @param data A data frame containing group-level summary statistics.
#' @param tname The column name for the time variable.
#' @param gname The column name for the group variable.
#' @param yname The column name for the group mean of the outcome.
#' @param sname The column name for the group's population share at each time period, where shares should sum to 1 within each period.
#' @param tol The tolerance for the accounting identity check.
#' @return A data frame.
#' @export
decomp <- function(
    data, 
    tname, 
    gname, 
    yname, 
    sname, 
    tol = 1e-10) {

  # --- input validation
  if (!is.data.frame(data)) {
    stop("Error: `data` must be a data frame. Check your input.")
  }
  required <- c(tname, gname, yname, sname)
  missing_cols <- setdiff(required, names(data))
  if (length(missing_cols) > 0L) {
    stop(
      "Error: Column(s) not found in `data`: ",
      paste(missing_cols, collapse = ", "),
      ". Check your column names."
    )
  }
  if (!is.numeric(data[[yname]])) {
    stop("Error: `", yname, "` must be numeric. Check your data.")
  }
  if (!is.numeric(data[[sname]])) {
    stop("Error: `", sname, "` must be numeric. Check your data.")
  }

  # --- check if shares sum to ~1 within each period
  share_sums <- tapply(
    data[[sname]], 
    data[[tname]], sum)
  bad <- which(abs(share_sums - 1) > 0.01)
  if (length(bad) > 0L) {
    warning(
      "Shares do not sum to 1 (within tolerance 0.01) in period(s): ",
      paste(names(share_sums)[bad], collapse = ", ")
    )
  }
  tvals <- sort(unique(data[[tname]]))
  if (length(tvals) < 2L) {
    stop("Error: We need at least 2 time periods. Check your `tname` call.")
  }

  # --- standardize column names
  d <- data.frame(
    g = data[[gname]],
    t = data[[tname]],
    y = data[[yname]],
    s = data[[sname]]
  )
  d <- d[order(d$g, d$t), ]
  period_list <- vector("list", length(tvals))
  names(period_list) <- as.character(tvals)
  for (i in seq_along(tvals)) {
    dd <- d[d$t == tvals[i], c("g", "y", "s")]
    period_list[[i]] <- data.frame(
      g = dd$g,
      y = dd$y,
      s = dd$s,
      stringsAsFactors = FALSE
    )
  }

  # --- pairwise decomposition
  pair_decomp <- function(
    prev, 
    curr, 
    t_prev, 
    t_curr) {
    all_g <- sort(unique(c(prev$g, curr$g)))
    P <- merge(
      data.frame(g = all_g, stringsAsFactors = FALSE),
      prev, by = "g", all.x = TRUE
    )
    names(P) <- c("g", "y_prev", "s_prev")
    C_df <- merge(
      data.frame(g = all_g, stringsAsFactors = FALSE),
      curr, by = "g", all.x = TRUE
    )
    names(C_df) <- c("g", "y_curr", "s_curr")
    M <- merge(P, C_df, by = "g", all = TRUE)
    ## group membership sets
    per <- !is.na(M$s_prev) & !is.na(M$s_curr)
    ent <- is.na(M$s_prev)  & !is.na(M$s_curr)
    ext <- !is.na(M$s_prev) & is.na(M$s_curr)
    ## overall means
    ybar_prev <- sum(M$s_prev[per | ext] * M$y_prev[per | ext], 
                     na.rm = TRUE)
    ybar_curr <- sum(M$s_curr[per | ent] * M$y_curr[per | ent], 
                     na.rm = TRUE)
    ybar_delta <- ybar_curr - ybar_prev
    ## composition effect
    C_t <- sum(
      (M$s_curr[per] - M$s_prev[per]) * M$y_prev[per],
      na.rm = TRUE
    ) +
      sum(M$s_curr[ent] * M$y_curr[ent], na.rm = TRUE) -
      sum(M$s_prev[ext] * M$y_prev[ext], na.rm = TRUE)
    ## within-group change
    W_t <- sum(
      M$s_prev[per] * (M$y_curr[per] - M$y_prev[per]),
      na.rm = TRUE
    )
    ## interaction
    R_t <- sum(
      (M$s_curr[per] - M$s_prev[per]) * (M$y_curr[per] - M$y_prev[per]),
      na.rm = TRUE
    )
    ## accounting check
    if (!isTRUE(all.equal(ybar_delta, 
                          C_t + W_t + R_t, 
                          tolerance = tol))) {
      warning(
        "Accounting check failed for periods ", 
        t_prev, " -> ", t_curr, ". ",
        "Delta = ", round(ybar_delta, 6),
        ", C + W + R = ", round(C_t + W_t + R_t, 6)
      )
    }
    ## final prep
    data.frame(
      prev_period = t_prev,
      curr_period = t_curr,
      prev_ybar   = ybar_prev,
      curr_ybar   = ybar_curr,
      delta_ybar  = ybar_delta,
      C = C_t,
      W = W_t,
      R = R_t
    )
  }

  # --- decompose each consecutive pair
  results <- vector("list", length(tvals) - 1L)
  for (i in 2:length(tvals)) {
    results[[i - 1L]] <- pair_decomp(
      prev   = period_list[[i - 1L]],
      curr   = period_list[[i]],
      t_prev = tvals[i - 1L],
      t_curr = tvals[i]
    )
  }
  out <- do.call(rbind, results)
  rownames(out) <- NULL
  class(out) <- c("opin_decomp", "data.frame")
  out
}
