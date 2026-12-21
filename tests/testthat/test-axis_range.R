# The value-axis limits the BarPlot, BoxPlot, freqPlot, and yPlot modules fit to their data, all kept
# by .setup_fitted_range().

# `other` is another value for one input the limits depend on, and `scaled` the data under new values.
.fitted_cases <- list(
    BoxPlot = list(
        server = plotthis_BoxPlotServer, generate = "generate_BoxPlot", data = example_demographics,
        inputs = function(...) .box_inputs(x.data = "job_level", y.data = "salary", y.min = NA, ...),
        start = list(x.data = "job_level", y.data = "salary"), other = list(y.data = "age"),
        scaled = transform(example_demographics, salary = salary / 10), factor = 0.1
    ),
    yPlot = list(
        server = dittoViz_yPlotServer, generate = "generate_yPlot", data = example_demographics,
        inputs = function(...) .yplot_inputs(...),
        start = list(var = "salary", group.by = "job_level"), other = list(var = "age"),
        scaled = transform(example_demographics, salary = salary / 10), factor = 0.1
    ),
    freqPlot = list(
        server = dittoViz_freqPlotServer, generate = "generate_freqPlot", data = example_composition,
        inputs = function(...) .freq_inputs(scale = "count", ...),
        start = list(var = "cell_type", group.by = "condition", sample.by = "sample", scale = "count"),
        other = list(scale = "percent"),
        scaled = example_composition[rep(seq_len(nrow(example_composition)), 3), ], factor = 3
    ),
    BarPlot = list(
        server = plotthis_BarPlotServer, data = example_bar,
        inputs = function(...) {
            utils::modifyList(list(
                auto.update = TRUE, x.data = "Group", y.data = "Values", group.by = "", fill.by = "",
                facet.by = "", y.min = 0, y.max = NA
            ), list(...))
        },
        start = list(x.data = "Group", y.data = "Values", group.by = ""), other = list(y.data = "Score"),
        scaled = transform(example_bar, Values = Values * 10), factor = 10
    )
)

test_that("the limits are refitted when the data change under the same columns (#441)", {
    for (nm in names(.fitted_cases)) {
        case <- .fitted_cases[[nm]]
        rv <- shiny::reactiveVal(case$data)
        args <- list(id = "m", data = shiny::reactive(rv()))
        shiny::testServer(case$server, args = args, suppressWarnings({
            do.call(session$setInputs, case$inputs())
            session$flushReact()
            before <- y_range_store()
            # As the browser reports the limits it was sent.
            session$setInputs(y.min = before$min, y.max = before$max)
            rv(case$scaled)
            session$flushReact()
            expect_equal(y_range_store()$max, before$max * case$factor, tolerance = 1e-6, info = nm)

            # A limit the user typed outlasts a row filter; the fitted one follows it.
            session$setInputs(y.min = -7)
            rv(case$data)
            session$flushReact()
            expect_equal(y_range_store(), list(min = -7, max = before$max), info = nm)
        }))
    }
})

test_that("y.min and y.max defaults hold through startup, a row filter, and Reset (#455, #456)", {
    seeded <- list(min = -10, max = 1e7)
    for (nm in names(.fitted_cases)) {
        case <- .fitted_cases[[nm]]
        defaults <- c(case$start, list(y.min = -10, y.max = 1e7))
        rv <- shiny::reactiveVal(case$data)
        args <- list(id = "m", data = shiny::reactive(rv()), defaults = defaults)
        shiny::testServer(case$server, args = args, suppressWarnings({
            do.call(session$setInputs, case$inputs(y.min = -10, y.max = 1e7))
            session$flushReact()
            expect_equal(y_range_store(), seeded, info = nm)
            rv(case$scaled)
            session$flushReact()
            expect_equal(y_range_store(), seeded, info = nm)
            rv(case$data)

            do.call(session$setInputs, case$other)
            session$flushReact()
            expect_lt(y_range_store()$max, 1e6)

            session$setInputs(reset = 1)
            # The echo of the restored selection.
            do.call(session$setInputs, c(case$start, list(y.min = -10, y.max = 1e7)))
            session$flushReact()
            expect_equal(y_range_store(), seeded, info = nm)
        }))
    }
})

test_that("the figure is drawn once at startup and once for a new column, with room for brackets (#461, #462)", {
    draws <- 0
    align <- .align_box_positions
    local_mocked_bindings(.align_box_positions = function(...) {
        draws <<- draws + 1
        align(...)
    })
    for (nm in c("BoxPlot", "yPlot", "freqPlot")) {
        case <- .fitted_cases[[nm]]
        draws <- 0
        rv <- shiny::reactiveVal(case$data)
        args <- list(id = "m", data = shiny::reactive(rv()))
        shiny::testServer(case$server, args = args, suppressWarnings({
            do.call(session$setInputs, case$inputs(stats.enabled = TRUE))
            session$flushReact()
            session$setInputs(stat.pairs = "") # the echo a browser sends for the frozen input
            fig <- get(case$generate)()
            expect_equal(draws, 1, info = nm)

            do.call(session$setInputs, case$other)
            session$flushReact()
            expect_brackets_within_axes(get(case$generate)())
            limits <- y_range_store()
            session$setInputs(y.min = limits$min, y.max = limits$max)
            fig <- get(case$generate)()
            expect_equal(draws, 2, info = nm)
        }))
    }
})

test_that("a Reset puts seeded limits back in force until the columns change again", {
    seed <- .seed_axis_limits(list(y.max = 50), "y.min", "y.max")
    fitted <- list(min = 1, max = 10)
    seeded <- list(min = 1, max = 50)
    seed(fitted, "a")
    seed(fitted, "b")

    # Reset from "b" to "a": the browser may still report "b" once more on the way.
    expect_equal(seed(fitted, "a", reset_from = "b"), seeded)
    expect_equal(seed(fitted, "b"), fitted)
    expect_equal(seed(fitted, "a"), seeded)
    expect_equal(seed(fitted, "b"), fitted)
    expect_equal(seed(fitted, "a"), fitted)

    # Reset with the default column still selected: the next column ends it.
    expect_equal(seed(fitted, "a", reset_from = "a"), seeded)
    expect_equal(seed(fitted, "b"), fitted)
    expect_equal(seed(fitted, "a"), fitted)
})
