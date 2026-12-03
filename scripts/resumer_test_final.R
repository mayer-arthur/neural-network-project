# Rscript scripts/resumer_test_final.R
source("R/precision_moyenne.R")
dossier <- file.path("resultats", "test_final")
cnn <- readRDS(file.path(dossier, "reseau.rds"))
ridge <- readRDS(file.path(dossier, "ridge.rds"))
stopifnot(identical(cnn$ecg, ridge$ecg), identical(cnn$patients, ridge$patients),
          identical(cnn$verite, ridge$verite), !anyDuplicated(cnn$patients),
          identical(cnn$graines, 2027:2029))
y <- cnn$verite
classes <- colnames(y)
stopifnot(all(colSums(y) > 0), all(colSums(y) < nrow(y)))
for (mat in c(list(ridge$ii, ridge$douze), unlist(cnn$scores, recursive = FALSE))) {
  stopifnot(identical(dim(mat), dim(y)), all(is.finite(mat)))
}
scores_classe <- function(j, ids) {
  ap <- function(mat) precision_moyenne(y[ids, j], mat[ids, j])
  c(cnn_II = mean(vapply(cnn$scores, function(s) ap(s$ii), numeric(1))),
    cnn_12 = mean(vapply(cnn$scores, function(s) ap(s$douze), numeric(1))),
    ridge_II = ap(ridge$ii), ridge_12 = ap(ridge$douze))
}
indices <- seq_len(nrow(y))
scores <- as.data.frame(t(vapply(seq_along(classes), scores_classe,
                                 c(cnn_II = 0, cnn_12 = 0, ridge_II = 0, ridge_12 = 0),
                                 ids = indices)))
resultats <- data.frame(classe = classes, patients = nrow(y), positifs = colSums(y), scores,
                        row.names = NULL)
print(resultats, digits = 4, row.names = FALSE)
cat("Scores macro :\n")
print(colMeans(scores), digits = 4)
write.csv(resultats, file.path(dossier, "scores_finaux.csv"), row.names = FALSE)

contrastes <- function(ids) {
  s <- scores_classe(match("HYP", classes), ids)
  unname(c(s["cnn_12"] - s["cnn_II"], s["cnn_12"] - s["ridge_12"]))
}
set.seed(2035)
boot <- replicate(2000, contrastes(sample.int(nrow(y), replace = TRUE)))
stopifnot(all(is.finite(boot)))
bornes <- t(apply(boot, 1, quantile, probs = c(0.025, 0.975), names = FALSE))
hyp <- data.frame(comparaison = c("CNN 12 - CNN II", "CNN 12 - ridge 12"),
                  difference_AP = contrastes(indices), bas_95 = bornes[, 1], haut_95 = bornes[, 2])
print(hyp, digits = 4, row.names = FALSE)
write.csv(hyp, file.path(dossier, "contrastes_HYP.csv"), row.names = FALSE)
png(file.path(dossier, "hypertrophie_test_final.png"), width = 1500, height = 600, res = 160)
par(mar = c(4.5, 9, 3.8, 1))
ord <- 2:1
plot(hyp$difference_AP, ord, xlim = range(c(0, bornes)) + c(-0.025, 0.025), ylim = c(0.6, 2.45),
     type = "n", yaxt = "n", bty = "n", ylab = "", xlab = "Diff\u00e9rence de pr\u00e9cision moyenne",
     main = "Hypertrophie sur le pli de test final")
axis(2, at = ord, labels = hyp$comparaison, las = 1, tick = FALSE, cex.axis = 0.9)
abline(v = 0, lty = 2, col = "grey50")
segments(hyp$bas_95, ord, hyp$haut_95, ord, col = "#235772", lwd = 3)
points(hyp$difference_AP, ord, pch = 16, col = "#235772", cex = 1.4)
mtext(sprintf("%d patients, dont %d cas annot\u00e9s HYP  |  IC bootstrap appari\u00e9s \u00e0 95 %%",
              nrow(y), sum(y[, "HYP"])), side = 3, line = 0.35, cex = 0.8)
dev.off()
