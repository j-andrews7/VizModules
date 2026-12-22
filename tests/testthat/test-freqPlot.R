# Tests for the dittoViz_freqPlot module.
#
# freqPlot() does not plot columns of its input -- it tabulates how often each
# level of `var` occurs within each sample and plots that summary. Most of what
# is worth pinning here is therefore about the summarised frame: that the module
# computes the same one the plot is drawn from, and that everything derived from
# it (axis limits, statistics, annotations, the source download) reads it rather
# than the input rows.

# A small frame with samples nested inside groups, which is the shape freqPlot()
# requires. Six samples, three per condition, crossed with two batches.
.freq_fixture <- function() {
    set.seed(42)
    samples <- paste0("s", 1:6)
    data.frame(
        cell_id = sprintf("c%03d", 1:120),
        sample = rep(samples, each = 20),
        condition = rep(c("Healthy", "Disease"), each = 60),
        batch = rep(c("B1", "B2", "B1", "B2", "B1", "B2"), each = 20),
        cell_type = sample(c("T", "B", "Mono"), 120, replace = TRUE),
        n_genes = as.integer(round(rnorm(120, 2000, 200))),
        stringsAsFactors = FALSE
    )
}


# --- 1. Nesting detection ----------------------------------------------------

test_that(".freq_maps_one_per detects nesting in both directions", {
    df <- .freq_fixture()

    # Each sample sits inside exactly one condition and one batch.
    expect_true(.freq_maps_one_per(df$sample, df$condition))
    expect_true(.freq_maps_one_per(df$sample, df$batch))

    # Conditions span several samples, so the reverse does not hold.
    expect_false(.freq_maps_one_per(df$condition, df$sample))

    # Batch and condition are crossed, so neither nests inside the other.
    expect_false(.freq_maps_one_per(df$batch, df$condition))

    expect_false(.freq_maps_one_per(character(0), character(0)))
    expect_false(.freq_maps_one_per(df$sample, df$condition[1:5]))
})

test_that(".freq_sample_choices offers only columns that nest inside the grouping", {
    df <- .freq_fixture()

    expect_equal(.freq_sample_choices(df, "condition"), "sample")
    expect_equal(.freq_sample_choices(df, c("condition", "batch")), "sample")

    # cell_type is not constant within a sample, so it can never be the sample
    # column; offering it would make freqPlot() error.
    expect_false("cell_type" %in% .freq_sample_choices(df, "condition"))

    # A row identifier structurally "nests" inside everything but would give one
    # observation per sample, so a frequency of 0 or 1 everywhere.
    expect_false("cell_id" %in% .freq_sample_choices(df, "condition"))

    # The grouping columns themselves are excluded.
    expect_false("condition" %in% .freq_sample_choices(df, "condition"))

    # batch is crossed with condition rather than nested inside it, so it is not
    # a legal sample column for that grouping either -- freqPlot() would stop()
    # on the pair. Its own shape is fine; it is the grouping that rules it out.
    expect_false("batch" %in% .freq_sample_choices(df, "condition"))
    expect_true("batch" %in% .freq_sample_choices(df, character(0)))
})

test_that(".freq_sample_choices allows more samples than facet_check() would", {
    # Samples are the unit of observation rather than a facet, so a study with
    # more than the fifty levels facet_check() caps at is still valid.
    set.seed(1)
    n <- 60
    df <- data.frame(
        sample = rep(sprintf("s%02d", seq_len(n)), each = 4),
        condition = rep(c("A", "B"), each = n * 2),
        cell_type = sample(c("T", "B"), n * 4, replace = TRUE),
        stringsAsFactors = FALSE
    )

    expect_false("sample" %in% facet_check(df))
    expect_true("sample" %in% .freq_sample_choices(df, "condition"))
})


# --- 2. Small input normalizers ----------------------------------------------

test_that(".freq_selected_vars keeps multi-value selections that blank_to_null() would drop", {
    # blank_to_null() returns NULL for anything not length one, so a two-level
    # selection would read as "no selection" and every facet would be drawn.
    expect_null(blank_to_null(c("T", "B")))
    expect_equal(.freq_selected_vars(c("T", "B")), c("T", "B"))

    expect_null(.freq_selected_vars(NULL))
    expect_null(.freq_selected_vars(""))
    expect_null(.freq_selected_vars(c("", "")))
    expect_null(.freq_selected_vars(character(0)))
    expect_equal(.freq_selected_vars(c("T", "", NA)), "T")
})

