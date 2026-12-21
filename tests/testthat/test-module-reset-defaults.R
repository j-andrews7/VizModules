# Compare the inputs rendered by the real module UI with the update sent by
# its Reset observer. A mock Shiny session doesn't echo browser input updates.
.reset_select_start <- function(ui, id) {
    html <- paste(as.character(ui), collapse = "")
    pattern <- paste0('data-for="', gsub(".", "\\.", id, fixed = TRUE), '">.*?</script>')
    script <- regmatches(html, regexpr(pattern, html, perl = TRUE))
    stopifnot(length(script) == 1L)
    json <- sub("</script>$", "", sub('^data-for="[^"]+">', "", script))
    jsonlite::fromJSON(json)$config$selectedValue
}

.module_reset_value <- function(server, df, defaults, input_id) {
    sent <- NULL
    mock <- shiny::MockShinySession$new()
    mock$sendInputMessage <- function(inputId, message) {
        if (identical(inputId, input_id)) {
            sent <<- message$value
        }
    }
    shiny::testServer(
        server, session = mock, args = list(data = shiny::reactive(df), defaults = defaults),
        session$setInputs(reset = 1L)
    )
    sent
}

test_that("piePlot Reset restores all of the starting slice label fields by default", {
    df <- data.frame(label = c("A", "B"), count = c(2, 5))
    for (defaults in list(NULL, list(textinfo = "value"))) {
        ui <- piePlotInputsUI("pie", df, defaults = defaults)
        start <- .reset_select_start(ui, "pie-textinfo")
        expect_equal(start, if (is.null(defaults)) c("label", "value", "percent") else "value")
        expect_equal(.module_reset_value(piePlotServer, df, defaults, "textinfo"), start)
    }
})

test_that("dumbbellPlot Reset restores up to two starting numeric columns", {
    df <- data.frame(school = c("A", "B"), women = c(1, 2), men = c(3, 5), extra = c(4, 6))
    cases <- list(
        list(data = df, defaults = NULL, expected = c("women", "men")),
        list(data = df[c("school", "women")], defaults = NULL, expected = "women"),
        list(data = df, defaults = list(x.value = c("men", "extra")), expected = c("men", "extra")),
        list(data = df, defaults = list(x.value = "missing"), expected = c("women", "men"))
    )
    for (case in cases) {
        ui <- dumbbellPlotInputsUI("db", case$data, defaults = case$defaults)
        start <- .reset_select_start(ui, "db-x.value")
        expect_equal(start, case$expected)
        expect_equal(.module_reset_value(dumbbellPlotServer, case$data, case$defaults, "x.value"), start)
    }
})

test_that("ComplexHeatmap Reset restores the starting border setting", {
    skip_if_not_installed("ComplexHeatmap")
    skip_if_not_installed("InteractiveComplexHeatmap")
    skip_if_not_installed("circlize")
    df <- data.frame(item = c("A", "B"), first = c(1, 2), second = c(3, 5))
    for (defaults in list(NULL, list(border = FALSE), list(border = "invalid"))) {
        ui <- as.character(ComplexHeatmap_HeatmapInputsUI("hm", df, defaults = defaults))
        tag <- regmatches(ui, regexpr('<input id="hm-border"[^>]*>', ui))
        expect_length(tag, 1L)
        start <- grepl("checked", tag, fixed = TRUE)
        expect_identical(start, !identical(defaults$border, FALSE))
        expect_identical(.module_reset_value(ComplexHeatmap_HeatmapServer, df, defaults, "border"), start)
    }
})

test_that("the shared reset helpers cover the axis title size and custom model rows (#411)", {
    sent <- list()
    mock <- shiny::MockShinySession$new()
    mock$sendInputMessage <- function(inputId, message) sent[[inputId]] <<- message
    reset_axes_inputs(mock, NULL)
    expect_equal(as.numeric(sent$axis.title.font.size$value), 18)

    models <- list(models1 = list(model_type = "lm", formula = "y ~ x"))
    reset_lines_inputs(mock, TRUE, list(custom.models = models))
    expect_equal(sent$custom.models$value, unname(.mdi_value_to_payload(models, NULL)))
    reset_lines_inputs(mock, TRUE, NULL)
    expect_true(sent$custom.models$clear)
})

test_that("plot events are only read once a plot has registered them (#463)", {
    server <- function(id) shiny::moduleServer(id, function(input, output, session) {
        store <- setup_manual_edits(input, session, "m-plot")
    })
    expect_no_warning(shiny::testServer(server, session$flushReact()))
    # A figure that registers nothing still gets plotly's own warning.
    expect_warning(shiny::testServer(server, {
        store$rendered_fig(plotly::plot_ly())
        session$flushReact()
    }), "not registered")
})

test_that("yPlot Reset restores the starting Group By, not an identifier it does not offer (#450)", {
    start <- .reset_select_start(dittoViz_yPlotInputsUI("y", example_composition), "y-group.by")
    expect_equal(start, "sample")
    expect_equal(.module_reset_value(dittoViz_yPlotServer, example_composition, NULL, "group.by"), start)
})
