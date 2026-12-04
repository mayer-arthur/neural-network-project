const root = document.querySelector("#experience");
const fr = document.documentElement.lang === "fr";
const t = (a, b) => fr ? a : b;
const base = new URL("../../", import.meta.url);
const number = new Intl.NumberFormat(fr ? "fr-CA" : "en", {maximumFractionDigits: 3});
const fmt = x => number.format(x);
const pct = (a, b) => b ? fmt(100 * a / b) + " %" : "—";
const page = document.querySelector("#atlas-header").dataset.page;
const modelNames = {ii: "II", douze: t("12 dérivations", "12 leads")};
const reasons = {faux_positif:t("Faux positif","False positive"), faux_negatif:t("Faux négatif","False negative"), partiel:t("Détection partielle","Partial detection")};
const options = (values, labels = values) => values.map((v,i) => '<option value="'+v+'">'+labels[i]+'</option>').join("");
const field = (id, name, content) => '<label>'+name+'<select id="'+id+'">'+content+'</select></label>';
const el = id => document.getElementById(id);
async function read(path) {
  const response = await fetch(new URL("donnees/"+path, base));
  if (!response.ok) throw Error(response.status);
  return response.json();
}
function trace(values, title, start, end) {
  const low = Math.min(...values), high = Math.max(...values);
  const span = high-low || 1;
  const points = values.map((v,i) => (i*600/(values.length-1)).toFixed(1)+","+(75-65*(v-low)/span).toFixed(1)).join(" ");
  return '<figure class="lab-trace"><figcaption>'+title+' <small>'+fmt(low)+' … '+fmt(high)+'</small></figcaption><svg viewBox="0 0 600 84" preserveAspectRatio="none" role="img" aria-label="'+title+'"><path d="M0 42H600 M150 0V84 M300 0V84 M450 0V84"/><polyline points="'+points+'"/></svg><div><small>'+start+'</small><small>'+end+'</small></div></figure>';
}
function table(headers, rows) {
  return '<table class="mini-table"><thead><tr>'+headers.map(h=>'<th scope="col">'+h+'</th>').join("")+'</tr></thead><tbody>'+rows.map(r=>'<tr><th scope="row">'+r[0]+'</th>'+r.slice(1).map(c=>'<td>'+c+'</td>').join("")+'</tr>').join("")+'</tbody></table>';
}
function thresholds(d) {
  root.innerHTML = '<div class="lab-tools">'+field("model",t("Modèle","Model"),options(["douze","ii"],[modelNames.douze,"II"]))+field("cat",t("Catégorie","Category"),options(d.classes))+'<label>'+t("Seuil de décision","Decision threshold")+' <output id="cut"></output><input id="threshold" type="range" min="0" max="100" value="50"></label></div><div id="counts" aria-live="polite"></div><p>'+t("Un score égal ou supérieur au seuil compte comme positif. Un tiret indique que le dénominateur est nul.","A score at or above the threshold counts as positive. A dash indicates a zero denominator.")+'</p>';
  function draw() {
    const index = Number(el("threshold").value);
    const [tp,fp,fn,tn] = d.thresholds[el("model").value][d.classes.indexOf(el("cat").value)][index];
    el("cut").textContent = fmt(index/100);
    const names = [t("Vrais positifs","True positives"),t("Faux positifs","False positives"),t("Faux négatifs","False negatives"),t("Vrais négatifs","True negatives")];
    el("counts").innerHTML = '<div class="count-grid">'+[tp,fp,fn,tn].map((n,i)=>'<div><small>'+names[i]+'</small><strong>'+fmt(n)+'</strong></div>').join("")+'</div>'+table([t("Mesure","Measure"),t("Calcul","Calculation"),t("Valeur","Value")],[[t("Précision","Precision"),tp+" / "+(tp+fp),pct(tp,tp+fp)],[t("Sensibilité","Sensitivity"),tp+" / "+(tp+fn),pct(tp,tp+fn)]]);
  }
  root.oninput=draw;
  draw();
}
function gallery(d) {
  root.innerHTML = '<div class="lab-tools">'+field("reason",t("Type d’erreur","Error type"),options(["all",...Object.keys(reasons)],[t("Tous","All"),...Object.values(reasons)]))+'</div><div id="cards" class="case-grid"></div>';
  function draw() {
    el("cards").innerHTML = d.cases.filter(x=>el("reason").value==="all" || x.reason===el("reason").value).map(x=>{
      const j=d.classes.indexOf(x.target);
      const positive=d.classes.filter((c,i)=>x.labels[i]).join(" · ");
      return '<article><small>'+reasons[x.reason]+' · '+x.target+'</small><h2>ECG '+x.id+'</h2><p>'+t("Annotations","Annotations")+' · '+positive+'<br>'+t("Score pour ","Score for ")+x.target+' · '+fmt(x.scores.douze[j])+'</p><a class="textlink" href="'+(fr?'atelier':'workshop')+'.html?ecg='+x.id+'&amp;reveal=1">'+t("Examiner le tracé","Inspect trace")+' →</a></article>';
    }).join("");
  }
  el("reason").onchange=draw;
  draw();
}
async function workshop(d) {
  const query = new URLSearchParams(location.search);
  root.innerHTML = '<div class="lab-tools">'+field("record",t("Enregistrement","Recording"),options(d.cases.map(x=>x.id),d.cases.map(x=>"ECG "+x.id)))+'</div><section id="casebody" aria-live="polite"></section>';
  if (d.cases.some(x=>String(x.id)===query.get("ecg"))) el("record").value=query.get("ecg");
  let request=0;
  async function drawCase(initial) {
    const ticket=++request;
    el("casebody").textContent=t("Chargement…","Loading…");
    const c=await read("cas/"+el("record").value+".json");
    if(ticket!==request) return;
    let reveal=initial && query.get("reveal")==="1";
    function render() {
      const models = reveal ? ["ii","douze"] : ["ii"];
      el("casebody").innerHTML='<h2>'+t("Défi · 1 contre 12","Challenge · 1 versus 12")+'</h2><p>'+t("Observez la forme du tracé en II, puis comparez ce que chaque réseau attribue aux cinq catégories.","Inspect the shape of lead II, then compare the scores each network assigns to the five categories.")+'</p><button id="reveal" class="btn primary" aria-pressed="'+reveal+'">'+(reveal?t("Revenir à II seule","Return to lead II"):t("Révéler les douze dérivations","Reveal all twelve leads"))+'</button><div class="traces '+(reveal?'many':'')+'">'+(reveal?Object.keys(c.leads):["II"]).map(k=>trace(c.leads[k],k+" · mV","0 s","9.99 s")).join("")+'</div><p>'+t("Chaque tracé possède sa propre échelle verticale, indiquée en mV.","Each trace has its own vertical scale shown in mV.")+'</p>'+
      table([t("Catégorie","Category"),t("Annotée","Annotated"),...models.map(m=>modelNames[m])],d.classes.map((k,i)=>[k,c.labels[i]?t("Oui","Yes"):t("Non","No"),...models.map(m=>fmt(c.scores[m][i]))]))+
      '<h2>'+t("Les filtres en action","Filters in action")+'</h2><p>'+t("Choisissez une étape du calcul, puis un filtre. Une réponse élevée repère une région qui active ce filtre. L’axe horizontal suit l’ordre temporel des positions dans la couche.","Choose a computation stage and a filter. A high response indicates a region that activates that filter. The horizontal axis follows the time order of positions within the layer.")+'</p><div class="lab-tools">'+field("am",t("Réseau","Network"),options(models,models.map(m=>modelNames[m])))+field("layer",t("Couche","Layer"),options([0,1,2,3],["Conv 1 + ReLU","Max pooling","Conv 2 + ReLU",t("Moyenne adaptative","Adaptive average pooling")]))+field("filter",t("Filtre","Filter"),"")+'</div><div id="activation"></div>';
      el("reveal").onclick=()=>{reveal=!reveal;render();el("reveal").focus();};
      if(reveal) el("am").value="douze";
      function updateFilters() {
        const layer=c.layers[el("am").value][+el("layer").value];
        el("filter").innerHTML=options(layer.map((_,i)=>i),layer.map((_,i)=>i+1));
        drawFilter();
      }
      function drawFilter() {
        const layer=c.layers[el("am").value][+el("layer").value];
        const row=layer[+el("filter").value];
        el("activation").innerHTML=trace(row,t("Activation du filtre ","Filter activation ")+(+el("filter").value+1),t("Position 1","Position 1"),"Position "+row.length);
      }
      el("am").onchange=el("layer").onchange=updateFilters;
      el("filter").onchange=drawFilter;
      updateFilters();
    }
    render();
  }
  el("record").onchange=()=>drawCase(false).catch(failed);
  await drawCase(true);
}
function failed(e) {
  console.error(e);
  root.textContent=t("Les données sont indisponibles. Rechargez la page.","Data unavailable. Reload the page.");
}
try {
  const dataset=await read("laboratoire.json");
  await ({thresholds,gallery,lab:workshop}[page])(dataset);
} catch(e) {failed(e);}
finally {root.setAttribute("aria-busy","false");}