test_that("the column-name helpers pick the plotted and the nesting columns", {
    # .freq_y_col names the column freqPlot() actually plots.
    expect_equal(.freq_y_col("percent", FALSE), "percent")
    expect_equal(.freq_y_col("count", FALSE), "count")
    expect_equal(.freq_y_col("percent", TRUE), "percent.norm")
    expect_equal(.freq_y_col("count", TRUE), "count.norm")

    # .freq_stats_group_col only nests when color.by is a genuinely different column.
    expect_null(.freq_stats_group_col("condition", ""))
    expect_null(.freq_stats_group_col("condition", NULL))
    expect_null(.freq_stats_group_col("condition", "condition"))
    expect_equal(.freq_stats_group_col("condition", "batch"), "batch")
})



# --- 3. The summarised frame -------------------------------------------------

test_that(".freq_summary returns the per-sample frequency table", {
    df <- .freq_fixture()

    summ <- .freq_summary(df, var = "cell_type", sample.by = "sample", group.by = "condition")

    expect_s3_class(summ, "data.frame")
    # One row per sample per level: 6 samples x 3 cell types.
    expect_equal(nrow(summ), 18)
    expect_true(all(c("label", "grouping", "count", "percent", "sample") %in% names(summ)))
    expect_setequal(unique(summ$grouping), c("Healthy", "Disease"))
    expect_setequal(unique(as.character(summ$label)), c("T", "B", "Mono"))

    # Frequencies within a sample sum to 1, and the counts to that sample's cells.
    by_sample <- tapply(summ$percent, summ$sample, sum)
    expect_equal(as.numeric(by_sample), rep(1, 6))
    expect_equal(as.numeric(tapply(summ$count, summ$sample, sum)), rep(20, 6))
})

test_that("freqPlot(data.only = TRUE) still skips its own vars.use subsetting", {
    # A canary for the workaround in .freq_summary(), not a requirement of this
    # package. Upstream returns before applying its own vars.use, so the frame it
    # hands back disagrees with the plot. This pins that behaviour: if dittoViz
    # fixes it, this expectation fails and the workaround can be dropped. Not run
    # on CRAN, where a fixed dittoViz must not fail this package's check.
    skip_on_cran()
    upstream <- dittoViz::freqPlot(
        .freq_fixture(), var = "cell_type", sample.by = "sample", group.by = "condition",
        vars.use = "T", data.only = TRUE
    )
    expect_setequal(unique(as.character(upstream$label)), c("T", "B", "Mono"))
})

test_that(".freq_summary reapplies the vars.use subsetting freqPlot() skips", {
    df <- .freq_fixture()

    summ <- .freq_summary(
        df, var = "cell_type", sample.by = "sample", group.by = "condition",
        vars.use = "T"
    )
    expect_equal(unique(as.character(summ$label)), "T")
    expect_equal(nrow(summ), 6)

    # And that it matches what is actually drawn for the same vars.use.
    plotted <- plotly::plotly_data(dittoViz::freqPlot(
        df, var = "cell_type", sample.by = "sample", group.by = "condition",
        vars.use = "T", do.hover = TRUE
    ))
    expect_setequal(unique(as.character(plotted$label)), unique(as.character(summ$label)))
})

test_that(".freq_summary follows scale and max.normalize, and carries a distinct color column", {
    df <- .freq_fixture()

    counts <- .freq_summary(df, var = "cell_type", sample.by = "sample",
        group.by = "condition", scale = "count")
    expect_true("count" %in% names(counts))

    normed <- .freq_summary(df, var = "cell_type", sample.by = "sample",
        group.by = "condition", max.normalize = TRUE)
    expect_true(all(c("percent.norm", "count.norm") %in% names(normed)))
    # Each label is scaled to its own maximum, so every facet peaks at 1.
    expect_equal(max(normed$percent.norm), 1)

    coloured <- .freq_summary(df, var = "cell_type", sample.by = "sample",
        group.by = "condition", color.by = "batch")
    expect_setequal(unique(coloured$batch), c("B1", "B2"))
})


