const range = (n) => Array.from({ length: n }, (_, i) => i);
const line = (x1, y1, x2, y2, col, w = 1) =>
  '<line x1="' +
  x1 +
  '" y1="' +
  y1 +
  '" x2="' +
  x2 +
  '" y2="' +
  y2 +
  '" stroke="' +
  col +
  '" stroke-width="' +
  w +
  '"/>';
const txt = (x, y, s, c, size = 11) =>
  '<text x="' +
  x +
  '" y="' +
  y +
  '" fill="' +
  c +
  '" font-family="monospace" font-size="' +
  size +
  '">' +
  s +
  "</text>";
function graph(d, leads, start, seconds, dark, t) {
  const W = 640,
    H = dark ? 308 : 275,
    left = 48,
    right = 17,
    top = 15,
    bottom = 32,
    width = W - left - right,
    hh = H - top - bottom;
  const cols = dark
    ? ["#d5f79a", "#a5e4bd", "#f3a381"]
    : ["#205e55", "#b9492d"];
  const grid = dark ? "#39594c" : "#ced8c8",
    minor = dark ? "#2b4d40" : "#dfe5d8",
    ink = dark ? "#c5d8c4" : "#38584b";
  let svg =
    '<svg class="scope-svg" viewBox="0 0 ' +
    W +
    " " +
    H +
    '" role="img" aria-label="' +
    t("Tracé ECG, dérivations ", "ECG trace, leads ") +
    leads.join(", ") +
    '">';
  for (let i = 0; i <= seconds * 10; i++) {
    const x = left + (i * width) / (seconds * 10);
    svg += line(
      x,
      top,
      x,
      H - bottom,
      i % 5 === 0 ? grid : minor,
      i % 5 === 0 ? 1 : 0.55,
    );
  }
  for (let i = 0; i <= 24; i++) {
    const y = top + (i * hh) / 24;
    svg += line(
      left,
      y,
      W - right,
      y,
      i % 4 === 0 ? grid : minor,
      i % 4 === 0 ? 0.9 : 0.5,
    );
  }
  const a = Math.round(start * d.hz),
    n = seconds * d.hz,
    traces = leads.map((l) => d.leads[l].slice(a, a + n));
  const max = Math.max(0.5, ...traces.flat().map(Math.abs));
  const half = (hh / leads.length) * 0.45,
    scale = half / max;
  traces.forEach((values, j) => {
    const mid = top + (hh / leads.length) * (j + 0.5);
    svg += txt(5, mid + 4, leads[j], cols[j], 14);
    const path = values
      .map(
        (v, i) =>
          (i ? "L" : "M") +
          (left + (i * width) / n).toFixed(2) +
          "," +
          (mid - v * scale).toFixed(2),
      )
      .join(" ");
    svg +=
      '<path d="' +
      path +
      '" stroke="' +
      cols[j] +
      '" fill="none" stroke-width="1.85" stroke-linejoin="round"/>';
    if (!dark) {
      const xx = left + 5;
      svg +=
        line(xx, mid, xx, mid - 0.25 * scale, ink, 1.4) +
        line(xx, mid - 0.25 * scale, xx + 4, mid - 0.25 * scale, ink);
    }
  });
  for (let i = 0; i <= seconds; i++)
    svg += txt(
      left + (i * width) / seconds - (i === seconds ? 18 : 0),
      H - 8,
      String(start + i) + " s",
      ink,
    );
  return svg + "</svg>";
}
export function monitor(el, d, t) {
  let start = 0;
  el.className = "monitor";
  el.innerHTML =
    '<div class="scope-head"><strong>' +
    t("Moniteur ECG", "ECG monitor") +
    '</strong><small>ECG 00001</small></div><div class="scope-wrap"></div><div class="scope-foot"><span>PTB-XL &nbsp;/&nbsp; 100 Hz</span><div class="scope-ops"><span class="readout"></span><button type="button" aria-label="' +
    t("Afficher la fenêtre suivante", "Show next time window") +
    '">→</button></div></div>';
  function show() {
    el.querySelector(".scope-wrap").innerHTML = graph(
      d,
      ["I", "II", "V1"],
      start,
      3,
      true,
      t,
    );
    el.querySelector(".readout").textContent = start + "–" + (start + 3) + " s";
  }
  el.querySelector("button").onclick = () => {
    start = (start + 3) % 9;
    show();
  };
  show();
}
export function signal(el, d, t) {
  const options = Object.keys(d.leads)
    .map((k) => "<option>" + k + "</option>")
    .join("");
  el.className = "panel";
  el.innerHTML =
    '<div class="control-row"><div class="controls-pair"><label>' +
    t("Dérivation A", "Lead A") +
    ' <select id="lead-a">' +
    options +
    "</select></label><label>" +
    t("Dérivation B", "Lead B") +
    ' <select id="lead-b">' +
    options +
    '</select></label></div><span class="net-meta">ECG 00001 · 100 Hz</span></div><div class="signal-canvas"></div><div class="range-row"><label for="shift">' +
    t("Début de la fenêtre", "Window start") +
    '</label><input id="shift" type="range" min="0" max="7" step="1" value="0"><output for="shift"></output></div><p class="chartcap"></p>';
  const a = el.querySelector("#lead-a"),
    b = el.querySelector("#lead-b"),
    slider = el.querySelector("input");
  a.value = "II";
  b.value = "V1";
  function show() {
    const start = Number(slider.value);
    el.querySelector(".signal-canvas").innerHTML = graph(
      d,
      [a.value, b.value],
      start,
      3,
      false,
      t,
    );
    el.querySelector("output").textContent = start + "–" + (start + 3) + " s";
    el.querySelector(".chartcap").textContent = t(
      "Repère vertical au début de chaque courbe : 0,25 mV. Même échelle pour les deux dérivations.",
      "Vertical scale marker at the start of each trace: 0.25 mV. Both leads use the same scale.",
    );
  }
  [a, b, slider].forEach((x) => x.addEventListener("input", show));
  show();
}
