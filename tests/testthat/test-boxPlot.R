# The x categories in the order the figure draws them.
.box_x_order <- function(fig) {
    built <- plotly::plotly_build(fig)
    unlist(built$x$layout$xaxis$ticktext)
}

test_that("Sort X By never evaluates code", {
    sentinel <- "vizmodules_sort_x_pwned"
    on.exit(if (exists(sentinel, envir = globalenv())) rm(list = sentinel, envir = globalenv()))

    shiny::testServer(
        plotthis_BoxPlotServer,
        args = list(id = "box", data = shiny::reactive(example_demographics)),
        {
            payload <- sprintf("length(assign('%s', TRUE, envir = globalenv()))", sentinel)
            do.call(session$setInputs, .box_inputs(sort_x = payload))
            suppressWarnings(session$flushReact())

            # The rejected key is dropped, so the plot still builds.
            expect_s3_class(generate_BoxPlot(), "plotly")
            expect_false(exists(sentinel, envir = globalenv()))
        }
    )
})

test_that("Sort X By orders the categories by a summary of the data, in every facet panel alike (#372)", {
    cleared <- FALSE
    local_mocked_bindings(updateTextInput = function(session, inputId, ...) {
        if (identical(inputId, "sort_x")) cleared <<- TRUE
        invisible(NULL)
    })
    shiny::testServer(
        plotthis_BoxPlotServer,
        args = list(id = "box", data = shiny::reactive(example_demographics)),
        {
            do.call(session$setInputs, .box_inputs(sort_x = "median(salary)"))
            suppressWarnings(session$flushReact())
            medians <- tapply(example_demographics$salary, example_demographics$department, median)
            expect_equal(.box_x_order(generate_BoxPlot()), names(sort(medians)))

            session$setInputs(facet.by = "gender")
            suppressWarnings(session$flushReact())
            # Faceting used to clear the sort key.
            expect_false(cleared)

            orders <- .panel_x_orders(suppressWarnings(generate_BoxPlot()))
            expect_gt(length(orders), 0)
            for (o in orders) {
                expect_equal(o, names(sort(medians)))
            }
        }
    )
})

test_that("the X Order input sets the x order, and Sort X By wins over it", {
    dept <- rev(levels(example_demographics$department))
    shiny::testServer(
        plotthis_BoxPlotServer,
        args = list(id = "box", data = shiny::reactive(example_demographics)),
        {
            suppressWarnings(do.call(session$setInputs, .box_inputs()))
            session$setInputs(x.order = dept)
            expect_equal(.box_x_order(suppressWarnings(generate_BoxPlot())), dept)

            session$setInputs(sort_x = "median(salary)")
            medians <- tapply(example_demographics$salary, example_demographics$department, median)
            expect_equal(.box_x_order(suppressWarnings(generate_BoxPlot())), names(sort(medians)))
        }
    )
})

test_that(".box_ordered_data rejects a bad sort key and falls back to the X Order", {
    df <- example_demographics
    out <- .box_ordered_data(df, "department", "system('echo')", c("Sales", "HR"))
    expect_false(out$sort.ok)
    expect_equal(head(levels(out$data$department), 2), c("Sales", "HR"))

    out <- .box_ordered_data(df, "department", "", NULL)
    expect_true(out$sort.ok)
    expect_identical(out$data, df)

    # A key that gives more than one value per category cannot order them.
    expect_null(.box_sort_levels(df, "department", "salary"))
})

# Start the module on `inputs` with statistics on and settle it. The pair list
# refresh freezes stat.pairs; the mock session never echoes it back, so the echo is
# supplied by hand. Auto Update arrives with the echo, so the plot is drawn once,
# after it, and not also while stat.pairs is frozen (a draw that is thrown away).
.box_settle <- function(session, inputs) {
    suppressWarnings({
        do.call(session$setInputs, inputs[setdiff(names(inputs), "auto.update")])
        session$flushReact()
        session$setInputs(auto.update = inputs$auto.update, stat.pairs = "")
        session$flushReact()
    })
}

