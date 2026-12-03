args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 1L)
lot <- readRDS(args[1L])
device <- if (torch::cuda_is_available()) "cuda" else "cpu"
tenseur <- function(x) torch::torch_tensor(unname(x), dtype = torch::torch_float(), device = device)
x12 <- tenseur(lot$x12)
x1 <- tenseur(lot$x1)
y <- tenseur(lot$y)
lead <- match("II", dimnames(lot$x12)[[2L]])
stopifnot(all(dim(x12) == c(8L, 12L, 1000L)), all(dim(y) == c(8L, 5L)),
          isTRUE(torch::torch_equal(x12[, lead, , drop = FALSE], x1)))
cat("Tenseurs du lot verifies dans une session separee :", device, "\n")
