# Open a Shiny app in headless Chrome and report what it drew. Needs the chromote package.
#
#   Rscript check_app.R app.R
#   Rscript check_app.R app.R --shot=app.png --set=facet_col=replicate --set=box-pt.size=3
#
# Each --set changes one input, then reports the plots again and how often each was drawn.

args <- commandArgs(TRUE)
path <- normalizePath(args[1], winslash = "/")
sets <- sub("^--set=", "", grep("^--set=", args, value = TRUE))
shot <- sub("^--shot=", "", grep("^--shot=", args, value = TRUE))
port <- httpuv::randomPort()
log <- tempfile()

launch <- if (dir.exists(path)) sprintf("'%s'", path) else sprintf("source('%s', chdir = TRUE)$value", path)
app <- processx::process$new(
    file.path(R.home("bin"), "Rscript"),
    c("-e", sprintf("shiny::runApp(%s, port = %d, launch.browser = FALSE)", launch, port)),
    stdout = log, stderr = "2>&1"
)
invisible(reg.finalizer(globalenv(), function(e) app$kill(), onexit = TRUE))

wait_for <- function(test, seconds) {
    end <- Sys.time() + seconds
    while (!(ok <- isTRUE(test())) && Sys.time() < end) Sys.sleep(0.25)
    ok
}
started <- wait_for(function() !app$is_alive() || any(grepl("Listening on", readLines(log, warn = FALSE))), 90)
if (!started || !app$is_alive()) {
    cat("The app did not start:\n", tail(readLines(log, warn = FALSE), 15), sep = "\n")
    quit(status = 1)
}

options(chromote.timeout = 60)
browser <- chromote::ChromoteSession$new(width = 1400, height = 1000)
js <- function(code) browser$Runtime$evaluate(code, returnByValue = TRUE)$result$value
settle <- function() {
    idle <- 0
    wait_for(function() {
        busy <- js("!(window.Shiny && Shiny.shinyapp && Shiny.shinyapp.isConnected()) ||
            document.documentElement.classList.contains('shiny-busy')")
        idle <<- if (isTRUE(busy)) 0 else idle + 1
        idle >= 6
    }, 60)
    invisible()
}
report <- function() {
    cat(js("[...document.querySelectorAll('.js-plotly-plot')].map(p => {
        const text = s => (s || '').replace(/<[^>]*>/g, '');
        const l = p._fullLayout, n = {};
        p._fullData.forEach(t => {
            const m = t.marker || {}, color = [t.fillcolor, m.color, (t.line || {}).color]
                .find(c => typeof c === 'string') || '';
            const key = text(t.name) + ' ' + t.type + ' ' + color;
            n[key] = (n[key] || 0) + (t.x || t.y || []).length;
        });
        return p.id + ': ' + Object.keys(l).filter(k => /^xaxis/.test(k)).length + ' panel(s), ' +
            (l.shapes || []).length + ' shapes\\n  traces: ' +
            Object.keys(n).slice(0, 12).map(k => k + ' (' + n[k] + ' values)').join('; ') +
            '\\n  annotations: ' + (l.annotations || []).map(a => text(a.text)).slice(0, 15).join(' | ');
    }).join('\\n') || 'no plotly plots'"), "\n")
    cat("errors shown:", js("[...document.querySelectorAll('.shiny-output-error, .shiny-notification-error')]
        .map(e => e.innerText.trim()).filter(Boolean).join(' | ') || 'none'"), "\n")
}

invisible(browser$Page$navigate(sprintf("http://127.0.0.1:%d", port)))
invisible(wait_for(function() js("!!document.querySelector('.js-plotly-plot .main-svg')"), 40))
settle()
report()
cat("hidden tabs:", js("[...document.querySelectorAll('.nav-tabs > li')]
    .filter(e => getComputedStyle(e).display === 'none')
    .map(e => e.closest('ul').id + ' > ' + e.innerText.trim()).join(', ') || 'none'"), "\n")
cat("hidden controls:", js("[...document.querySelectorAll('.vizmodules-input-cell')]
    .filter(e => e.style.display === 'none')
    .map(e => ((e.querySelector('[id$=-label], .shiny-bound-input') || {}).id || '').replace(/-label$/, ''))
    .filter(Boolean).join(', ') || 'none'"), "\n")

invisible(js("window.draws = {}; $(document).on('shiny:value', e => { draws[e.name] = (draws[e.name] || 0) + 1; }); 1"))
for (set in sets) {
    id <- sub("=.*", "", set)
    value <- sub("^[^=]*=", "", set)
    if (!grepl("^(true|false|-?[0-9.]+|\\[.*\\])$", value)) value <- jsonlite::toJSON(value, auto_unbox = TRUE)
    invisible(js(sprintf("window.draws = {}; Shiny.setInputValue('%s', %s); 1", id, value)))
    Sys.sleep(1)
    settle()
    cat("\nafter", set, "- draws:", js("JSON.stringify(draws)"), "\n")
    report()
}
if (length(shot)) invisible(browser$screenshot(shot[1], delay = 0.5, show = FALSE))

problems <- grep("^(Warning|Error)|Warning: Error", readLines(log, warn = FALSE), value = TRUE)
problems <- grep("'hoveron'", problems, value = TRUE, invert = TRUE) # harmless, from plotly
cat("\nR warnings and errors:", if (length(problems)) paste0("\n", unique(problems)) else "none", "\n")
