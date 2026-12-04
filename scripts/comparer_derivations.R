# Depuis la racine du projet : Rscript scripts/comparer_derivations.R
invisible(capture.output(source("scripts/reprendre_lot.R")))
if (.Platform$OS.type == "windows" && nzchar(Sys.getenv("TORCH_HOME"))) {
  libs <- normalizePath(file.path(Sys.getenv("TORCH_HOME"), "lib"))
  Sys.setenv(PATH = paste(libs, Sys.getenv("PATH"), sep = .Platform$path.sep))
}
library(torch)
device <- if (cuda_is_available()) "cuda" else "cpu"
replication <- "--replication" %in% commandArgs(trailingOnly = TRUE)
source("R/cohorte_pilote.R")
tenseur <- function(x) torch_tensor(unname(x), dtype = torch_float(), device = device)
charger <- function(ids) {
  sortie <- torch_empty(c(length(ids), length(derivations), 1000L), device = device)
  for (lot in split(seq_along(ids), ceiling(seq_along(ids) / 128))) {
    ecgs <- lapply(meta$filename_lr[ids[lot]], lire_ecg)
    stopifnot(all(vapply(ecgs, function(e) identical(rownames(e), derivations) &&
                           all(is.finite(e)), logical(1))))
    sortie[lot, , ] <- tenseur(aperm(simplify2array(unname(ecgs)), c(3, 1, 2)))
  }
  sortie
}
x <- charger(entr)
v <- charger(val)
centre <- x$mean(dim = c(1, 3), keepdim = TRUE)
echelle <- x$std(dim = c(1, 3), keepdim = TRUE)$clamp(min = 1e-6)
x <- (x - centre) / echelle
v <- (v - centre) / echelle
y <- tenseur(Y[entr, , drop = FALSE])
verite <- Y[val, , drop = FALSE]
stopifnot(all(colSums(verite) > 0), all(colSums(verite) < nrow(verite)))

# Les deux modeles voient exactement les memes lots dans le meme ordre.

entrainer <- function(leads, graine, garder = FALSE) {
  torch_manual_seed(graine)
  xx <- x[, leads, , drop = FALSE]
  vv <- v[, leads, , drop = FALSE]
  reseau <- nn_sequential(nn_conv1d(length(leads), 24, 9, stride = 2), nn_relu(),
                          nn_max_pool1d(4), nn_conv1d(24, 32, 7), nn_relu(),
                          nn_adaptive_avg_pool1d(8), nn_flatten(), nn_linear(256, 5))
  reseau$to(device = device)
  optim <- optim_adam(reseau$parameters, lr = 0.001)
  for (ordre in ordres) {
    for (lot in split(ordre, ceiling(seq_along(ordre) / 32))) {
      optim$zero_grad()
      perte <- nnf_binary_cross_entropy_with_logits(reseau(xx[lot, , , drop = FALSE]),
                                                    y[lot, , drop = FALSE])
      perte$backward()
      optim$step()
    }
  }
  reseau$eval()
  if (garder) return(reseau)
  with_no_grad(as_array(reseau(vv)$cpu()))
}

if ("--laboratoire" %in% commandArgs(trailingOnly = TRUE)) {
  stopifnot(replication, taille == 8000L, !test_final)
  source("R/exporter_laboratoire.R")
  voies <- list(ii = match("II", derivations), douze = seq_along(derivations))
  modeles <- lapply(voies, entrainer, graine = 2027L, garder = TRUE)
  entrees <- lapply(voies, function(d) v[, d, , drop = FALSE])
  exporter_laboratoire(modeles, entrees, verite, val, meta, classes)
  quit(save = "no", status = 0L)
}
source("R/precision_moyenne.R")
evaluer <- function(scores) {
  vapply(seq_along(classes), function(j) precision_moyenne(verite[, j], scores[, j]), numeric(1))
}
cat("Moteur", device, "-", length(entr), "patients en apprentissage,", length(val), if (test_final) "en test final.\n" else "en validation.\n")
stabilite <- "--stabilite" %in% commandArgs(trailingOnly = TRUE)
graines <- if (stabilite || replication) c(2027L, 2028L, 2029L) else 2027L