test_that("turning statistics off drops them from the source download", {
    shiny::testServer(
        plotthis_BoxPlotServer,
        args = list(id = "box", data = shiny::reactive(example_demographics)),
        {
            .box_settle(session, .box_inputs(stats.enabled = TRUE))
            expect_s3_class(suppressWarnings(session$returned())$stats, "data.frame")

            session$setInputs(stats.enabled = FALSE)
            suppressWarnings(session$flushReact())
            expect_null(suppressWarnings(session$returned())$stats)
        }
    )
})

# The settled figure for `inputs`, and the statistics drawn on it.
.box_stats_figure <- function(df, inputs) {
    fig <- NULL
    stats <- NULL
    shiny::testServer(
        plotthis_BoxPlotServer,
        args = list(id = "box", data = shiny::reactive(df)),
        {
            .box_settle(session, inputs)
            fig <<- suppressWarnings(generate_BoxPlot())
            stats <<- last_stats_df()
        }
    )
    list(fig = fig, stats = stats)
}

test_that("significance brackets stay within the axis they are drawn on", {
    out <- .box_stats_figure(example_demographics, .box_inputs(stats.enabled = TRUE))
    expect_brackets_within_axes(out$fig, min.count = 3)
})

test_that("the statistics follow the plot drawn, including one served from the cache", {
    shiny::testServer(
        plotthis_BoxPlotServer,
        args = list(id = "box", data = shiny::reactive(example_demographics)),
        {
            .box_settle(session, .box_inputs(stats.enabled = TRUE))
            wilcox <- last_stats_df()
            first <- base_BoxPlot()$.build
            suppressWarnings(session$setInputs(stat.test = "t.test"))
            expect_false(isTRUE(all.equal(wilcox, last_stats_df())))

            # Back to the first test: served from the cache, and its statistics come with it.
            suppressWarnings(session$setInputs(stat.test = "wilcox.test"))
            expect_identical(base_BoxPlot()$.build, first)
            expect_equal(last_stats_df(), wilcox)

            # Another column is tested on its own values.
            suppressWarnings(session$setInputs(y.data = "age"))
            expect_false(isTRUE(all.equal(wilcox, last_stats_df())))
        }
    )
})

test_that("a rotated box plot tests but draws no brackets over its values", {
    out <- .box_stats_figure(example_demographics, .box_inputs(stats.enabled = TRUE, rotate = TRUE))
    built <- plotly::plotly_build(out$fig)
    brackets <- Filter(function(s) identical(s$type, "line") && .data_ref(s$yref), built$x$layout$shapes)
    expect_length(brackets, 0)
    expect_s3_class(out$stats, "data.frame")
    expect_gt(nrow(out$stats), 0)
})

test_that("under a free y facet scale each panel's brackets sit on its own data", {
    set.seed(7)
    df <- data.frame(
        grp = rep(rep(c("A", "B"), each = 10), 2),
        panel = rep(c("small", "large"), each = 20),
        value = c(rnorm(10, 5), rnorm(10, 7), rnorm(10, 500, 20), rnorm(10, 700, 20)),
        stringsAsFactors = FALSE
    )
    out <- .box_stats_figure(df, .box_inputs(
        x.data = "grp", y.data = "value", facet.by = "panel", facet.scale = "free_y",
        stats.enabled = TRUE, y.min = NA
    ))
    built <- expect_brackets_within_axes(out$fig, min.count = 2)
    y_axes <- grep("^yaxis[0-9]*$", names(built$x$layout), value = TRUE)
    tops <- vapply(y_axes, function(a) max(unlist(built$x$layout[[a]]$range)), numeric(1))
    expect_lt(min(tops), 50)
    expect_gt(max(tops), 700)
})

