# Rscript grade_controls.R <app dir> <port> <shard> <n shards> <out.csv> [R_LIBS] [R_LIBS_USER]
# Changes each control of a running app and records whether it exists and whether its plot's data or layout change.
# A change only counts if the figure differs both from the one before it and from the one after it is undone, so a
# figure that settles differently after an earlier change is not credited to the next control.
source("common.R"); a <- commandArgs(TRUE); shard <- as.integer(a[3]); n <- as.integer(a[4])
env <- c(R_LIBS = a[6], if (length(a) > 6) c(R_LIBS_USER = a[7]))
x <- start_app(a[1], as.integer(a[2]), env); ev <- x$ev; wait_plots(ev); Sys.sleep(2); open_tabs(ev); wait_idle(ev, 1)
js <- function(v) jsonlite::toJSON(v, auto_unbox = TRUE, null = "null", digits = NA)
invisible(ev(r"---(
window._gd=function(p){return [...document.querySelectorAll('.js-plotly-plot')].filter(e=>e.id.indexOf(p+'-')==0)[0]};
window._fig=function(p){var g=_gd(p); if(!g) return ''; var drop={uid:1,uirevision:1,source:1,_:1,datarevision:1,key:1,set:1};
 var L=Object.assign({},g.layout); delete L.width; delete L.height; delete L.autosize;
 return JSON.stringify([g.data,L,g._context&&g._context.staticPlot],function(k,v){ if(drop[k]) return undefined; if(ArrayBuffer.isView(v)) return Array.from(v); if(v&&typeof v=='object'&&!Array.isArray(v)) return Object.keys(v).sort().reduce((o,q)=>{o[q]=v[q];return o},{}); return typeof v=='number'?+v.toPrecision(8):v })};
window._key=function(id){return Object.keys(Shiny.shinyapp.$inputValues).filter(k=>k.split(':')[0]==id)[0]};
window._val=function(id){var k=_key(id); return k?Shiny.shinyapp.$inputValues[k]:null};
window._put=function(id,v){Shiny.setInputValue(_key(id)||id, v)};
window._has=function(id){var e=document.getElementById(id); return !!e && _key(id)!==undefined};
window._opts=function(id){var e=document.getElementById(id); if(!e) return []; var o=e.virtualSelect?e.virtualSelect.options.map(o=>o.value):e.selectize?Object.keys(e.selectize.options):e.options?[...e.options].map(o=>o.value):[...e.querySelectorAll('input')].map(o=>o.value); return o.filter(v=>v)};1)---"))
tests <- jsonlite::fromJSON("tests.json", simplifyVector = FALSE)
pal <- function(id) isTRUE(ev(sprintf("_has('%s')", id)))
res <- list()
for (p in c("box", "line")) {
    T <- Filter(function(t) startsWith(t$id, paste0(p, "-")), tests)
    pre <- vapply(T, function(t) as.character(js(t$pre)), ""); T <- T[order(pre)]; pre <- sort(pre)
    grp <- split(seq_along(T), pre); keep <- unlist(lapply(seq_along(grp), function(g) if (length(grp) > 1 && length(grp[[g]]) < 12) { if (g %% n == shard) grp[[g]] } else grp[[g]][seq_along(grp[[g]]) %% n == shard]))
    fig <- function() ev(sprintf("_fig('%s')", p)); cur <- "{}"; undo <- list(); base <- fig(); prev <- NULL; seen <- list()
    close_group <- function() { # undo the last change, and drop any "change" that is really the undone figure
        put(prev); prev <<- NULL; wait_idle(ev, .8); Sys.sleep(.5); null <- fig()
        for (s in seen) if (s$fig %in% c(null, base)) res[[s$r]]$works <<- FALSE
        seen <<- list()
    }
    put <- function(l) if (length(l)) ev(sprintf("(function(){var o=%s; Object.keys(o).forEach(k=>_put(k,o[k]))})();1", js(l)))
    vals <- function(ids) setNames(lapply(ids, function(i) jsonlite::fromJSON(ev(sprintf("JSON.stringify([_val('%s')])", i)), simplifyVector = FALSE)[[1]]), ids)
    for (j in sort(keep)) {
        t <- T[[j]]
        if (pre[j] != cur) { # move to this group's starting state
            close_group(); put(undo); wait_idle(ev, .7); undo <- vals(names(t$pre)); put(t$pre); wait_idle(ev, 1); Sys.sleep(.5); base <- fig(); cur <- pre[j]
        }
        ids <- if (is.null(t$target)) t$id else t$target; set <- setNames(list(t$set), ids)
        if (t$kind == "palette") {
            if (pal(t$id)) { v <- vals(t$id)[[1]]; v[[1]]$value <- t$set; set <- setNames(list(v), t$id) } else { ids <- paste0(t$id, c(".Healthy", ".Disease")); set <- setNames(list(t$set), ids[1]) }
        }
        if (is.null(t$set)) set <- setNames(list(ev(sprintf("_opts('%s').filter(v=>/Healthy/.test(v))[0]||_opts('%s')[0]||null", t$id, t$id))), t$id)
        has <- all(vapply(ids, pal, TRUE)); works <- FALSE
        if (has) {
            before <- fig(); old <- vals(names(set)); put(c(prev, set)); wait_idle(ev); t0 <- Sys.time()
            repeat { now <- fig(); works <- now != base && (now != before || is.null(prev)); if (works || difftime(Sys.time(), t0, units = "secs") > 1.6) break; Sys.sleep(.1) }
            works <- nzchar(now) && now != base; prev <- old
        }
        res[[length(res) + 1]] <- data.frame(id = t$id, present = has, works = works)
        if (has) seen[[length(seen) + 1]] <- list(r = length(res), fig = now)
    }
    close_group(); put(undo); wait_idle(ev, 1)
    # Controls whose id contains "null" are set to the value they already have, to measure false positives
    # Second pass: anything that showed no change is tried again on its own, with longer waits
    for (r in seq_along(res)) if (startsWith(res[[r]]$id, paste0(p, "-")) && res[[r]]$present && !res[[r]]$works) {
        t <- Filter(function(t) t$id == res[[r]]$id, T)[[1]]; if (is.null(t$set) || t$kind == "palette") next
        at <- if (is.null(t$target)) t$id else t$target
        old <- vals(unique(c(names(t$pre), at))); put(t$pre); wait_idle(ev, 2); base <- fig(); put(setNames(list(t$set), at)); wait_idle(ev, 1.5); t0 <- Sys.time()
        while (identical(now <- fig(), base) && difftime(Sys.time(), t0, units = "secs") < 4) Sys.sleep(.25)
        put(if (at %in% names(t$pre)) t$pre[at] else old[at]); wait_idle(ev, 1.5); Sys.sleep(1); after <- fig()
        res[[r]]$works <- nzchar(now) && now != base && now != after; put(old); wait_idle(ev, 1)
    }
}
if (shard == 0) for (p in c("box", "line")) { # Auto Update, Update and Reset
    id <- function(k) paste0(p, "-", k); fig <- function() ev(sprintf("_fig('%s')", p)); base <- fig()
    put <- function(k, v) ev(sprintf("_put('%s',%s);1", id(k), js(v))); has <- vapply(id(c("auto.update", "update", "reset")), pal, TRUE)
    put("auto.update", FALSE); wait_idle(ev, 1); put("legend.text.size", 31); wait_idle(ev, 1); held <- identical(fig(), base)
    ev(sprintf("(function(){var e=document.getElementById('%s'); if(e) e.click()})();1", id("update"))); wait_idle(ev, 1); Sys.sleep(.5); drawn <- !identical(fig(), base)
    put("auto.update", TRUE); wait_idle(ev, 1)
    # type into the real widget, so Reset has something to return
    ev(sprintf("(function(){var e=document.getElementById('%s'); if(e){e.value='33'; $(e).trigger('input').trigger('change')}})();1", id("axis.title.font.size"))); wait_idle(ev, 1); w <- ev(sprintf("_val('%s')", id("axis.title.font.size")))
    ev(sprintf("(function(){var e=document.getElementById('%s'); if(e) e.click()})();1", id("reset"))); wait_idle(ev, 1); Sys.sleep(1); r <- ev(sprintf("_val('%s')", id("axis.title.font.size")))
    res[[length(res) + 1]] <- data.frame(id = id(c("auto.update", "update", "reset")), present = has, works = has & c(held, held && drawn, identical(as.numeric(w), 33) && identical(as.numeric(r), 18)))
}
write.csv(do.call(rbind, res), a[5], row.names = FALSE); invisible(x$b$close()); invisible(x$bg$kill())
