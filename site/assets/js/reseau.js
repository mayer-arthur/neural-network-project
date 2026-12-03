export function network(el, data, t) {
  let leads = 12,
    active = 0;
  const stages = () => [
    [
      t("Entrée", "Input"),
      leads + " × 1000",
      0,
      t(
        "Chaque ligne contient les 1 000 points d’une dérivation, mesurés pendant dix secondes et standardisés avec les statistiques d’entraînement.",
        "Each row contains 1,000 samples from one lead, recorded over ten seconds and standardised using training statistics.",
      ),
    ],
    [
      "Conv1D + ReLU",
      "24 × 496",
      24 * (9 * leads + 1),
      t(
        "24 filtres parcourent des fenêtres de 9 points sur toutes les dérivations, avec un pas de 2. ReLU conserve les réponses positives.",
        "24 filters scan nine-sample windows across all input leads, moving two samples at a time. ReLU keeps positive responses.",
      ),
    ],
    [
      "MaxPool",
      "24 × 124",
      0,
      t(
        "Dans chaque canal, la valeur maximale de chaque groupe de quatre points résume la réponse locale.",
        "Within each channel, the maximum of each group of four points summarises the local response.",
      ),
    ],
    [
      "Conv1D + ReLU",
      "32 × 118",
      5408,
      t(
        "32 filtres combinent les 24 canaux sur 7 positions successives pour détecter des motifs plus complexes.",
        "32 filters combine all 24 channels across seven successive positions to detect more complex patterns.",
      ),
    ],
    [
      "AvgPool",
      "32 × 8",
      0,
      t(
        "Le pooling adaptatif calcule huit moyennes temporelles dans chacun des 32 canaux.",
        "Adaptive pooling computes eight temporal averages in each of the 32 channels.",
      ),
    ],
    [
      t("Aplatissement", "Flatten"),
      "256",
      0,
      t(
        "Les 32 canaux de 8 valeurs sont réorganisés en un vecteur de 256 caractéristiques.",
        "The 32 channels of eight values are rearranged into a vector of 256 features.",
      ),
    ],
    [
      t("Sortie dense", "Dense output"),
      "5",
      1285,
      t(
        "Les 256 caractéristiques sont reliées à chacun des cinq scores diagnostiques : NORM, MI, STTC, CD et HYP.",
        "Each of the 256 features connects to all five diagnostic scores: NORM, MI, STTC, CD and HYP.",
      ),
    ],
  ];
  el.className = "panel";
  el.innerHTML =
    '<div class="control-row"><div class="switch" aria-label="' +
    t("Entrée du réseau", "Network input") +
    '"><button data-leads="1">' +
    t("II seule", "II only") +
    '</button><button data-leads="12">' +
    t("12 dérivations", "12 leads") +
    '</button></div><span class="net-meta"></span></div><div class="graph-scroll" tabindex="0"></div><div class="layer-list" aria-label="' +
    t("Sélection de couche", "Layer selection") +
    '"></div><div class="detail" aria-live="polite"></div><p class="fine">' +
    t(
      "Chaque colonne représente une opération. Les points illustrent des groupes de canaux ; les traits indiquent le sens du calcul et non la valeur des poids appris.",
      "Each column represents an operation. Dots illustrate groups of channels; lines show the direction of computation. Line thickness does not encode learned weights.",
    ) +
    "</p>";
  const loc = window.Atlas.fr ? "fr-CA" : "en-CA",
    xs = [64, 187, 310, 433, 556, 679, 802];
  function draw() {
    const st = stages(),
      ys = st.map((_, i) => {
        const n = i === 0 && leads === 1 ? 1 : [3, 4, 3, 4, 3, 2, 5][i];
        return Array.from(
          { length: n },
          (_, j) => 113 + (j - (n - 1) / 2) * 17,
        );
      });
    let g =
      '<svg viewBox="0 0 866 212" role="group" aria-label="' +
      t(
        "Carte interactive des sept opérations",
        "Interactive map of seven operations",
      ) +
      '">';
    for (let i = 0; i < 6; i++)
      for (const y of ys[i])
        for (const z of ys[i + 1]) {
          if ((i === 2 || i === 4) && Math.abs(y - z) > 20) continue;
          g +=
            '<path d="M' +
            (xs[i] + 5) +
            " " +
            y +
            " C" +
            (xs[i] + 57) +
            " " +
            y +
            "," +
            (xs[i + 1] - 57) +
            " " +
            z +
            "," +
            (xs[i + 1] - 5) +
            " " +
            z +
            '" fill="none" stroke="' +
            (i === active || i + 1 === active ? "#adc988" : "#507366") +
            '" stroke-opacity="' +
            (i === active || i + 1 === active ? ".76" : ".48") +
            '" stroke-width="1.1"/>';
        }
    st.forEach((s, i) => {
      const sel = i === active;
      g +=
        '<g class="graph-node" role="button" tabindex="0" data-node="' +
        i +
        '" aria-label="' +
        s[0] +
        " " +
        s[1] +
        '" aria-pressed="' +
        sel +
        '"><rect x="' +
        (xs[i] - 48) +
        '" y="18" width="96" height="174" rx="9" fill="' +
        (sel ? "#668451" : "transparent") +
        '" fill-opacity=".21" stroke="' +
        (sel ? "#bed99a" : "transparent") +
        '"/><text x="' +
        xs[i] +
        '" y="45" text-anchor="middle" fill="' +
        (sel ? "#dbf79e" : "#d0e3cf") +
        '" font-family="sans-serif" font-size="12">' +
        s[0] +
        "</text>";
      ys[i].forEach(
        (y) =>
          (g +=
            '<circle cx="' +
            xs[i] +
            '" cy="' +
            y +
            '" r="' +
            (sel ? 5 : 4) +
            '" fill="' +
            (sel ? "#daf69d" : i === 6 ? "#efad8d" : "#a1c5ac") +
            '"/>'),
      );
      g +=
        '<text x="' +
        xs[i] +
        '" y="173" text-anchor="middle" fill="#d8e5d6" font-family="monospace" font-size="12">' +
        s[1] +
        "</text></g>";
    });
    el.querySelector(".graph-scroll").innerHTML = g + "</svg>";
    el.querySelector(".net-meta").textContent =
      st.reduce((s, x) => s + x[2], 0).toLocaleString(loc) +
      " " +
      t("paramètres entraînables", "trainable parameters");
    el.querySelector(".layer-list").innerHTML = st
      .map(
        (s, i) =>
          '<button type="button" data-node="' +
          i +
          '" aria-pressed="' +
          (i === active) +
          '">' +
          (i + 1) +
          " · " +
          s[0] +
          "</button>",
      )
      .join("");
    const curr = st[active];
    el.querySelector(".detail").innerHTML =
      "<h3>" +
      curr[0] +
      "</h3><code>" +
      t("Sortie", "Output") +
      " " +
      curr[1] +
      " · " +
      curr[2].toLocaleString(loc) +
      " " +
      t("paramètres", "parameters") +
      "</code><p>" +
      curr[3] +
      "</p>";
    el.querySelectorAll("[data-leads]").forEach((x) =>
      x.setAttribute("aria-pressed", String(+x.dataset.leads === leads)),
    );
  }
  function select(e) {
    const node = e.target.closest("[data-node]"),
      pick = e.target.closest("[data-leads]");
    if (pick) {
      leads = +pick.dataset.leads;
      draw();
    } else if (node) {
      active = +node.dataset.node;
      const zone = node.closest(".layer-list")
        ? ".layer-list"
        : ".graph-scroll";
      draw();
      el.querySelector(zone + ' [data-node="' + active + '"]').focus({
        preventScroll: true,
      });
    }
  }
  el.addEventListener("click", select);
  el.addEventListener("keydown", (e) => {
    if (e.target.matches("g[data-node]") && ["Enter", " "].includes(e.key)) {
      e.preventDefault();
      select(e);
    }
  });
  draw();
}
