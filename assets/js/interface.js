(() => {
  const base = new URL("../../", document.currentScript.src);
  const header = document.querySelector("#atlas-header");
  if (!header) return;
  const page = header.dataset.page;
  const fr = document.documentElement.lang.startsWith("fr");
  const lang = fr ? "fr" : "en";
  const paths = {
    fr: {
      home: "index.html",
      signal: "fr/signal.html",
      network: "fr/reseau.html",
      results: "fr/resultats.html",
      context: "fr/contexte.html",
      lab: "fr/atelier.html",
      thresholds: "fr/seuils.html",
      gallery: "fr/galerie.html",
    },
    en: {
      home: "en/index.html",
      signal: "en/signal.html",
      network: "en/network.html",
      results: "en/results.html",
      context: "en/context.html",
      lab: "en/workshop.html",
      thresholds: "en/thresholds.html",
      gallery: "en/gallery.html",
    },
  };
  const labels = fr
    ? ["Vue d’ensemble", "Signal", "Réseau", "Résultats", "Contexte", "Atelier", "Seuils", "Galerie"]
    : ["Overview", "Signal", "Network", "Results", "Context", "Workshop", "Thresholds", "Gallery"];
  const url = (path) => new URL(path, base).href;
  const anchor = (key, i) =>
    '<a href="' +
    url(paths[lang][key]) +
    '" ' +
    (key === page ? 'aria-current="page"' : "") +
    ">" +
    labels[i] +
    "</a>";
  header.innerHTML =
    '<header class="shell top"><a class="skip" href="#atlas-main">' +
    (fr ? "Aller au contenu" : "Skip to content") +
    '</a><a class="brand" href="' +
    url(paths[lang].home) +
    '"><img alt="" src="' +
    url("assets/atlas.svg") +
    '"><span>Atlas <b>ECG</b></span></a><nav id="nav-pages" aria-label="' +
    (fr ? "Pages du site" : "Site pages") +
    '">' +
    Object.keys(paths[lang]).map(anchor).join("") +
    '</nav><div class="locale" aria-label="Language / Langue">' +
    ["fr", "en"]
      .map(
        (l) =>
          '<a lang="' +
          l +
          '" hreflang="' +
          l +
          '" aria-label="' +
          (l === "fr" ? "Français" : "English") +
          '" ' +
          (l === lang ? 'aria-current="true"' : "") +
          ' href="' +
          url(paths[l][page]) +
          '">' +
          l.toUpperCase() +
          "</a>",
      )
      .join("") +
    '</div><button class="menu-btn" aria-controls="nav-pages" aria-expanded="false">Menu</button></header>';
  const first = header.nextElementSibling;
  if (first) {
    first.id = "atlas-main";
    first.tabIndex = -1;
  }
  header.querySelector(".menu-btn").onclick = (e) => {
    const open = header.querySelector("nav").classList.toggle("open");
    e.currentTarget.setAttribute("aria-expanded", String(open));
  };
  document.getElementById("atlas-footer").innerHTML =
    '<footer class="footer shell"><strong>Atlas ECG · Arthur Mayer</strong><span>' +
    (fr ? "Données et extrait ECG" : "Data and ECG excerpt") +
    ' · <a href="https://doi.org/10.13026/kfzx-aw45">PTB-XL 1.0.3, Wagner et al.</a> · <a href="https://creativecommons.org/licenses/by/4.0/">CC BY 4.0</a></span><a href="https://github.com/mayer-arthur/neural-network-project">' +
    (fr ? "Dépôt GitHub" : "GitHub repository") +
    " ↗</a></footer>";
  window.Atlas = { base, fr };
})();
