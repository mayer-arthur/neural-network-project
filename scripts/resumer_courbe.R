# Rscript scripts/resumer_courbe.R, apres les deux comparaisons pour chaque taille.
tailles <- c(500L, 2000L, 8000L)
dossiers <- c("resultats", file.path("resultats", paste0("n", tailles[-1])))
lire_scores <- function(n, dossier) {
  s <- read.csv(file.path(dossier, "comparaison_logistique.csv"))
  stopifnot(setequal(s$classe, c("NORM", "MI", "STTC", "CD", "HYP")), !anyDuplicated(s$classe))
  configs <- c("ridge_II", "ridge_12", "cnn_II", "cnn_12")
  stopifnot(all(is.finite(as.matrix(s[configs]))))
  s <- rbind(s[c("classe", configs)], data.frame(classe = "Macro", as.list(colMeans(s[configs]))))
  data.frame(patients_entrainement = n, s, row.names = NULL)
}
courbe <- do.call(rbind, Map(lire_scores, tailles, dossiers))
write.csv(courbe, "resultats/courbe_apprentissage.csv", row.names = FALSE)
png("resultats/courbe_apprentissage.png", width = 1500, height = 740, res = 150)
par(mfrow = c(1, 2), mar = c(4.6, 4.2, 3.1, 1), oma = c(0, 0, 1.8, 0))
couleurs <- c("#205D78", "#A64427")
for (classe in c("HYP", "Macro")) {
  s <- courbe[courbe$classe == classe, ]
  matplot(1:3, s[c("cnn_12", "ridge_12")], type = "b", lty = c(1, 2), pch = c(16, 17),
          col = couleurs, lwd = 2, xaxt = "n", ylim = c(0, 1), bty = "l",
          xlab = "Patients d'entra\u00eenement", ylab = "Pr\u00e9cision moyenne",
          main = if (classe == "HYP") "Hypertrophie" else "Moyenne des 5 cat\u00e9gories")
  axis(1, at = 1:3, labels = c("500", "2 000", "8 000"))
  legend("bottomright", c("R\u00e9seau convolutif", "R\u00e9gression ridge"), col = couleurs,
         lwd = 2, lty = c(1, 2), pch = c(16, 17), bty = "n", cex = 0.85)
}
mtext("12 d\u00e9rivations, m\u00eames 1 667 patients de validation", outer = TRUE, font = 2)
dev.off()
print(courbe[courbe$classe %in% c("HYP", "Macro"), ], row.names = FALSE, digits = 4)
