set.seed(2027)

# Tirer des patients puis un ECG annote par patient.
tirer <- function(plis, n) {
  ids <- which(meta$strat_fold %in% plis & rowSums(Y) > 0)
  groupes <- split(ids, meta$patient_id[ids])
  patients <- sample(names(groupes), n)
  unname(vapply(groupes[patients], function(g) g[sample.int(length(g), 1)], integer(1)))
}
entr <- tirer(1:8, 500)
val <- tirer(9, 250)
stopifnot(!anyDuplicated(meta$patient_id[c(entr, val)]))
# Generer les lots au meme point du generateur R que dans le pilote.
ordres <- replicate(12, sample.int(length(entr)), simplify = FALSE)
if (replication) {
  pilote <- val
  eligibles <- which(meta$strat_fold == 9 & rowSums(Y) > 0 &
                     !meta$patient_id %in% meta$patient_id[pilote])
  groupes <- split(eligibles, meta$patient_id[eligibles])
  set.seed(2030)
  val <- unname(vapply(groupes, function(g) g[sample.int(length(g), 1)], integer(1)))
  stopifnot(!anyDuplicated(meta$patient_id[c(entr, pilote, val)]), all(meta$strat_fold[val] == 9))
}

# Conserver exactement les 500 ECG historiques et ajouter des patients emboites.
arg_n <- grep("^--patients=", commandArgs(trailingOnly = TRUE), value = TRUE)
stopifnot(length(arg_n) <= 1L)
taille <- if (length(arg_n)) as.integer(sub("^--patients=", "", arg_n)) else 500L
stopifnot(taille %in% c(500L, 2000L, 8000L), taille == 500L || replication)
if (taille > 500L) {
  possibles <- which(train_annote & !meta$patient_id %in% meta$patient_id[entr])
  candidats <- split(possibles, meta$patient_id[possibles])
  set.seed(2033)
  ordre_patients <- sample.int(length(candidats))
  extras <- vapply(candidats[ordre_patients], function(g) g[sample.int(length(g), 1)], integer(1))
  entr <- c(entr, unname(head(extras, taille - 500L)))
  stopifnot(length(entr) == taille, !anyDuplicated(meta$patient_id[c(entr, pilote, val)]),
            all(meta$strat_fold[entr] %in% 1:8))
  set.seed(2027)
  ordres <- replicate(12, sample.int(length(entr)), simplify = FALSE)
}
dossier_resultats <- if (taille == 500L) "resultats" else file.path("resultats", paste0("n", taille))

test_final <- "--test-final" %in% commandArgs(trailingOnly = TRUE)
if (test_final) {
  stopifnot(replication, taille == 8000L)
  ids_test <- which(meta$strat_fold == 10 & rowSums(Y) > 0)
  groupes_test <- split(ids_test, meta$patient_id[ids_test])
  set.seed(2034)
  val <- unname(vapply(groupes_test, function(g) g[sample.int(length(g), 1)], integer(1)))
  stopifnot(!anyDuplicated(meta$patient_id[val]), all(meta$strat_fold[val] == 10),
            !any(meta$patient_id[val] %in% meta$patient_id[meta$strat_fold != 10]),
            !any(meta$patient_id[entr] %in% meta$patient_id[val]))
  dossier_resultats <- file.path("resultats", "test_final")
  dir.create(dossier_resultats, recursive = TRUE, showWarnings = FALSE)
}