# The y-limit tests run the same scenario on the BoxPlot and the BarPlot: the
# module, its data, the inputs that start it, and the range its data gives a
# y column. The BarPlot sums bars per x, and pads by its server's own factor.
# They read the limits the server resolves, which do not wait on the plot, so
# none is drawn: the BoxPlot is given no Auto Update, and the BarPlot too few
# inputs to draw one.
.bar_axis_scale <- 1.18
.limit_cases <- list(
    box = list(
        server = plotthis_BoxPlotServer, data = example_demographics, x = "department",
        start = function(...) .box_inputs(auto.update = NULL, ...),
        range = function(col) {
            v <- example_demographics[[col]]
            list(min = min(v), max = max(v) * .y_axis_scale_factor)
        }
    ),
    bar = list(
        server = plotthis_BarPlotServer, data = example_bar, x = "Group",
        start = function(...) {
            utils::modifyList(list(
                auto.update = TRUE, x.data = "Group", y.data = "Values",
                group.by = "", fill.by = "", facet.by = "", y.min = 0, y.max = NA
            ), list(...))
        },
        # Bars sharing a Group stack, positives up and negatives down from zero.
        range = function(col) {
            v <- example_bar[[col]]
            up <- tapply(pmax(v, 0), example_bar$Group, sum)
            down <- tapply(pmin(v, 0), example_bar$Group, sum)
            list(min = min(0, down), max = max(up) * .bar_axis_scale)
        }
    )
)

test_that("Reset restores the y limits of the column it resets y.data to", {
    # The default y column is not the first numeric one (age / Values is), which
    # is what Reset used to measure regardless of the default it restored.
    for (nm in names(.limit_cases)) {
        case <- .limit_cases[[nm]]
        y_col <- if (nm == "box") "salary" else "Score"
        shiny::testServer(
            case$server,
            args = list(id = nm, data = shiny::reactive(case$data), defaults = list(x.data = case$x, y.data = y_col)),
            {
                suppressWarnings(do.call(session$setInputs, case$start(y.data = y_col)))
                suppressWarnings(session$flushReact())
                session$setInputs(y.max = 1e7)
                expect_equal(y_range_store()$max, 1e7, info = nm)

                suppressWarnings(session$setInputs(reset = 1))
                expect_equal(y_range_store(), case$range(y_col), info = nm)
            }
        )
    }
})

test_that("the comparisons named in defaults are selected on load and again on Reset", {
    calls <- new.env()
    calls$pairs <- list()
    local_mocked_bindings(update_viz_select = function(session, inputId, choices = NULL, selected = NULL, ...) {
        if (identical(inputId, "stat.pairs")) {
            calls$pairs[[length(calls$pairs) + 1]] <- selected
        }
        invisible(NULL)
    })

    defaults <- list(
        x.data = "job_level", y.data = "salary",
        stat.pairs = c("Mid vs Entry", "Senior vs Lead")
    )

    shiny::testServer(
        plotthis_BoxPlotServer,
        args = list(id = "box", data = shiny::reactive(example_demographics), defaults = defaults),
        {
            # No Auto Update: the selection is sent whether or not a plot is drawn.
            suppressWarnings(do.call(session$setInputs, .box_inputs(
                x.data = "job_level", stats.enabled = TRUE, auto.update = NULL
            )))
            suppressWarnings(session$flushReact())
            expect_equal(calls$pairs[[length(calls$pairs)]], c("Entry vs Mid", "Senior vs Lead"))

            n <- length(calls$pairs)
            suppressWarnings(session$setInputs(reset = 1))
            expect_gt(length(calls$pairs), n)
            expect_equal(calls$pairs[[length(calls$pairs)]], c("Entry vs Mid", "Senior vs Lead"))
        }
    )
})

