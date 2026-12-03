source("R/lire_ecg.R", encoding = "UTF-8")
meta <- read.csv(file.path(dossier_ptbxl(), "ptbxl_database.csv"))
dico <- read.csv(file.path(dossier_ptbxl(), "scp_statements.csv"), row.names = 1)
classes <- c("NORM", "MI", "STTC", "CD", "HYP")
motif <- "'([^']+)'[[:space:]]*:"
cles <- regmatches(meta$scp_codes, gregexpr(motif, meta$scp_codes))
cibles <- function(entrees) {
  codes <- sub(motif, "\\1", entrees)
  as.integer(classes %in% dico[codes, "diagnostic_class"])
}
Y <- t(vapply(cles, cibles, integer(5)))
dimnames(Y) <- list(meta$ecg_id, classes)
train <- meta$strat_fold %in% 1:8
train_annote <- train & rowSums(Y) > 0
Y_train <- Y[train_annote, , drop = FALSE]
effectifs <- colSums(Y_train)
frequences <- data.frame(categorie = classes, nb_ecg = as.integer(effectifs),
                         pourcentage = round(100 * effectifs / nrow(Y_train), 1))
idx <- head(which(train_annote), 8)
signaux <- lapply(meta$filename_lr[idx], lire_ecg)
derivations <- rownames(signaux[[1]])
stopifnot("II" %in% derivations, all(vapply(signaux, function(s) {
  identical(rownames(s), derivations) && all(is.finite(s))
}, logical(1))))
y8 <- Y[as.character(meta$ecg_id[idx]), , drop = FALSE]
# Dans RStudio, conserver des tableaux R ordinaires.
x12 <- aperm(simplify2array(unname(signaux)), c(3, 1, 2))
dimnames(x12) <- list(as.character(meta$ecg_id[idx]), derivations, NULL)
x1 <- x12[, "II", , drop = FALSE]
stopifnot(identical(dim(x12), c(8L, 12L, 1000L)),
          identical(dim(x1), c(8L, 1L, 1000L)),
          identical(dim(y8), c(8L, 5L)),
          identical(rownames(y8), dimnames(x12)[[1]]),
          identical(as.numeric(x1[1, 1, ]), as.numeric(signaux[[1]]["II", ])))

# Optionnel : tester les tenseurs dans un processus R separe de RStudio.
verifier_lot_torch <- function() {
  fichier <- tempfile(fileext = ".rds")
  on.exit(unlink(fichier), add = TRUE)
  saveRDS(list(x12 = x12, x1 = x1, y = y8), fichier)
  exe <- file.path(R.home("bin"), if (.Platform$OS.type == "windows") "Rscript.exe" else "Rscript")
  statut <- system2(exe, c("--no-restore", "--no-save", "scripts/tester_lot_torch.R", shQuote(fichier)))
  if (statut != 0L) stop("Le processus torch a echoue (code ", statut, "). Le lot R reste disponible.")
  invisible(TRUE)
}

print(frequences[order(-frequences$nb_ecg), ], row.names = FALSE)
cat("x12 :", dim(x12), "\nx1  :", dim(x1), "\ny8  :", dim(y8), "\n")
