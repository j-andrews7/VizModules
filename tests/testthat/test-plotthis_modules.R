# Behaviour shared by, or specific to, the modules built on plotthis.

# Each module's server, the reactive that builds its figure, a data frame, and a
# complete input set.
.plotthis_cases <- function() {
    scale <- list(lower.quantile = 0, upper.quantile = 1, lower.cutoff = NA, upper.cutoff = NA)
    inputs <- function(...) do.call(.box_inputs, c(list(y.min = NA, y.max = NA, ...), scale))
    rug <- list(add.bars = TRUE, bar.alpha = 1, bar.height = 0.04, bar.width = 1, plot.alpha = 0.5,
        position = "identity", single.fill.color = "#1F77B4")
    list(
        area = list(
            server = plotthis_AreaPlotServer, generate = "generate_AreaPlot", data = example_population,
            inputs = inputs(x.data = "year", y.data = "count", scale.y = FALSE, alpha = 1),
            numeric = "alpha", facet = "age_group"
        ),
        bar = list(
            server = plotthis_BarPlotServer, generate = "generate_BarPlot", data = example_bar,
            inputs = inputs(x.data = "Group", y.data = "Values", fill.by = "Numbers", width = 0.9, alpha = 1,
                expand = "", palreverse = FALSE),
            numeric = c("alpha", "width", "lower.quantile", "upper.quantile"), facet = "Type"
        ),
        box = list(
            server = plotthis_BoxPlotServer, generate = "generate_BoxPlot", data = example_demographics,
            inputs = inputs(add.points = TRUE, highlight = "age > 60"),
            numeric = c("boxplot.width", "pt.size", "pt.alpha", "jitter.width", "highlight.size", "highlight.alpha"),
            facet = "job_level"
        ),
        density = list(
            server = plotthis_DensityPlotServer, generate = "generate_DensityPlot", data = example_demographics,
            inputs = do.call(inputs, c(list(x.data = "salary"), rug)),
            numeric = c("plot.alpha", "bar.height", "bar.width"), facet = "job_level"
        ),
        dot = list(
            server = plotthis_DotPlotServer, generate = "generate_DotPlot", data = example_markers,
            inputs = .dot_inputs(),
            numeric = c("alpha", "border.size", "lower.quantile", "upper.quantile", "size.min", "size.max",
                "size.legend.x", "size.legend.y"),
            facet = NULL
        ),
        histogram = list(
            server = plotthis_HistogramServer, generate = "generate_Histogram", data = example_demographics,
            inputs = do.call(inputs, c(list(x.data = "age", bins = 10, bin.width = NA, use.trend = FALSE,
                add.trend = TRUE, trend.alpha = 1, trend.linewidth = 0.8, trend.pt.size = 1.5,
                trend.skip.zero = FALSE), rug)),
            numeric = c("bins", "trend.linewidth", "trend.pt.size", "bar.height", "bar.width"), facet = "job_level"
        ),
        split = list(
            server = plotthis_SplitBarPlotServer, generate = "generate_SplitBarPlot", data = example_bar,
            inputs = inputs(x.data = "Score", y.data = "Group", alpha.by = "", alpha.name = "", alpha.reverse = FALSE,
                axis.scale.factor = 1.2, bar.height = 0.9, fill.by = "Numbers", gradient.palette = "Spectral",
                label.on.y.axis = FALSE, text.position = 0, palreverse = FALSE, x.min = NA, x.max = NA),
            numeric = c("bar.height", "lower.quantile", "upper.quantile"), facet = "Type"
        )
    )
}

# The figure a case draws after each set of changes in `steps`, or its error message.
.draw_steps <- function(case, steps, inputs = case$inputs, data = case$data, ...) {
    out <- list()
    shiny::testServer(case$server, args = list(id = "m", data = shiny::reactive(data), ...), {
        do.call(session$setInputs, inputs)
        session$flushReact()
        for (step in steps) {
            do.call(session$setInputs, step)
            session$flushReact()
            out[[length(out) + 1]] <<- tryCatch(get(case$generate)(), error = conditionMessage)
        }
    })
    out
}

.bar_colors <- function(fig) unique(unlist(lapply(fig$x$data, function(tr) c(tr$fillcolor, tr$marker$color))))
.rgba <- function(x) plotly::toRGB(x)

test_that("a blank numeric control falls back rather than failing the plot (#447)", {
    for (name in names(.plotthis_cases())) {
        case <- .plotthis_cases()[[name]]
        # Each step blanks one control and restores the others.
        steps <- lapply(case$numeric, function(key) {
            replace(case$inputs[case$numeric], key, NA_real_)
        })
        figs <- .draw_steps(case, steps)
        failed <- vapply(figs, is.character, logical(1))
        expect_equal(case$numeric[failed], character(0), info = name)
    }
})

