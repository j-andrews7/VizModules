# The vizmodules-app skill lists each module's input IDs and tabs so that an agent
# need not read the source for them. These tests compare that list to the modules.

.inventory_lines <- readLines(
    system.file("skills", "vizmodules-app", "references", "module-inventory.md", package = "VizModules")
)

.backticked <- function(x) {
    gsub("`", "", regmatches(x, gregexpr("`[^`]+`", x))[[1]])
}

# The rows of the table under a "## " heading, as a list of cell vectors.
.inventory_table <- function(heading) {
    start <- match(paste("##", heading), .inventory_lines)
    if (is.na(start)) stop("No '", heading, "' section in module-inventory.md")
    section <- .inventory_lines[-seq_len(start)]
    end <- grep("^## ", section)
    if (length(end)) section <- section[seq_len(end[1] - 1)]
    rows <- grep("^\\|", section, value = TRUE)[-(1:2)]
    lapply(strsplit(gsub("^\\||\\|$", "", rows), "|", fixed = TRUE), trimws)
}

# One table column keyed by module, repeating rows that cover several modules.
.by_module <- function(rows, column) {
    out <- lapply(rows, function(row) {
        modules <- .backticked(row[1])
        stats::setNames(rep(list(row[column]), length(modules)), modules)
    })
    unlist(out, recursive = FALSE)
}

.module_html <- function() {
    datasets <- .example_datasets()
    showcase <- .module_showcase()
    html <- lapply(showcase, function(entry) {
        paste(as.character(entry$inputs_ui("m", datasets[[entry$dataset]])), collapse = "")
    })
    stats::setNames(html, vapply(showcase, `[[`, character(1), "module"))
}

test_that("the skill's module inventory lists each module's tabs", {
    html <- .module_html()
    listed <- .by_module(.inventory_table("Tabs"), 2)
    expect_setequal(names(listed), names(html))

    for (module in intersect(names(html), names(listed))) {
        # Only the module's own tab bar: some inputs hold tabs of their own.
        bar_pattern <- '(?s)<ul[^>]*id="m-[^"]*TabsetPanel".*?</ul>'
        bar <- regmatches(html[[module]], regexpr(bar_pattern, html[[module]], perl = TRUE))
        tabs <- regmatches(bar, gregexpr('(?<=data-value=")[^"]+', bar, perl = TRUE))[[1]]
        expect_identical(strsplit(listed[[module]], ", ")[[1]], gsub("&amp;", "&", tabs), info = module)
    }
})

test_that("the input IDs in the skill's module inventory exist", {
    html <- .module_html()
    rows <- .inventory_table("Columns to plot")
    inputs <- .by_module(rows, 2)
    colors <- .by_module(rows, 3)
    expect_setequal(names(inputs), names(html))

    for (module in intersect(names(html), names(inputs))) {
        ids <- c(setdiff(.backticked(inputs[[module]]), "module-notes.md"), .backticked(colors[[module]]))
        # Group color pickers are rendered by the server, which names them as strings.
        server <- paste(deparse(body(getExportedValue("VizModules", paste0(module, "Server")))), collapse = "\n")
        found <- vapply(ids, function(id) {
            grepl(paste0('id="m-', id, '"'), html[[module]], fixed = TRUE) ||
                grepl(paste0('"', id, '"'), server, fixed = TRUE)
        }, logical(1))
        expect_identical(ids[!found], character(0), info = module)
    }
})

test_that("the datasets in the skill's module inventory have the listed columns", {
    rows <- .inventory_table("Example datasets")
    listed <- .by_module(rows, 2)
    expect_setequal(names(listed), utils::data(package = "VizModules")$results[, "Item"])

    for (dataset in names(listed)) {
        columns <- .backticked(listed[[dataset]])
        if (length(columns) && !dataset %in% c("example_iris", "example_mtcars")) {
            expect_setequal(columns, names(getExportedValue("VizModules", dataset)))
        }
    }
})
