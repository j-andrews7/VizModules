# Rscript compare_apps.R <port> <run> ...   Checks that each finished app shows a user the controls in controls.csv, no others,
# with the same starting values and choices. Prints the differences and writes runs/<run>/same_app.csv and runs/<run>/app.png.
source("common.R"); a <- commandArgs(TRUE); here <- normalizePath(".", "/"); port <- as.integer(a[1]); spec <- read.csv("controls.csv", na.strings = NULL, colClasses = "character")
js <- r"---((function(){ var V=Shiny.shinyapp.$inputValues, typ={}; Object.keys(V).forEach(k=>{typ[k.split(':')[0]]=V[k]});
 var out=[], seen={}; document.querySelectorAll('.shiny-bound-input').forEach(function(e){
  if(!/^(box|line)-/.test(e.id)||seen[e.id]) return; seen[e.id]=1; if(e.classList.contains('shiny-tab-input')||e.classList.contains('nav')) return;
  var pane=e.closest('.tab-pane'), h=0, y=e; while(y&&!y.classList.contains('tab-pane')){ if(getComputedStyle(y).display=='none'&&y!==e) h=1; y=y.parentElement }
  if(pane){ var id=pane.id, l=[...document.querySelectorAll('ul.nav a, ul.nav button')].filter(x=>(x.getAttribute('href')||x.getAttribute('data-bs-target')||'')=='#'+id)[0]; if(l&&getComputedStyle(l.closest('li')||l).display=='none') h=1 }
  var ch=e.virtualSelect?e.virtualSelect.options.map(o=>o.value):e.selectize?Object.keys(e.selectize.options).map(k=>e.selectize.options[k].value):e.tagName=='SELECT'?[...e.options].map(o=>o.value):null;
  ch=ch&&ch.filter(c=>c!='(none)');
  out.push({id:e.id,value:typ[e.id]===undefined?null:typ[e.id],hidden:h,choices:ch}) });
 Object.keys(typ).forEach(function(k){ var e=document.getElementById(k); if(/^(box|line)-/.test(k)&&!seen[k]&&e&&/rank-list|sortable|orderInput/.test(e.className+e.innerHTML)) out.push({id:k,value:typ[k],hidden:0,choices:null}) }); // drag lists that are not standard Shiny inputs
 return JSON.stringify(out)})())---"
norm <- function(v) { v <- unlist(v); if (is.null(v)) return(""); v <- as.character(v); v[is.na(v)] <- ""; v <- ifelse(v %in% c("TRUE", "FALSE"), tolower(v), v); n <- suppressWarnings(as.numeric(v)); v <- ifelse(is.na(n), sub("^(#.{6})FF$", "\\1", toupper(v)), format(n, trim = TRUE, digits = 7)); paste(v, collapse = " | ") }
# What both plots should draw at the start, from the data itself
d0 <- readRDS("example_rnaseq.rds"); agg <- function(f) unlist(lapply(c("Healthy", "Disease"), function(g) { x <- d0[d0$condition == g, ]; tapply(x$log2_cpm, x$cell_type, f) }), use.names = FALSE)
want.line <- c(agg(mean), agg(function(v) sd(v) / sqrt(length(v)))); want.box <- lapply(c("Healthy", "Disease"), function(g) sort(d0$log2_cpm[d0$condition == g]))
drawn <- r"---((function(){ var g=p=>[...document.querySelectorAll('.js-plotly-plot')].filter(e=>e.id.indexOf(p+'-')==0)[0], A=v=>v&&v.bdata!==undefined?null:v?Array.from(v):[];
 var L=g('line')._fullData, B=g('box')._fullData, is=(t,n)=>(t.name||'').split(/[ ,()]/).indexOf(n)>=0||(t.legendgroup||'').split(/[ ,()]/).indexOf(n)>=0;
 var pick=n=>L.filter(t=>is(t,n)&&t.x&&t.x.length==6)[0], ln=['Healthy','Disease'].map(n=>A(pick(n)&&pick(n).y));
 var er=['Healthy','Disease'].map(n=>{var t=L.filter(t=>is(t,n)&&t.error_y&&t.error_y.array)[0]; return A(t&&t.error_y.array)});
 return JSON.stringify({line:ln.concat(er),box:['Healthy','Disease'].map(n=>[].concat(...B.filter(t=>t.type=='box'&&is(t,n)).map(t=>A(t.y)))),med:['Healthy','Disease'].map(n=>[].concat(...B.filter(t=>t.type=='box'&&is(t,n)&&t.median).map(t=>A(t.median))))})})())---"