test_that(".seed_axis_limits keeps seeded limits for the starting columns only", {
    seed <- .seed_axis_limits(list(y.max = 50), "y.min", "y.max")
    data_range <- list(min = 1, max = 10)

    # Only the limit given is seeded; the other comes from the data.
    expect_equal(seed(data_range, "a"), list(min = 1, max = 50))
    # Recomputed for the same columns (a second observer, an unrelated input).
    expect_equal(seed(data_range, "a"), list(min = 1, max = 50))
    # New columns: the data's range, and for good, even back on the old ones.
    expect_equal(seed(data_range, "b"), data_range)
    expect_equal(seed(data_range, "a"), data_range)
    expect_null(seed(NULL, "a"))

    # Nothing seeded: always the data's range.
    expect_equal(.seed_axis_limits(NULL, "y.min", "y.max")(data_range, "a"), data_range)
})

test_that("y.min/y.max defaults survive startup until y.data changes", {
    for (nm in names(.limit_cases)) {
        case <- .limit_cases[[nm]]
        start_y <- if (nm == "box") "salary" else "Values"
        new_y <- if (nm == "box") "age" else "Score"
        defaults <- list(x.data = case$x, y.data = start_y, y.min = -10, y.max = 3e5)
        shiny::testServer(
            case$server,
            args = list(id = nm, data = shiny::reactive(case$data), defaults = defaults),
            {
                suppressWarnings(do.call(session$setInputs, case$start(y.data = start_y, y.min = -10, y.max = 3e5)))
                suppressWarnings(session$flushReact())
                expect_equal(y_range_store(), list(min = -10, max = 3e5), info = nm)

                suppressWarnings(session$setInputs(y.data = new_y))
                expect_equal(y_range_store()$max, case$range(new_y)$max, info = nm)
            }
        )
    }
})

test_that("SplitBarPlot x.min/x.max defaults survive startup until the columns change", {
    sent <- new.env()
    local_mocked_bindings(updateNumericInput = function(session, inputId, label = NULL, value = NULL, ...) {
        if (inputId %in% c("x.min", "x.max")) {
            sent[[inputId]] <- value
        }
        invisible(NULL)
    })
    defaults <- list(x.data = "Score", y.data = "Group", x.min = -40, x.max = 40)

    shiny::testServer(
        plotthis_SplitBarPlotServer,
        args = list(id = "sb", data = shiny::reactive(example_bar), defaults = defaults),
        {
            suppressWarnings(session$setInputs(
                auto.update = TRUE, x.data = "Score", y.data = "Group", fill.by = "Group",
                axis.scale.factor = 1.2, x.min = -40, x.max = 40
            ))
            suppressWarnings(session$flushReact())
            expect_equal(sent[["x.max"]], 40)
            expect_equal(sent[["x.min"]], -40)

            # A new value column gets limits from its own data.
            suppressWarnings(session$setInputs(x.data = "Numbers"))
            expect_equal(sent[["x.max"]], axis_range()$max)
            expect_equal(sent[["x.min"]], -axis_range()$max)
        }
    )
})

test_that("BoxPlot Group By leaves out categoricals with too many levels", {
    df <- .wide_id_df()
    group <- .select_choices(as.character(plotthis_BoxPlotInputsUI("box", df)), "box-group.by")
    expect_true(all(c("grp", "grp2", "flag") %in% group))
    expect_false(any(c("id", "val") %in% group))

    # An explicit default naming the wide column is honoured.
    html <- as.character(plotthis_BoxPlotInputsUI("box", df, defaults = list(group.by = "id")))
    expect_true("id" %in% .select_choices(html, "box-group.by"))
})