predictions <- lapply(graines, function(graine) {
  cat("Initialisation", graine, "\n")
  list(ii = entrainer(match("II", derivations), graine),
       douze = entrainer(seq_along(derivations), graine))
})
comparer <- function(graine, prediction) {
  ii <- evaluer(prediction$ii)
  douze <- evaluer(prediction$douze)
  data.frame(graine = graine, classe = classes, positifs = colSums(verite),
             prevalence = colMeans(verite), II = ii, douze = douze, gain = douze - ii)
}
resultats <- do.call(rbind, Map(comparer, graines, predictions))
stopifnot(all(is.finite(resultats$gain)))
print(resultats, digits = 4, row.names = FALSE)
macro <- aggregate(cbind(II, douze, gain) ~ graine, resultats, mean)
cat("Precision moyenne macro par initialisation :\n")
print(macro, digits = 4, row.names = FALSE)
if (stabilite && !replication) {
  dir.create(dossier_resultats, recursive = TRUE, showWarnings = FALSE)
  write.csv(resultats, file.path(dossier_resultats, "stabilite_initialisations.csv"), row.names = FALSE)
}

if (test_final) {
  saveRDS(list(ecg = meta$ecg_id[val], patients = meta$patient_id[val], verite = verite,
               scores = predictions, graines = graines), file.path(dossier_resultats, "reseau.rds"))
  write.csv(resultats, file.path(dossier_resultats, "reseau_par_graine.csv"), row.names = FALSE)
}
if (replication && !test_final) {
  # Une ligne par patient. Chaque tirage est commun aux deux reseaux et aux trois graines.
  gain_moyen <- function(ids) {
    differences <- vapply(predictions, function(pred) {
      vapply(seq_along(classes), function(j) {
        cible <- verite[ids, j]
        precision_moyenne(cible, pred$douze[ids, j]) - precision_moyenne(cible, pred$ii[ids, j])
      }, numeric(1))
    }, numeric(length(classes)))
    rowMeans(differences)
  }
  set.seed(2031)
  boot <- replicate(1000, gain_moyen(sample.int(nrow(verite), replace = TRUE)))
  moyenne <- rowMeans(matrix(resultats$gain, nrow = length(classes)))
  stopifnot(isTRUE(all.equal(moyenne, gain_moyen(seq_len(nrow(verite))))), all(is.finite(boot)))
  bornes <- t(apply(boot, 1, quantile, probs = c(0.025, 0.975), names = FALSE))
  synthese <- data.frame(classe = classes, patients = nrow(verite), positifs = colSums(verite),
                         gain = moyenne, bas = bornes[, 1], haut = bornes[, 2], row.names = NULL)
  print(synthese, digits = 4, row.names = FALSE)
  dir.create(dossier_resultats, recursive = TRUE, showWarnings = FALSE)
  write.csv(synthese, file.path(dossier_resultats, "replication_validation.csv"), row.names = FALSE)
  write.csv(resultats, file.path(dossier_resultats, "replication_par_graine.csv"), row.names = FALSE)
  png(file.path(dossier_resultats, "replication_validation.png"), width = 1400, height = 780, res = 150)
  par(mar = c(5, 5, 4, 2))
  y <- rev(seq_along(classes))
  plot(synthese$gain, y, xlim = range(c(bornes, 0)) + c(-0.015, 0.015), ylim = c(0.5, 5.5),
       yaxt = "n", ylab = "", xlab = "Diff\u00e9rence de pr\u00e9cision moyenne (12 d\u00e9rivations moins II)",
       main = "Gain par cat\u00e9gorie chez les nouveaux patients du pli 9", type = "n", bty = "n")
  axis(2, at = y, labels = classes, las = 1, tick = FALSE)
  abline(v = 0, lty = 2, col = "grey45")
  segments(synthese$bas, y, synthese$haut, y, col = "#235772", lwd = 2)
  points(synthese$gain, y, pch = 19, col = "#235772", cex = 1.4)
  mtext(sprintf("%d patients  |  3 initialisations  |  IC bootstrap appari\u00e9s \u00e0 95 %%", nrow(verite)),
        side = 3, line = 0.4, cex = 0.85)
  dev.off()
}