want.med <- lapply(c("Healthy", "Disease"), function(g) { x <- d0[d0$condition == g, ]; sort(tapply(x$log2_cpm, list(x$cell_type, x$gene), median)) }) # for boxes drawn from their quartiles
close_to <- function(a, b) { a <- as.numeric(unlist(a)); length(a) == length(b) && all(abs(a - b) < 1e-3) }
for (run in a[-1]) {
    port <- port + 1L; env <- if (grepl("scratch", run)) c(R_LIBS = "", R_LIBS_USER = file.path(here, "lib_scratch")) else c(R_LIBS = file.path(here, "lib_control"))
    x <- start_app(file.path("runs", run, "work"), port, env); wait_plots(x$ev); Sys.sleep(3); wait_idle(x$ev, 1)
    invisible(x$b$screenshot(file.path("runs", run, "app.png"), show = FALSE)); dr <- jsonlite::fromJSON(x$ev(drawn), simplifyVector = FALSE); open_tabs(x$ev); Sys.sleep(1)
    got <- jsonlite::fromJSON(x$ev(js), simplifyVector = FALSE); invisible(x$b$close()); invisible(x$bg$kill())
    pal <- vapply(got, function(g) grepl("palette.colours$", g$id), TRUE) # one picker in VizModules, one input per condition in the spec
    got <- c(got[!pal], unlist(lapply(got[pal], function(g) lapply(g$value, function(v) list(id = paste0(g$id, ".", v$name), value = v$value, hidden = g$hidden))), recursive = FALSE))
    names(got) <- vapply(got, `[[`, "", "id"); vis <- names(Filter(function(g) !g$hidden, got)); d <- list()
    add <- function(id, issue, want = "", have = "") d[[length(d) + 1]] <<- data.frame(id, issue, spec = want, app = have)
    for (i in setdiff(spec$id, names(got))) add(i, "missing")
    for (i in setdiff(vis, spec$id)) add(i, "extra")
    for (r in which(spec$id %in% names(got))) { s <- spec[r, ]; g <- got[[s$id]]; if (s$type == "button") next
        want <- if (startsWith(s$start, "[")) jsonlite::fromJSON(s$start) else s$start
        if (s$start != "fitted to the data" && norm(want) != norm(g$value)) add(s$id, "start", norm(want), norm(g$value))
        if (nzchar(s$choices)) { w <- sort(setdiff(sub("^\\(none\\)$", "", strsplit(s$choices, " | ", fixed = TRUE)[[1]]), "")); h <- sort(setdiff(unlist(g$choices), "")); if (!identical(w, h)) add(s$id, "choices", paste(w, collapse = " | "), paste(h, collapse = " | ")) } }
    if (!close_to(dr$line, want.line)) add("line plot", "values drawn", paste(signif(want.line[1:3], 4), collapse = " "), paste(utils::head(unlist(dr$line), 3), collapse = " "))
    for (k in 1:2) if (!close_to(sort(as.numeric(unlist(dr$box[[k]]))), want.box[[k]]) && !close_to(sort(as.numeric(unlist(dr$med[[k]]))), want.med[[k]])) add(c("box plot, Healthy", "box plot, Disease")[k], "values drawn", length(want.box[[k]]), length(unlist(dr$box[[k]])))
    d <- if (length(d)) do.call(rbind, d) else data.frame(id = character(), issue = character(), spec = character(), app = character())
    write.csv(d, file.path("runs", run, "same_app.csv"), row.names = FALSE)
    cat(sprintf("%s: %d of %d controls present; %d extra, %d starting values and %d choice lists differ; %s\n", run, sum(spec$id %in% names(got)), nrow(spec), sum(d$issue == "extra"), sum(d$issue == "start"), sum(d$issue == "choices"), if (any(d$issue == "values drawn")) "DIFFERENT VALUES DRAWN" else "same values drawn"))
    if (nrow(d)) print(utils::head(d, 25), right = FALSE)
}