test_that(".freq_summary returns NULL rather than erroring on unusable input", {
    df <- .freq_fixture()

    expect_null(.freq_summary(df, var = "", group.by = "condition"))
    expect_null(.freq_summary(df, var = "not_a_column", group.by = "condition"))
    expect_null(.freq_summary(df, var = "cell_type", group.by = ""))
    expect_null(.freq_summary(NULL, var = "cell_type", group.by = "condition"))

    # cell_type is not constant within a sample, so freqPlot() would stop(); the
    # module surfaces that as "no summary" instead of an error.
    expect_null(.freq_summary(df, var = "n_genes", sample.by = "cell_type",
        group.by = "condition"))
})


# --- 4. The inputs UI --------------------------------------------------------

test_that("the inputs UI exposes the freqPlot-specific controls", {
    df <- .freq_fixture()
    html <- as.character(dittoViz_freqPlotInputsUI("freq", df))

    for (id in c("freq-var", "freq-sample.by", "freq-group.by", "freq-color.by",
                 "freq-vars.use", "freq-scale", "freq-max.normalize", "freq-plots")) {
        expect_true(grepl(id, html, fixed = TRUE), info = id)
    }

    # freqPlot() always facets on the frequency variable, so there is no split.by
    # to expose; vars.use picks which of those facets are drawn instead.
    expect_false(grepl("freq-split.by", html, fixed = TRUE))
    expect_true(grepl("Levels To Show", html, fixed = TRUE))

    # The facet controls that do apply are still there.
    expect_true(grepl("freq-split.ncol", html, fixed = TRUE))
    expect_true(grepl("freq-split.nrow", html, fixed = TRUE))
    expect_true(grepl("freq-split.adjust", html, fixed = TRUE))

    # Statistics are supported, comparing per-sample frequencies between groups.
    expect_true(grepl("freq-stats.enabled", html, fixed = TRUE))
})

test_that("the inputs UI honours defaults", {
    df <- .freq_fixture()
    html <- as.character(dittoViz_freqPlotInputsUI("freq", df,
        defaults = list(var = "cell_type", sample.by = "sample", group.by = "condition")))

    expect_true(grepl('"selectedValue":"cell_type"', html, fixed = TRUE))
    expect_true(grepl('"selectedValue":"sample"', html, fixed = TRUE))
    expect_true(grepl('"selectedValue":"condition"', html, fixed = TRUE))

    # The "Levels To Show" choices are the levels of the default var.
    expect_true(grepl("Mono", html, fixed = TRUE))
})



# --- 5. The module server ----------------------------------------------------


test_that("the y-axis limits are computed from the frequencies, not the input columns", {
    df <- .freq_fixture()

    shiny::testServer(
        dittoViz_freqPlotServer,
        args = list(id = "freq", data = shiny::reactive(df)),
        {
            session$setInputs(
                var = "cell_type", sample.by = "sample", group.by = "condition",
                color.by = "", vars.use = "", scale = "percent", max.normalize = FALSE,
                stats.enabled = FALSE, y.min = 0, y.max = NA
            )
            session$flushReact()

            limits <- y_range_store()
            summ <- summary_df()

            # Percentages are fractions, so the limit tracks them rather than any
            # column of the 120-row input (n_genes runs into the thousands).
            expect_lte(limits$max, 2)
            expect_gte(limits$max, max(summ$percent))

            # Switching to counts rescales the axis to the count column.
            session$setInputs(scale = "count")
            session$flushReact()
            expect_gte(y_range_store()$max, max(summary_df()$count))
            expect_gt(y_range_store()$max, 2)
        }
    )
})

