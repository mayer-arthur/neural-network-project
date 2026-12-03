const labels = (t) => ({
  NORM: t("ECG normal", "Normal ECG"),
  MI: t("Infarctus", "Myocardial infarction"),
  STTC: t("Altérations ST/T", "ST/T changes"),
  CD: t("Troubles de conduction", "Conduction disturbance"),
  HYP: t("Hypertrophie", "Hypertrophy"),
  Macro: t("Moyenne macro", "Macro average"),
});
const fmt = (x) =>
  Number(x).toLocaleString(window.Atlas.fr ? "fr-CA" : "en-CA", {
    minimumFractionDigits: 3,
    maximumFractionDigits: 3,
  });
export function results(el, d, t) {
  let key = "HYP";
  const dict = labels(t);
  el.className = "panel";
  el.innerHTML =
    '<div class="control-row"><label for="category">' +
    t("Catégorie", "Category") +
    ' <select id="category">' +
    d.scores
      .map(
        (r) =>
          '<option value="' +
          r.classe +
          '">' +
          dict[r.classe] +
          " (" +
          r.classe +
          ")</option>",
      )
      .join("") +
    '</select></label><span class="net-meta"></span></div><div class="bars" aria-live="polite"></div><p class="fine">' +
    t(
      "Précision moyenne (AP) sur une échelle de 0 à 1. Une valeur plus élevée correspond à un meilleur classement des cas annotés.",
      "Average precision (AP) on a scale from 0 to 1. Higher values indicate better ranking of annotated cases.",
    ) +
    "</p>";
  const select = el.querySelector("select");
  select.value = key;
  function draw() {
    const v = d.scores.find((x) => x.classe === key);
    el.querySelector(".net-meta").textContent =
      v.positifs +
      " / " +
      v.patients +
      " " +
      t("patients annotés", "positive patients");
    el.querySelector(".bars").innerHTML = [
      ["cnn_II", t("Réseau · II", "CNN · II"), "#7b9d79"],
      ["cnn_12", t("Réseau · 12", "CNN · 12"), "#245b49"],
      ["ridge_II", "Ridge · II", "#d7a084"],
      ["ridge_12", "Ridge · 12", "#a85b40"],
    ]
      .map(
        ([k, n, col]) =>
          '<div class="bar"><span>' +
          n +
          '</span><span class="track"><i style="width:' +
          v[k] * 100 +
          "%;background:" +
          col +
          '"></i></span><span>' +
          fmt(v[k]) +
          "</span></div>",
      )
      .join("");
  }
  select.onchange = () => {
    key = select.value;
    draw();
  };
  draw();
}
export function learning(el, d, t) {
  const dict = labels(t);
  el.className = "panel";
  el.innerHTML =
    '<div class="control-row"><label>' +
    t("Catégorie", "Category") +
    " <select>" +
    Object.entries(dict)
      .map(([k, v]) => '<option value="' + k + '">' + v + "</option>")
      .join("") +
    '</select></label></div><div class="table-slot" aria-live="polite"></div>';
  const s = el.querySelector("select");
  s.value = "HYP";
  function draw() {
    const rows = d.learning.filter((x) => x.classe === s.value);
    el.querySelector(".table-slot").innerHTML =
      '<table class="mini-table"><thead><tr><th>' +
      t("Patients d’entraînement", "Training patients") +
      "</th><th>" +
      t("Réseau · 12", "CNN · 12") +
      "</th><th>Ridge · 12</th></tr></thead><tbody>" +
      rows
        .map(
          (r) =>
            "<tr><td>" +
            r.patients_entrainement.toLocaleString(
              window.Atlas.fr ? "fr-CA" : "en-CA",
            ) +
            "</td><td>" +
            fmt(r.cnn_12) +
            "</td><td>" +
            fmt(r.ridge_12) +
            "</td></tr>",
        )
        .join("") +
      "</tbody></table>";
  }
  s.onchange = draw;
  draw();
}
