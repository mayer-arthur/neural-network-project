# Lancer avec Rscript dans un processus distinct de RStudio.
invisible(capture.output(source("scripts/reprendre_lot.R")))
# Sous Windows, cuDNN charge ses DLL de convolution a la demande.
if (.Platform$OS.type == "windows" && nzchar(Sys.getenv("TORCH_HOME"))) {
  libs <- file.path(Sys.getenv("TORCH_HOME"), "lib")
  Sys.setenv(PATH = paste(normalizePath(libs), Sys.getenv("PATH"), sep = .Platform$path.sep))
}
library(torch)

# Une annotation unique par classe, puis trois ECG multi-etiquettes.
# Chaque exemple provient d'un patient different des plis 1 a 8.
n_labels <- rowSums(Y)
choisis <- integer()
ajouter <- function(masque, n) {
  candidats <- which(train_annote & masque & !meta$patient_id %in% meta$patient_id[choisis])
  candidats <- candidats[!duplicated(meta$patient_id[candidats])]
  stopifnot(length(candidats) >= n)
  c(choisis, head(candidats, n))
}
for (classe in classes) choisis <- ajouter(n_labels == 1 & Y[, classe] == 1, 1)
choisis <- ajouter(n_labels >= 2, 3)
signaux <- lapply(meta$filename_lr[choisis], lire_ecg)
stopifnot(all(vapply(signaux, function(x) identical(rownames(x), derivations) &&
                      all(is.finite(x)), logical(1))))
x <- aperm(simplify2array(unname(signaux)), c(3, 1, 2))
device <- if (cuda_is_available()) "cuda" else "cpu"
x <- torch_tensor(unname(x), dtype = torch_float(), device = device)
y <- torch_tensor(unname(Y[choisis, , drop = FALSE]), dtype = torch_float(), device = device)

torch_manual_seed(2027)
net <- nn_sequential(nn_conv1d(12, 16, kernel_size = 7, stride = 2),
                     nn_relu(), nn_adaptive_avg_pool1d(32), nn_flatten(),
                     nn_linear(16 * 32, 5))
net$to(device = device)
opt <- optim_adam(net$parameters, lr = 0.01)
cat("Moteur :", device, "\n")
for (etape in 0:150) {
  logits <- net(x)
  perte <- nnf_binary_cross_entropy_with_logits(logits, y)
  if (etape %% 25 == 0) {
    exacts <- as.integer((logits$ge(0) == y$gt(0))$all(dim = 2)$sum()$item())
    cat(sprintf("Etape %3d | perte %.4f | ECG entierement corrects %d/8\n",
                etape, perte$item(), exacts))
  }
  if (etape == 150) break
  opt$zero_grad()
  perte$backward()
  opt$step()
}