test_that("the server summarises from the current inputs, keying the palette by the fill column", {
    df <- .freq_fixture()

    shiny::testServer(
        dittoViz_freqPlotServer,
        args = list(id = "freq", data = shiny::reactive(df)),
        {
            session$setInputs(
                var = "cell_type", sample.by = "sample", group.by = "condition",
                color.by = "", vars.use = "", scale = "percent", max.normalize = FALSE
            )
            session$flushReact()

            summ <- summary_df()
            expect_equal(nrow(summ), 18)
            expect_setequal(unique(summ$grouping), c("Healthy", "Disease"))
            # With no color.by the fill follows the grouping.
            expect_setequal(palette_groups(), c("Healthy", "Disease"))

            # Restricting the visible levels restricts the frame everything else
            # is computed from, not just the picture.
            session$setInputs(vars.use = "T")
            expect_equal(unique(as.character(summary_df()$label)), "T")

            # Counts and percentages are different columns of that same frame.
            session$setInputs(vars.use = "", scale = "count")
            expect_true("count" %in% names(summary_df()))

            session$setInputs(color.by = "batch")
            session$flushReact()
            expect_setequal(palette_groups(), c("B1", "B2"))
        }
    )
})

test_that("a defaults palette seeds the picker", {
    df <- .freq_fixture()

    shiny::testServer(
        dittoViz_freqPlotServer,
        args = list(
            id = "freq", data = shiny::reactive(df),
            defaults = list(palette.colours = c(Healthy = "red", Disease = "#00FF00"))
        ),
        {
            session$setInputs(
                var = "cell_type", sample.by = "sample", group.by = "condition",
                color.by = ""
            )
            session$flushReact()
            # Keyed by group name, so the picker order (the fill column's factor
            # levels) is irrelevant to which group gets which colour.
            resolved <- palette_store()
            expect_equal(resolved[["Healthy"]], "#FF0000")
            expect_equal(resolved[["Disease"]], "#00FF00")
        }
    )
})





# --- 6. Driving the module's own build ---------------------------------------

# Start the module on `inputs` with statistics on and settle it. Selecting a
# comparison freezes stat.pairs and repopulates it; the mock session never echoes
# that back, so the echo is supplied by hand. Auto Update arrives with the echo, so
# the plot is drawn once, after it, and not also while stat.pairs is frozen (a draw
# that is thrown away).
.freq_settle <- function(session, inputs) {
    do.call(session$setInputs, inputs[setdiff(names(inputs), "auto.update")])
    session$flushReact()
    session$setInputs(auto.update = inputs$auto.update, stat.pairs = "Healthy vs Disease")
    session$flushReact()
}

test_that("the module builds a figure over the summarised frequencies", {
    df <- .freq_fixture()

    shiny::testServer(
        dittoViz_freqPlotServer,
        args = list(id = "freq", data = shiny::reactive(df)),
        {
            do.call(session$setInputs, .freq_inputs())
            session$flushReact()

            fig <- generate_freqPlot()
            expect_s3_class(fig, "plotly")

            # The figure carries the frequency table, not the 120 input rows, so
            # the source download built from it is the data actually plotted.
            src <- as.data.frame(plotly::plotly_data(fig))
            expect_equal(nrow(src), 18)
            expect_true(all(c("label", "grouping", "count", "percent") %in% names(src)))
            expect_false("cell_id" %in% names(src))
            summ <- .freq_summary(df, var = "cell_type", sample.by = "sample", group.by = "condition")
            expect_equal(sort(src$percent), sort(summ$percent))
        }
    )
})


test_that("the module builds every plot type and both scales", {
    df <- .freq_fixture()

    # One session each: the mock session never echoes the controls the server
    # updates, so a second variant in the same session would wait on them. On
    # CRAN, the ridge plot and the count scale only.
    for (variant in .cran_cases(list(
        list(plots = "vlnplot"),
        list(plots = "ridgeplot"),
        list(plots = c("boxplot", "jitter"), scale = "count"),
        list(plots = c("vlnplot", "jitter"), max.normalize = TRUE)
    ), keep = c(2, 3))) {
        shiny::testServer(
            dittoViz_freqPlotServer,
            args = list(id = "freq", data = shiny::reactive(df)),
            {
                do.call(session$setInputs, do.call(.freq_inputs, variant))
                session$flushReact()
                expect_s3_class(suppressWarnings(generate_freqPlot()), "plotly")
            }
        )
    }
})

