# Depuis la racine du projet : Rscript scripts/comparer_logistique.R
invisible(capture.output(source("scripts/reprendre_lot.R")))
replication <- TRUE
source("R/cohorte_pilote.R")
source("R/precision_moyenne.R")

# Resumes de chaque derivation en mV, puis puissances spectrales a 100 Hz.
resumer <- function(lead) {
  seuils <- quantile(lead, c(0.05, 0.50, 0.95), names = FALSE)
  energie <- Mod(fft(lead - mean(lead))[1:501] / length(lead))^2
  hz <- (0:500) / 10
  bande <- function(lo, hi) log1p(sum(energie[hz >= lo & hz < hi]))
  c(moyenne = mean(lead), ecart_type = sd(lead), minimum = min(lead),
    maximum = max(lead), q05 = seuils[1], mediane = seuils[2], q95 = seuils[3],
    variation = mean(abs(diff(lead))), lente = bande(0.5, 5),
    intermediaire = bande(5, 15), rapide = bande(15, 40))
}
extraire <- function(i) {
  ecg <- lire_ecg(meta$filename_lr[i])
  stopifnot(identical(rownames(ecg), derivations), all(is.finite(ecg)))
  as.vector(apply(ecg, 1, resumer))
}
ids <- c(entr, val)
features <- t(vapply(ids, extraire, numeric(11L * length(derivations))))
selection_ii <- rep(derivations == "II", each = 11L)
apprentissage <- seq_along(entr)
validation <- length(entr) + seq_along(val)
verite <- Y[val, , drop = FALSE]
# Les memes cinq plis internes pour les deux configurations de chaque classe.
set.seed(2032)
plis <- lapply(classes, function(classe) {
  cible <- Y[entr, classe]
  fold <- integer(length(cible))
  for (groupe in split(seq_along(cible), cible)) {
    fold[groupe] <- sample(rep(1:5, length.out = length(groupe)))
  }
  fold
})
predire <- function(colonnes) {
  xx <- features[, colonnes, drop = FALSE]
  vapply(seq_along(classes), function(j) {
    modele <- glmnet::cv.glmnet(xx[apprentissage, , drop = FALSE], Y[entr, j],
                                family = "binomial", alpha = 0, foldid = plis[[j]],
                                type.measure = "deviance", standardize = TRUE)
    as.numeric(predict(modele, xx[validation, , drop = FALSE], s = "lambda.min",
                       type = "response"))
  }, numeric(length(val)))
}
ii <- predire(selection_ii)
douze <- predire(rep(TRUE, ncol(features)))
if (test_final) {
  saveRDS(list(ecg = meta$ecg_id[val], patients = meta$patient_id[val], verite = verite,
               ii = ii, douze = douze), file.path(dossier_resultats, "ridge.rds"))
} else {
  ap <- function(score, ids) {
    vapply(seq_along(classes), function(j) precision_moyenne(verite[ids, j], score[ids, j]), numeric(1))
  }
  tous <- seq_along(val)
  ap_ii <- ap(ii, tous)
  ap_douze <- ap(douze, tous)
  set.seed(2031)
  boot <- replicate(1000, {
    tirage <- sample.int(length(val), replace = TRUE)
    ap(douze, tirage) - ap(ii, tirage)
  })
  ic <- t(apply(boot, 1, quantile, c(.025, .975)))
  cnn <- read.csv(file.path(dossier_resultats, "replication_par_graine.csv"))
  stopifnot(nrow(cnn) == 15L, setequal(cnn$graine, 2027:2029), !anyDuplicated(cnn[c("graine","classe")]),
            all(cnn$positifs == colSums(verite)[cnn$classe]), all(is.finite(boot)))
  moy <- aggregate(cbind(II, douze) ~ classe, cnn, mean)
  moy <- moy[match(classes, moy$classe), ]
  res <- data.frame(classe = classes, positifs = colSums(verite), ridge_II = ap_ii,
                    ridge_12 = ap_douze, gain_ridge = ap_douze - ap_ii,
                    bas = ic[, 1], haut = ic[, 2], cnn_II = moy$II, cnn_12 = moy$douze)
  print(res, row.names = FALSE, digits = 4)
  print(colMeans(res[c("ridge_II", "ridge_12", "cnn_II", "cnn_12")]))
  write.csv(res, file.path(dossier_resultats, "comparaison_logistique.csv"), row.names = FALSE)
}