test_that("significance brackets follow the sorted x order, faceted or not (#372)", {
    set.seed(11)
    df <- data.frame(
        grp = rep(c("A", "B", "C"), each = 20, times = 2),
        panel = rep(c("p1", "p2"), each = 60),
        value = rep(c(a <- rnorm(20, 10), a, rnorm(20, 50)), 2),
        stringsAsFactors = FALSE
    )
    # On CRAN, only the faceted one.
    for (facet in .cran_cases(c("", "panel"), keep = 2)) {
        # Sorted C, B, A: C is compared with both others, so it is at one end of
        # every significant bracket. In the unsorted order it would be at 3.
        out <- .box_stats_figure(df, .box_inputs(
            x.data = "grp", y.data = "value", facet.by = facet, sort_x = "-median(value)",
            stats.enabled = TRUE, stat.hide.ns = TRUE, y.min = NA
        ))
        for (o in .panel_x_orders(out$fig)) {
            expect_equal(o, c("C", "A", "B"), info = facet)
        }
        expect_brackets_within_axes(out$fig, min.count = 2)
        spans <- .bracket_spans(out$fig)
        expect_gte(length(spans), 2)
        for (s in spans) {
            expect_equal(s[1], 1, info = facet)
        }
    }
})

test_that("the X Order input sets the x order of the BarPlot", {
    shiny::testServer(
        plotthis_BarPlotServer,
        args = list(id = "bar", data = shiny::reactive(example_bar)),
        {
            suppressWarnings(do.call(session$setInputs, .box_inputs(
                x.data = "Group", y.data = "Values", fill.by = "", width = 0.9, alpha = 1,
                expand = "", palreverse = FALSE, lower.quantile = 0, upper.quantile = 1,
                lower.cutoff = NA, upper.cutoff = NA
            )))
            groups <- rev(sort(unique(example_bar$Group)))
            session$setInputs(x.order = groups)
            expect_equal(.panel_x_orders(suppressWarnings(generate_BarPlot()))[[1]], groups)
        }
    )
})

test_that("the Axes tab's per-axis tick labels reach the plot, and its legend entries have no gap", {
    shiny::testServer(
        plotthis_BoxPlotServer,
        args = list(id = "box", data = shiny::reactive(example_demographics)),
        {
            do.call(session$setInputs, .box_inputs(
                group.by = "job_level", axis.tickfont.size.x = 9, axis.tickfont.size.y = 15,
                axis.tickfont.color.x = "#112233"
            ))
            suppressWarnings(session$flushReact())
            layout <- plotly::plotly_build(generate_BoxPlot())$x$layout
            expect_equal(c(layout$xaxis$tickfont$size, layout$yaxis$tickfont$size), c(9, 15))
            expect_equal(c(layout$xaxis$tickfont$color, layout$yaxis$tickfont$color), c("#112233", "black"))
            expect_equal(layout$legend$tracegroupgap, 0)
        }
    )
})

test_that("brackets span the boxes they compare when the columns are character", {
    set.seed(1)
    df <- expand.grid(rep = 1:6, h = c("z", "y", "x"), g = c("C", "A", "B"), stringsAsFactors = FALSE)
    df$v <- rnorm(nrow(df))
    df$g[1] <- NA
    shiny::testServer(plotthis_BoxPlotServer, args = list(id = "box", data = shiny::reactive(df)), {
        do.call(session$setInputs, .box_inputs(
            x.data = "g", y.data = "v", group.by = "h", stats.enabled = TRUE, stat.pairs = "z vs y",
            stat.bracket.style = "flat", stat.bracket.inset = 0, y.min = NA
        ))
        session$flushReact()
        session$setInputs(stat.pairs = "z vs y")
        session$flushReact()
        fig <- generate_BoxPlot()
        boxes <- Filter(function(tr) identical(tr$type, "box"), fig$x$data)
        centre <- function(name) sort(unique(Filter(function(tr) tr$name == name, boxes)[[1]]$x))
        flat <- Filter(function(s) s$type == "line" && identical(s$xref, "x"), fig$x$layout$shapes)
        expect_equal(sort(vapply(flat, `[[`, 0, "x0")), centre("z"))
        expect_equal(sort(vapply(flat, `[[`, 0, "x1")), centre("y"))
    })
})