test_that("a facet column with a non-syntactic name draws one panel per level, without warnings (#440, #448)", {
    cases <- .plotthis_cases()
    cases$dot$data$`cell type` <- cases$dot$data$cell_type
    cases$dot$facet <- "cell type"
    for (name in names(cases)) {
        case <- cases[[name]]
        names(case$data)[names(case$data) == case$facet] <- "facet col"
        seen <- testthat::capture_warnings(fig <- .draw_steps(case, list(list(facet.by = "facet col")))[[1]])
        expect_false(any(grepl("[Aa]spect", seen)), info = name)
        expect_s3_class(fig, "plotly")
        strips <- unlist(lapply(fig$x$layout$annotations, function(a) a$text))
        expect_true(all(unique(as.character(case$data[["facet col"]])) %in% gsub("<[^>]+>", "", strips)), info = name)
    }
})

test_that("a facet alias never replaces a column of the data", {
    df <- data.frame(check.names = FALSE, `my f` = 1:2, my.f = 3:4, f = 5:6)
    expect_identical(.plotthis_facet(df, "f"), list(data = df, facet.by = "f"))
    aliased <- .plotthis_facet(df, "my f")
    expect_identical(aliased$data[names(df)], df)
    expect_identical(aliased$data[[aliased$facet.by]], 1:2)
})

test_that("the colours offered without a grouping column are the ones drawn (#442)", {
    cases <- .plotthis_cases()
    # BarPlot colours by x, AreaPlot takes one colour, and SplitBarPlot colours by direction.
    groups <- levels(factor(example_bar$Group))
    picked <- stats::setNames(grDevices::rainbow(length(groups)), groups)
    fig <- .draw_steps(cases$bar, list(list(fill.by = "", palette.colours = picked)))[[1]]
    expect_setequal(.bar_colors(fig), .rgba(picked))

    # That one takes its default until its input, built with its tab, reports.
    figs <- .draw_steps(cases$area, list(list(), list(single.fill.color = "#123456")),
        defaults = list(single.fill.color = "#654321"))
    expect_equal(.bar_colors(figs[[1]]), .rgba("#654321"))
    expect_equal(.bar_colors(figs[[2]]), .rgba("#123456"))

    picked <- c(positive = "#FF0000", negative = "#0000FF")
    fig <- .draw_steps(cases$split, list(list(fill.by = "", palette.colours = picked)))[[1]]
    expect_setequal(sub(",[0-9.]+\\)$", ")", .bar_colors(fig)), sub(",1\\)$", ")", .rgba(picked)))
})

test_that("SplitBarPlot shades each bar by Alpha By, whatever it is filled by (#439)", {
    case <- .plotthis_cases()$split
    rows <- sum(!is.na(example_bar$Score))
    for (change in list(
        list(fill.by = ""), list(fill.by = "Group"), list(fill.by = "Numbers"),
        list(fill.by = "Type", facet.by = "Type"), list(fill.by = "Group", rotate = TRUE)
    )) {
        fig <- .draw_steps(case, list(c(list(alpha.by = "Values"), change)))[[1]]
        expect_s3_class(fig, "plotly")
        bars <- Filter(function(tr) identical(tr$type, "bar"), fig$x$data)
        shade <- unlist(lapply(bars, function(tr) rep_len(tr$marker$color, length(tr$x))))
        opacity <- as.numeric(sub(".*,([0-9.]+)\\)$", "\\1", shade))
        value <- as.numeric(unlist(lapply(bars, function(tr) {
            sub(".*Values: *([-0-9.]+).*", "\\1", rep_len(tr$text, length(tr$x)))
        })))
        expect_length(opacity, rows)
        # The colour holds its alpha in 8 bits, and the hover text rounds the value.
        expect_lt(max(abs(opacity - scales::rescale(value, c(0.1, 1)))), 0.01)
    }
})

test_that("SplitBarPlot's scale factor refits the axis once updated, with Auto Update off (#444)", {
    case <- .plotthis_cases()$split
    figs <- .draw_steps(case, list(
        list(axis.scale.factor = 1), list(auto.update = FALSE), list(axis.scale.factor = 3), list(update = 1)
    ))
    top <- vapply(figs, function(fig) fig$x$layout$xaxis$range[2], numeric(1))
    expect_equal(top[3], top[1])
    expect_equal(top[4], 3 * top[1])
})

test_that("SplitBarPlot's Reset keeps a default Alpha By column (#446)", {
    case <- .plotthis_cases()$split
    sent <- list()
    local_mocked_bindings(update_viz_select = function(session, inputId, ...) sent[[inputId]] <<- list(...)$selected)
    .draw_steps(case, list(list(reset = 1)), defaults = list(alpha.by = "Values"))
    expect_equal(sent$alpha.by, "Values")
})

test_that("observers that reveal controls leave those in hide.inputs hidden (#445)", {
    cases <- .plotthis_cases()
    shown <- character()
    local_mocked_bindings(show_input = function(session, ids, ...) shown <<- c(shown, ids))
    for (name in c("bar", "dot", "split")) {
        shown <- character()
        # Starting from label.on.y.axis = FALSE and a numeric fill, each would be shown.
        .draw_steps(cases[[name]], list(), hide.inputs = c("lower.quantile", "text.position"))
        expect_true("upper.quantile" %in% shown, info = name)
        expect_false(any(c("lower.quantile", "text.position") %in% shown), info = name)
    }
})
