# Shared by extract_controls.R, grade.R and grade_controls.R: start an app, open it in headless Chrome, and wait on it
library(chromote)
start_app <- function(dir, port, env, log = tempfile()) {
    bg <- processx::process$new(file.path(R.home("bin"), "Rscript.exe"), c("-e", sprintf("shiny::runApp(source('app.R')$value, port=%d, launch.browser=FALSE)", port)),
        wd = dir, stdout = log, stderr = "2>&1", env = c("current", env))
    for (i in 1:200) {
        up <- tryCatch({ close(url(sprintf("http://127.0.0.1:%d", port), "r")); TRUE }, error = function(e) FALSE, warning = function(w) FALSE)
        if (up || !bg$is_alive()) break
        Sys.sleep(.3)
    }
    for (i in 1:4) { # Chrome can time out when several start at once
        b <- tryCatch({ b <- ChromoteSession$new(width = 1500, height = 1400); b$Page$navigate(sprintf("http://127.0.0.1:%d", port)); b }, error = function(e) NULL)
        if (!is.null(b)) break
        try(default_chromote_object()$close(), silent = TRUE); set_default_chromote_object(Chromote$new()); Sys.sleep(2)
    }
    list(bg = bg, b = b, ev = function(x) b$Runtime$evaluate(x, returnByValue = TRUE)$result$value)
}
wait_plots <- function(ev, n = 2, tries = 160) { for (i in seq_len(tries)) { if (isTRUE(ev("document.querySelectorAll('.js-plotly-plot .main-svg').length") >= n)) break; Sys.sleep(.25) } }
wait_idle <- function(ev, quiet = .5, max = 25) {
    t0 <- Sys.time(); q0 <- NULL
    repeat {
        Sys.sleep(.1)
        busy <- !isTRUE(ev("!!(window.Shiny&&Shiny.shinyapp&&Shiny.shinyapp.isConnected()) && !document.documentElement.classList.contains('shiny-busy')"))
        if (busy) q0 <- NULL else if (is.null(q0)) q0 <- Sys.time() else if (difftime(Sys.time(), q0, units = "secs") > quiet) return(invisible())
        if (difftime(Sys.time(), t0, units = "secs") > max) return(invisible())
    }
}
# Open every tab once, so controls rendered on demand exist
open_tabs <- function(ev) {
    n <- ev("(window._tabs=[...document.querySelectorAll('a[data-toggle=tab],a[data-bs-toggle=tab],button[data-bs-toggle=tab]')]).length")
    for (i in seq_len(n) - 1L) { ev(sprintf("_tabs[%d].click();1", i)); Sys.sleep(.25) }
    wait_idle(ev)
}