test_that("enabled statistics add brackets drawn from the frequency table", {
    df <- .freq_fixture()

    shiny::testServer(
        dittoViz_freqPlotServer,
        args = list(id = "freq", data = shiny::reactive(df)),
        {
            .freq_settle(session, .freq_inputs(stats.enabled = TRUE, stat.hide.ns = FALSE))

            fig <- generate_freqPlot()
            expect_s3_class(fig, "plotly")
            # Added after the axis styling, the brackets must still be inside the
            # built axes (the styling used to put back the pre-bracket range).
            expect_brackets_within_axes(fig, min.count = 3)

            # One comparison per facet, never pooled: the tests are forced
            # per-facet because frequencies of different levels are not
            # comparable quantities.
            stats_df <- last_stats_df()
            expect_s3_class(stats_df, "data.frame")
            expect_equal(nrow(stats_df), 3)
            expect_setequal(unique(as.character(stats_df$facet_level)), c("T", "B", "Mono"))

            # The tests run on the per-sample frequencies, so each group
            # contributes its three samples rather than its sixty input rows.
            summ <- .freq_summary(df, var = "cell_type", sample.by = "sample",
                group.by = "condition")
            for (lvl in c("T", "B", "Mono")) {
                panel <- summ[summ$label == lvl, ]
                direct <- stats::t.test(percent ~ grouping, data = panel)$p.value
                reported <- stats_df$p.value[as.character(stats_df$facet_level) == lvl]
                expect_equal(reported, direct, tolerance = 1e-8)
            }

            # Turning statistics off drops them from the source download too.
            expect_s3_class(session$returned()$stats, "data.frame")
            session$setInputs(stats.enabled = FALSE)
            session$flushReact()
            expect_null(session$returned()$stats)
        }
    )
})

test_that("under a free y scale each frequency panel's brackets sit on its own data", {
    df <- .freq_fixture()

    shiny::testServer(
        dittoViz_freqPlotServer,
        args = list(id = "freq", data = shiny::reactive(df)),
        {
            .freq_settle(session, .freq_inputs(stats.enabled = TRUE, split.adjust = "free_y"))

            built <- expect_brackets_within_axes(generate_freqPlot(), min.count = 3)
            # Each panel keeps its own range rather than one pinned by the limits.
            y_axes <- grep("^yaxis[0-9]*$", names(built$x$layout), value = TRUE)
            ranges <- lapply(y_axes, function(a) unlist(built$x$layout[[a]]$range))
            expect_gt(length(unique(lapply(ranges, round, 3))), 1)
        }
    )
})

test_that("a frequency plot with a ridge plot tests but draws no brackets", {
    df <- .freq_fixture()

    shiny::testServer(
        dittoViz_freqPlotServer,
        args = list(id = "freq", data = shiny::reactive(df)),
        {
            # Named palettes miss dittoViz's ridge fill column, which warns; not under test.
            suppressWarnings(.freq_settle(
                session, .freq_inputs(stats.enabled = TRUE, plots = c("boxplot", "ridgeplot"))
            ))

            built <- plotly::plotly_build(suppressWarnings(generate_freqPlot()))
            brackets <- Filter(function(s) identical(s$type, "line") && .data_ref(s$yref), built$x$layout$shapes)
            expect_length(brackets, 0)
            expect_equal(nrow(last_stats_df()), 3)
        }
    )
})


test_that("annotations label points by sample", {
    df <- .freq_fixture()

    shiny::testServer(
        dittoViz_freqPlotServer,
        args = list(id = "freq", data = shiny::reactive(df)),
        {
            do.call(session$setInputs, .freq_inputs(
                annotate.by = "sample", highlight.points = "s1"
            ))
            session$flushReact()

            fig <- generate_freqPlot()
            expect_s3_class(fig, "plotly")

            # A label is added for the highlighted sample in each facet, on top of
            # the facet strip labels rather than replacing them.
            annos <- fig$x$layout$annotations
            texts <- vapply(annos, function(a) a$text %||% "", character(1))
            expect_true(any(texts == "s1"))
            expect_true(any(texts %in% c("T", "B", "Mono")))
        }
    )
})


# --- 7. The bundled example data --------------------------------------------