test_that("rotated boxes keep their values, and sit side by side in groups (#437)", {
    boxes <- function(...) {
        out <- NULL
        shiny::testServer(plotthis_BoxPlotServer, args = list(data = shiny::reactive(example_demographics)), {
            do.call(session$setInputs, .box_inputs(group.by = "gender", y.min = NA, ...))
            out <<- Filter(function(tr) identical(tr$type, "box"), generate_BoxPlot()$x$data)
        })
        out[order(vapply(out, `[[`, "", "name"))]
    }
    upright <- boxes(rotate = FALSE)
    rotated <- boxes(rotate = TRUE)
    for (i in seq_along(upright)) {
        expect_equal(sort(rotated[[i]]$x), sort(upright[[i]]$y))
        expect_equal(sort(unique(rotated[[i]]$y)), sort(unique(upright[[i]]$x)))
    }
    expect_length(intersect(rotated[[1]]$y, rotated[[2]]$y), 0)
})


test_that("Show Outliers draws the points beyond the whiskers, unless points are added (#438)", {
    df <- data.frame(x = rep(c("a", "b"), each = 20), y = c(1:20, 1:19, 90))
    outliers <- function(...) {
        fig <- NULL
        shiny::testServer(plotthis_BoxPlotServer, args = list(id = "box", data = shiny::reactive(df)), {
            do.call(session$setInputs, .box_inputs(x.data = "x", y.data = "y", y.min = NA, y.max = NA, ...))
            session$flushReact()
            fig <<- generate_BoxPlot()
        })
        boxes <- Filter(function(tr) identical(tr$type, "box"), fig$x$data)
        expect_length(boxes, 2)
        vapply(boxes, function(tr) identical(tr$boxpoints, "outliers"), logical(1))
    }
    expect_equal(outliers(show.outliers = TRUE), c(TRUE, TRUE))
    expect_equal(outliers(show.outliers = TRUE, rotate = TRUE), c(TRUE, TRUE))
    expect_equal(outliers(show.outliers = FALSE), c(FALSE, FALSE))
    expect_equal(outliers(show.outliers = TRUE, add.points = TRUE), c(FALSE, FALSE))
})


test_that("the y maximum shortens the value axis as well as extending it (#443)", {
    drawn <- function(axis, ...) {
        out <- NULL
        args <- list(id = "box", data = shiny::reactive(example_demographics))
        shiny::testServer(plotthis_BoxPlotServer, args = args, {
            do.call(session$setInputs, .box_inputs(y.min = NA, y.max = NA, ...))
            session$flushReact()
            session$setInputs(y.min = 50000, y.max = 100000)
            session$flushReact()
            out <<- generate_BoxPlot()$x$layout[[axis]]$range
        })
        out
    }
    # ggplot2 pads a continuous axis by 5% at each end.
    expect_equal(drawn("yaxis"), c(47500, 102500))
    expect_equal(drawn("xaxis", rotate = TRUE), c(47500, 102500))
    # A free scale fits each panel to its own data.
    free <- drawn("yaxis", facet.by = "job_level", facet.scale = "free_y")
    expect_false(any(free == c(47500, 102500)))
})


test_that("blank bracket controls use their defaults (#447)", {
    stats <- compute_pairwise_stats(example_iris, x = "Species", y = "Sepal.Length", sig.threshold = NA)
    expect_identical(stats, compute_pairwise_stats(example_iris, x = "Species", y = "Sepal.Length"))
    fig <- plotly::plot_ly(data = example_iris, x = ~Species, y = ~Sepal.Length, type = "box")
    draw <- function(...) {
        create_stat_annotations(stats, fig, example_iris, x = "Species", y = "Sepal.Length", hide.ns = TRUE, ...)
    }
    blank <- draw(step.increase = NA, text.bump = NA, bracket.inset = NA, line.width = NA, sig.threshold = NA)
    expect_equal(blank, draw())
})
