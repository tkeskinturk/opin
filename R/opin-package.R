
# suppress R CMD check NOTEs for ggplot2 aes() column references
utils::globalVariables(c(
  "xmin", 
  "xmax", 
  "ymin", 
  "ymax",
  "effect_label",
  "time", 
  "phi"))

#' @keywords internal
"_PACKAGE"