test_that("the bundled example dataset has samples nested inside groups", {
    df <- example_composition

    # This is the shape freqPlot() needs and that no other bundled dataset has;
    # without it the demo opens on a single point per group.
    expect_true(.freq_maps_one_per(df$sample, df$condition))
    expect_true(.freq_maps_one_per(df$sample, df$batch))
    expect_equal(length(unique(df$sample)), 12)

    # Batch is crossed with condition rather than confounded with it, so it is a
    # usable color.by that does not simply restate the grouping.
    per_sample <- unique(df[, c("sample", "condition", "batch")])
    expect_equal(as.vector(table(per_sample$condition, per_sample$batch)), rep(3, 4))

    summ <- .freq_summary(df, var = "cell_type", sample.by = "sample", group.by = "condition")
    # Six samples per group in every facet, so the boxes have real spread.
    expect_equal(nrow(summ), 12 * length(unique(df$cell_type)))
    expect_true(all(table(summ$grouping, summ$label) == 6))

    # The showcase opens on exactly that pairing, which the Sample By control offers.
    defaults <- .module_showcase()$freq$defaults
    expect_true(defaults$sample.by %in% .freq_sample_choices(df, defaults$group.by))
})


# --- 8. The figure the module builds -----------------------------------------


test_that("a named palette reaches the fill for every plot type", {
    df <- .freq_fixture()
    pal <- c(Healthy = "#FF0000", Disease = "#0000FF")

    for (plots in list("boxplot", "vlnplot", "ridgeplot", c("boxplot", "jitter"))) {
        p <- suppressWarnings(dittoViz::freqPlot(
            df, var = "cell_type", sample.by = "sample", group.by = "condition",
            plots = plots, color.panel = pal, colors = seq_along(pal)
        ))
        built <- suppressWarnings(ggplot2::ggplot_build(p))
        fills <- unique(unlist(lapply(built$data, function(d) {
            if ("fill" %in% names(d)) d$fill else NULL
        })))
        fills <- fills[!is.na(fills)]

        # Names match the fill column's levels, so the mapping survives rather
        # than silently dropping every group to grey.
        expect_true(all(fills %in% unname(pal)), info = paste(plots, collapse = "+"))
        expect_setequal(fills, unname(pal))
    }
})

test_that("the Group Order input sets the x order of every freqPlot panel", {
    df <- .freq_fixture()
    shiny::testServer(
        dittoViz_freqPlotServer,
        args = list(id = "freq", data = shiny::reactive(df)),
        {
            do.call(session$setInputs, .freq_inputs())
            session$flushReact()
            default <- level_order_choices(df, "condition")
            session$setInputs(x.order = rev(default))
            orders <- .panel_x_orders(suppressWarnings(generate_freqPlot()))
            expect_gt(length(orders), 0)
            for (o in orders) {
                expect_equal(o, rev(default))
            }
        }
    )
})

test_that("Group By and Color By offer every column but the one in Frequency Of (#453)", {
    sent <- list()
    local_mocked_bindings(update_viz_select = function(session, inputId, choices = NULL, selected = NULL, ...) {
        sent[[inputId]] <<- list(choices = choices, selected = selected)
    })
    shiny::testServer(
        dittoViz_freqPlotServer,
        args = list(id = "freq", data = shiny::reactive(example_composition)),
        {
            suppressWarnings(do.call(session$setInputs, .freq_inputs(var = "condition", group.by = "cell_type")))
            suppressWarnings(session$setInputs(var = "cell_type"))
            # The group that is now the frequency variable has to move.
            expect_setequal(sent$group.by$choices, c("condition", "sample", "batch"))
            expect_true(sent$group.by$selected %in% sent$group.by$choices)
            expect_setequal(sent$color.by$choices, c("", "condition", "sample", "batch"))

            # A Reset sends its own selection, which the echo of `var` leaves alone.
            suppressWarnings(session$setInputs(reset = 1))
            sent <<- list()
            suppressWarnings(session$setInputs(var = "sample", group.by = "condition"))
            expect_null(sent$group.by)
        }
    )
})

test_that("an NA in the grouping column is reported rather than leaving the plot blank (#454)", {
    d <- example_composition
    d$condition[d$sample == "P01"] <- NA
    shiny::testServer(dittoViz_freqPlotServer, args = list(id = "freq", data = shiny::reactive(d)), {
        suppressWarnings(do.call(session$setInputs, .freq_inputs()))
        expect_error(suppressWarnings(generate_freqPlot()), "NAs. Offending column: condition")
    })
})
