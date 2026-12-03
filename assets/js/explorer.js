(() => {
  const { base, fr } = window.Atlas;
  const translate = (a, b) => (fr ? a : b);
  let dataset;
  const modules = {
    monitor: "signal",
    signal: "signal",
    network: "reseau",
    results: "resultats",
    learning: "resultats",
  };
  for (const el of document.querySelectorAll("[data-widget]")) {
    const type = el.dataset.widget;
    const data =
      type === "network"
        ? null
        : (dataset ??= fetch(new URL("donnees/atlas.json", base)).then((r) => {
            if (!r.ok) throw Error(r.status);
            return r.json();
          }));
    Promise.all([
      import(new URL("assets/js/" + modules[type] + ".js", base)),
      data,
    ])
      .then(([mod, d]) => mod[type](el, d, translate))
      .catch((err) => {
        console.error(err);
        el.innerHTML =
          '<p class="error">' +
          translate(
            "Impossible de charger cette visualisation. Rechargez la page.",
            "This visualisation could not load. Reload the page.",
          ) +
          "</p>";
      });
  }
})();
