# Called with both trained networks and their normalized validation inputs.
exporter_laboratoire <- function(modeles, entrees, verite, ids, meta, classes) {
  probabilites <- Map(function(m, z) with_no_grad(as_array(torch_sigmoid(m(z))$cpu())),
                      modeles, entrees)
  p <- probabilites$douze
  # Rank positive and negative annotations separately; use distinct ECGs.
  ecarts <- list(faux_positif = ifelse(verite == 0, p, -Inf),
                 faux_negatif = ifelse(verite == 1, 1 - p, -Inf))
  selection <- integer()
  raisons <- character()
  cibles <- integer()
  ajouter <- function(i, raison, j) {
    selection <<- c(selection, i)
    raisons <<- c(raisons, raison)
    cibles <<- c(cibles, j)
  }
  for (raison in names(ecarts)) {
    for (j in seq_along(classes)) {
      rang <- order(ecarts[[raison]][, j], decreasing = TRUE)
      i <- rang[!rang %in% selection][1]
      if (ecarts[[raison]][i, j] > 0.5) ajouter(i, raison, j)
    }
  }
  partiels <- which(rowSums(verite == 1 & p >= 0.5) > 0 & rowSums(verite == 1 & p < 0.5) > 0)
  candidats <- setdiff(partiels, selection)
  if (length(candidats)) ajouter(candidats[1], "partiel", which(verite[candidats[1], ] == 1 & p[candidats[1], ] < 0.5)[1])
  stopifnot(length(selection) > 0, !anyDuplicated(selection))
  activations <- function(m, z, i) {
    with_no_grad({
      h <- z[i, , , drop = FALSE]
      sortie <- list()
      for (k in 1:6) {
        h <- m[[k]](h)
        # Show post-ReLU feature maps, temporal max pooling and final pooled bins.
        if (k %in% c(2, 3, 5, 6)) {
          mat <- as_array(h$cpu())[1, , ]
          sortie[[length(sortie) + 1L]] <- lapply(seq_len(nrow(mat)), function(f) unname(mat[f, ]))
        }
      }
      sortie
    })
  }
  exemples <- lapply(seq_along(selection), function(k) {
    i <- selection[k]
    signal <- lire_ecg(meta$filename_lr[ids[i]])
    list(id = meta$ecg_id[ids[i]], reason = raisons[k], target = classes[cibles[k]],
         labels = as.list(as.integer(verite[i, ])),
         leads = setNames(lapply(seq_len(nrow(signal)), function(j) unname(signal[j, ])), rownames(signal)),
         scores = lapply(probabilites, function(s) unname(s[i, ])),
         layers = Map(function(m, z) activations(m, z, i), modeles, entrees))
  })
  seuils <- lapply(probabilites, function(s) lapply(seq_along(classes), function(j) {
    t(vapply(0:100 / 100, function(seuil) {
      pred <- s[, j] >= seuil
      vrai <- verite[, j] == 1
      as.integer(c(sum(pred & vrai), sum(pred & !vrai), sum(!pred & vrai), sum(!pred & !vrai)))
    }, integer(4)))
  }))
  dir.create("site/donnees/cas", showWarnings = FALSE, recursive = TRUE)
  for (x in exemples) {
    jsonlite::write_json(x, file.path("site/donnees/cas", paste0(x$id, ".json")), digits = 5, auto_unbox = TRUE)
  }
  jsonlite::write_json(list(n = nrow(verite), training = taille, seed = 2027, classes = classes,
    cases = lapply(exemples, function(x) x[c("id","reason","target","labels","scores")]), thresholds = seuils),
    "site/donnees/laboratoire.json", digits = 8, auto_unbox = TRUE)
}