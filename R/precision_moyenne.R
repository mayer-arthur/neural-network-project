# Precision moyenne par classe, en traitant ensemble les scores ex aequo.
precision_moyenne <- function(cible, score) {
  ordre <- order(score, decreasing = TRUE)
  fins <- cumsum(rle(score[ordre])$lengths)
  vp <- cumsum(cible[ordre])[fins]
  sum(diff(c(0, vp)) * vp / fins) / sum(cible)
}
