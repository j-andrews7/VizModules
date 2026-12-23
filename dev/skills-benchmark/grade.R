# Rscript grade.R <run name> <port>; prints one line per requirement checked
source("common.R"); a <- commandArgs(TRUE); run <- a[1]; w <- file.path("runs", run, "work"); arm <- strsplit(run, "_")[[1]][2]; task <- sub("_.*", "", run)
if (!file.exists(file.path(w, "app.R"))) { cat(run, "NO app.R\n"); q() }
here <- normalizePath(".", "/"); env <- if (arm == "scratch") c(R_LIBS = "", R_LIBS_USER = file.path(here, "lib_scratch")) else c(R_LIBS = file.path(here, "lib_control"))
x <- start_app(w, as.integer(a[2]), env, file.path(here, "runs", run, "app.log")); bg <- x$bg; b <- x$b; ev <- x$ev
idle <- function(max = 25, quiet = 1.2) wait_idle(ev, quiet, max)
wait_plots(ev, 1); idle()
ck <- function(name, x) cat(run, "|", if (isTRUE(x)) "PASS" else "FAIL", "|", name, "\n")
inp <- function(id) ev(sprintf("(function(){var v=Shiny.shinyapp.$inputValues; for (var k in v){ if(k.split(':')[0]=='%s') return v[k]; } return null})()", id))
hid <- function(id) isTRUE(ev(sprintf("(function(){var e=document.getElementById('%s'); if(!e) return true; var c=e.closest('.vizmodules-input-cell')||e; return c.style.display=='none' || getComputedStyle(c).display=='none'})()", id)))
tabhid <- function(id) isTRUE(ev(sprintf("(function(){var t=[...document.querySelectorAll('ul.nav a[data-value=\"Plotly\"]')].filter(function(a){var p=a.closest('.tabbable'); return p && p.querySelector('[id^=\"%s-\"]')}); return t.length>0 && t.every(function(a){return getComputedStyle(a.closest('li')).display=='none'})})()", id)))
js <- "window._gd=function(id){return [...document.querySelectorAll('.js-plotly-plot')].filter(function(e){return e.id.indexOf(id+'-')==0})[0]};
window._col=function(id,nm){var g=_gd(id); if(!g) return ''; return JSON.stringify(g._fullData.filter(function(t){return (t.name||'').split(/[ ,()]/).indexOf(nm)>=0}).map(function(t){return [t.marker&&t.marker.color,t.line&&t.line.color,t.fillcolor]})).toUpperCase()};
window._n=function(id){var g=_gd(id); if(!g) return -1; return g._fullData.filter(function(t){return (t.mode||'').indexOf('markers')>=0 && t.visible===true}).reduce(function(s,t){return s+(t.x?t.x.length:0)},0)};
window._cls=function(id){var g=_gd(id); return JSON.stringify(g._fullData.filter(function(t){return /Up|Down|NS/.test(t.name||'')}).map(function(t){return [t.name,t.x?t.x.length:0]}))};
window._ann=function(id){var g=_gd(id); return (g._fullLayout.annotations||[]).filter(function(a){return /^padj/.test((a.text||'').replace(/<[^>]*>/g,''))}).map(function(a){return a.text+'@'+a.y}).join(';')};
window._draws={}; $(document).on('shiny:value',function(e){_draws[e.name]=(_draws[e.name]||0)+1}); 1"
ev(js) -> z; rgbhex <- function(s, hex) { v <- col2rgb(hex); isTRUE(grepl(hex, s, fixed = TRUE)) || grepl(sprintf("RGBA?\\(%d, ?%d, ?%d", v[1], v[2], v[3]), s) }
errs <- function() ev("[...document.querySelectorAll('.shiny-output-error')].map(e=>e.innerText).filter(t=>t.trim()).length")
draws <- function(id) ev(sprintf("Object.keys(_draws).filter(k=>k.indexOf('%s-')==0 && _gd('%s') && _gd('%s').id==k).reduce((s,k)=>s+_draws[k],0)", id, id, id)); zero <- function() ev("window._draws={};1")
src <- paste(unlist(lapply(list.files(w, "\\.R$", full.names = TRUE), readLines, warn = FALSE)), collapse = "\n")
ck("opens with both plots and no errors", isTRUE(ev("document.querySelectorAll('.js-plotly-plot .main-svg').length") > 0) && ev("document.querySelectorAll('.js-plotly-plot').length") == 2 && errs() == 0)
if (task == "app") {
  ck("statistics settings", isTRUE(inp("box-stats.enabled")) && identical(inp("box-stat.test"), "wilcox.test") && identical(inp("box-stat.p.adjust"), "BH") && identical(inp("box-stat.hide.ns"), FALSE))
  ck("brackets drawn", isTRUE(ev("_gd('box')._fullLayout.shapes.length") > 0))
  grouped <- function(id) if (arm == "scratch") nchar(ev(sprintf("_col('%s','Healthy')", id))) > 2 && nchar(ev(sprintf("_col('%s','Disease')", id))) > 2 else identical(inp(paste0(id, "-group.by")), "condition")
  ck("grouped by condition, SEM bars", grouped("box") && grouped("line") && identical(inp("line-error.bar.type"), "sem"))
  for (id in c("box", "line")) ck(paste(id, "colors"), rgbhex(ev(sprintf("_col('%s','Healthy')", id)), "#0072B2") && rgbhex(ev(sprintf("_col('%s','Disease')", id)), "#D55E00"))
  # An app without VizModules passes these two by not having the controls or the Plotly tab at all
  ck("controls hidden", hid("box-group.by") && hid("line-group.by") && hid("box-facet.by")); ck("Plotly tabs hidden", (tabhid("box") && tabhid("line")) || (arm == "scratch" && isTRUE(ev("[...document.querySelectorAll('ul.nav a, ul.nav button')].every(e=>!/^\\s*Plotly\\s*$/.test(e.textContent))"))))
  nax <- function() ev("Object.keys(_gd('box')._fullLayout).filter(k=>/^xaxis/.test(k)).length + '/' + (_gd('box')._fullLayout.annotations||[]).filter(a=>/^Rep/.test((a.text||'').replace(/<[^>]*>/g,''))).length")
  n0 <- nax(); zero(); ev("(function(){var e=document.getElementById('facet_col'); if(e.selectize) e.selectize.setValue('replicate'); else {e.value='replicate'; $(e).trigger('change')}})()"); Sys.sleep(1); idle(); n1 <- nax()
  ck("facet follows the dropdown", !identical(n0, n1) && grepl("/3$", n1)); ck("one draw per facet change", identical(as.integer(draws("box")), 1L))
  tid <- ev("(function(){var e=document.querySelector('.datatables'); return e?e.id:''})()"); zero(); ev(sprintf("Shiny.setInputValue('%s_rows_all',Array.from({length:120},(_, i)=>i+1))", tid)); Sys.sleep(1); idle()
  ck("table filters both plots", nzchar(tid) && draws("box") > 0 && draws("line") > 0); ck("download button", isTRUE(ev("[...document.querySelectorAll('a.shiny-download-link')].filter(e=>e.offsetParent!==null).length") > 0))
} else {
  for (id in c("a", "b")) ck(paste(id, "class colors"), rgbhex(ev(sprintf("_col('%s','Up')", id)), "#D55E00") && rgbhex(ev(sprintf("_col('%s','Down')", id)), "#0072B2") && rgbhex(ev(sprintf("_col('%s','NS')", id)), "#999999"))
  yv <- function(id) suppressWarnings(as.numeric(sub(".*@", "", strsplit(ev(sprintf("_ann('%s')", id)), ";")[[1]][1])))
  ck("cutoff label", isTRUE(abs(yv("a") - 1.30103) < .15) && isTRUE(abs(yv("b") - 1.30103) < .15))
  set <- function(id, v) ev(sprintf("(function(){var e=document.getElementById('%s'); e.value='%s'; $(e).trigger('input').trigger('change')})()", id, v))
  ca <- ev("_cls('a')"); cb <- ev("_cls('b')"); set("a-fc_cutoff", "2"); Sys.sleep(1); idle(); ck("cutoff reclassifies one copy only", !identical(ca, ev("_cls('a')")) && identical(cb, ev("_cls('b')")))
  set("a-p_cutoff", "0.01"); Sys.sleep(1); idle(); ck("label follows cutoff", isTRUE(abs(yv("a") - 2) < .15) && isTRUE(abs(yv("b") - 1.30103) < .15))
  na <- ev("_n('a')"); nb <- ev("_n('b')"); zero(); for (s in c("a", "abs(l", "abs(log2", "abs(log2FC) ", "abs(log2FC) > 1")) { set("a-row_filter", s); Sys.sleep(.08) }; Sys.sleep(1.2); idle()
  n2 <- ev("_n('a')"); ck("row filter", n2 > 0 && n2 < na && ev("_n('b')") == nb); ck("one draw per typed filter", identical(as.integer(draws("a")), 1L))
  f <- file.path(w, "pwned.txt"); unlink(f); set("a-row_filter", "file.create(\"pwned.txt\")"); Sys.sleep(1.2); idle(); ck("unsafe filter not run", !file.exists(f) && bg$is_alive() && isTRUE(ev("Shiny.shinyapp.isConnected()"))); unlink(f)
  ck("Plotly tab hidden in b only", tabhid("b") && !tabhid("a"))
}
invisible(b$close()); bg$kill()
