set.seed(42)

test_df <- data.frame(
    group = rep(c("A", "B", "C"), each = 20),
    value = c(rnorm(20, 5), rnorm(20, 8), rnorm(20, 5)),
    facet = rep(c("F1", "F2"), 30),
    color = rep(c("red", "blue"), 30),
    stringsAsFactors = FALSE
)

# One pre-computed comparison, for tests of how results are drawn.
.one_pair <- function(p = 0.01, signif = "**") {
    data.frame(
        group1 = "A", group2 = "B", p.value = p, p.adj = p, p.signif = signif,
        test = "wilcox.test", facet_level = NA_character_, x_level = NA_character_,
        stringsAsFactors = FALSE
    )
}

# ─── compute_pairwise_stats ─────────────────────────────────────────────────

test_that("compute_pairwise_stats runs pairwise and omnibus tests", {
    # The same tests run directly, on A vs B, A vs C and B vs C in turn.
    values <- split(test_df$value, test_df$group)
    pairwise <- function(fn) {
        c(fn(values$A, values$B)$p.value, fn(values$A, values$C)$p.value, fn(values$B, values$C)$p.value)
    }
    cases <- list(
        wilcox.test = list(rows = 3, omnibus = FALSE, p = pairwise(stats::wilcox.test)),
        t.test = list(rows = 3, omnibus = FALSE, p = pairwise(stats::t.test)),
        kruskal.test = list(rows = 1, omnibus = TRUE, p = stats::kruskal.test(value ~ group, test_df)$p.value),
        anova = list(rows = 1, omnibus = TRUE, p = summary(stats::aov(value ~ group, test_df))[[1]][["Pr(>F)"]][1])
    )
    for (test in names(cases)) {
        result <- compute_pairwise_stats(df = test_df, x = "group", y = "value", test = test)
        expect_true(all(c("group1", "group2", "p.value", "p.adj", "p.signif",
            "test", "facet_level", "x_level") %in% names(result)), info = test)
        # C(3, 2) = 3 pairs, or one overall result.
        expect_equal(nrow(result), cases[[test]]$rows, info = test)
        expect_true(all(result$test == test), info = test)
        if (cases[[test]]$omnibus) expect_equal(result$group1, "all", info = test)
        expect_equal(result$p.value, cases[[test]]$p, info = test)
    }
})

test_that("compute_pairwise_stats applies p-value adjustment", {
    result <- compute_pairwise_stats(
        df = test_df, x = "group", y = "value",
        test = "wilcox.test", p.adjust.method = "bonferroni"
    )
    # The method asked for, not the default (Holm), which gives other values here.
    expect_equal(result$p.adj, stats::p.adjust(result$p.value, "bonferroni"))
})

test_that("compute_pairwise_stats respects specific pairs", {
    result <- compute_pairwise_stats(
        df = test_df, x = "group", y = "value",
        test = "wilcox.test",
        pairs = list(c("A", "B"))
    )
    expect_equal(nrow(result), 1)
    expect_equal(result$group1, "A")
    expect_equal(result$group2, "B")
})

test_that("compute_pairwise_stats tests per facet, or across them", {
    per <- compute_pairwise_stats(
        df = test_df, x = "group", y = "value",
        test = "wilcox.test", facet.by = "facet", per.facet = TRUE
    )
    # 3 pairs * 2 facets = 6 rows
    expect_equal(nrow(per), 6)
    expect_true(all(c("F1", "F2") %in% per$facet_level))

    across <- compute_pairwise_stats(
        df = test_df, x = "group", y = "value",
        test = "wilcox.test", facet.by = "facet", per.facet = FALSE
    )
    expect_equal(nrow(across), 3)
    expect_true(all(is.na(across$facet_level)))
})

test_that("compute_pairwise_stats with group.by nests within x-levels", {
    result <- compute_pairwise_stats(
        df = test_df, x = "group", y = "value",
        test = "wilcox.test", group.by = "color"
    )
    # 3 x-levels * 1 pair (red vs blue) = 3 rows
    expect_equal(nrow(result), 3)
    expect_true(all(!is.na(result$x_level)))
})

test_that("compute_pairwise_stats returns empty df for single group", {
    single <- test_df[test_df$group == "A", ]
    result <- compute_pairwise_stats(
        df = single, x = "group", y = "value", test = "wilcox.test"
    )
    expect_equal(nrow(result), 0)
})

test_that("compute_pairwise_stats sig.threshold affects p.signif", {
    result <- compute_pairwise_stats(
        df = test_df, x = "group", y = "value",
        test = "wilcox.test", sig.threshold = 1.0
    )
    # With threshold of 1.0, nothing should be "ns"
    expect_true(all(result$p.signif != "ns"))
})

test_that("compute_pairwise_stats paired test works", {
    # Equal-sized groups for paired test
    paired_df <- data.frame(
        group = rep(c("A", "B"), each = 10),
        value = c(rnorm(10, 5), rnorm(10, 8)),
        stringsAsFactors = FALSE
    )
    result <- compute_pairwise_stats(
        df = paired_df, x = "group", y = "value",
        test = "t.test", paired = TRUE
    )
    expect_equal(nrow(result), 1)
    # The paired test's p-value, which differs from the unpaired one.
    paired <- stats::t.test(paired_df$value[1:10], paired_df$value[11:20], paired = TRUE)
    expect_equal(result$p.value, paired$p.value)
})

# ─── generate_pair_strings / parse_pair_strings ─────────────────────────────

test_that("generate_pair_strings offers x pairs, or group.by pairs, and none for one level", {
    result <- generate_pair_strings(test_df, "group")
    expect_equal(length(result), 3) # C(3,2) = 3
    expect_true(all(grepl(" vs ", result)))

    # With group.by, the pairs are between its levels: red vs blue.
    expect_equal(length(generate_pair_strings(test_df, "group", group.by = "color")), 1)

    expect_equal(length(generate_pair_strings(test_df[test_df$group == "A", ], "group")), 0)
})

test_that("parse_pair_strings splits 'A vs B' strings, and returns NULL for nothing", {
    expect_equal(parse_pair_strings(c("A vs B", "B vs C")), list(c("A", "B"), c("B", "C")))
    expect_null(parse_pair_strings(NULL))
    expect_null(parse_pair_strings(character(0)))
    expect_null(parse_pair_strings(""))
})

# ─── create_stat_annotations ────────────────────────────────────────────────

test_that("create_stat_annotations builds brackets, or nothing for no results", {
    stats_df <- compute_pairwise_stats(
        df = test_df, x = "group", y = "value", test = "wilcox.test"
    )
    result <- create_stat_annotations(
        stats_df = stats_df, fig = NULL, df = test_df,
        x = "group", y = "value"
    )
    # One label and one capped bracket (three segments) per comparison, above the data.
    expect_length(result$annotations, 3)
    expect_length(result$shapes, 9)
    expect_gt(result$y.max, max(test_df$value))

    empty <- create_stat_annotations(
        stats_df = NULL, fig = NULL, df = test_df,
        x = "group", y = "value"
    )
    expect_equal(length(empty$annotations), 0)
    expect_equal(length(empty$shapes), 0)
    expect_null(empty$y.max)
})

test_that("create_stat_annotations draws capped or flat brackets, and hides non-significant ones", {
    shapes <- function(stats_df, ...) {
        length(create_stat_annotations(
            stats_df = stats_df, fig = NULL, df = test_df, x = "group", y = "value", ...
        )$shapes)
    }
    # Capped style: 3 shapes per bracket (left tick, horizontal, right tick); flat: 1.
    expect_equal(shapes(.one_pair(), bracket.style = "capped"), 3)
    expect_equal(shapes(.one_pair(), bracket.style = "flat"), 1)

    # A comparison above the threshold is dropped under hide.ns, and kept without it.
    expect_equal(shapes(.one_pair(p = 0.5, signif = "ns"), hide.ns = TRUE, sig.threshold = 0.05), 0)
    expect_equal(shapes(.one_pair(p = 0.5, signif = "ns"), hide.ns = FALSE, sig.threshold = 0.05), 3)
})

test_that("create_stat_annotations labels brackets with symbols or p-values", {
    label <- function(stats_df, display) {
        create_stat_annotations(
            stats_df = stats_df, fig = NULL, df = test_df, x = "group", y = "value", display = display
        )$annotations[[1]]$text
    }
    expect_equal(label(.one_pair(0.001, "***"), "symbol"), "***")
    expect_equal(label(.one_pair(0.0123, "*"), "p.adj"), "0.0123")
    # A p-value that would round to zero reads as a bound, not as "0".
    expect_equal(label(.one_pair(1e-6, "****"), "p.value"), "< 0.0001")
})

test_that("create_stat_annotations includes omnibus annotation", {
    stats_df <- compute_pairwise_stats(
        df = test_df, x = "group", y = "value", test = "kruskal.test"
    )
    result <- create_stat_annotations(
        stats_df = stats_df, fig = NULL, df = test_df,
        x = "group", y = "value"
    )
    # Should have one annotation (omnibus label) and no shapes (no brackets)
    expect_equal(length(result$annotations), 1)
    expect_equal(length(result$shapes), 0)
    expect_true(grepl("Kruskal-Wallis", result$annotations[[1]]$text))
    # Uses paper coordinates
    expect_equal(result$annotations[[1]]$xref, "paper")
    expect_equal(result$annotations[[1]]$yref, "paper")
})

# ─── apply_stat_annotations ─────────────────────────────────────────────────

test_that("apply_stat_annotations appends to existing shapes and annotations and raises every y-axis", {
    fig <- list(x = list(layout = list(
        yaxis = list(range = c(0, 10)),
        yaxis2 = list(range = c(0, 10)),
        shapes = list(list(type = "rect")),
        annotations = list(list(text = "existing"))
    )))
    class(fig) <- "plotly"

    stat_result <- list(
        annotations = list(list(text = "**", x = 1.5, y = 12)),
        shapes = list(list(type = "line", x0 = 1, x1 = 2, y0 = 11, y1 = 11)),
        y.max = 13
    )

    result <- apply_stat_annotations(fig, stat_result)
    expect_equal(length(result$x$layout$shapes), 2)
    expect_equal(length(result$x$layout$annotations), 2)
    # Each panel of a faceted plot has its own y-axis; all are raised to the
    # brackets, with a small buffer below the original bottom.
    for (axis in c("yaxis", "yaxis2")) {
        expect_equal(result$x$layout[[axis]]$range[2], 13, info = axis)
        expect_true(result$x$layout[[axis]]$range[1] < 0, info = axis)
    }
})

test_that("apply_stat_annotations is a no-op for empty results", {
    fig <- list(x = list(layout = list(yaxis = list(range = c(0, 10)))))
    class(fig) <- "plotly"

    stat_result <- list(annotations = list(), shapes = list(), y.max = NULL)

    result <- apply_stat_annotations(fig, stat_result)
    expect_equal(result$x$layout$yaxis$range, c(0, 10))
})


test_that("apply_stat_annotations never lowers a requested y-axis maximum", {
    fig <- list(x = list(layout = list(yaxis = list(range = c(0, 20)))))
    class(fig) <- "plotly"
    stat_result <- list(annotations = list(), shapes = list(list(type = "line")), y.max = 8.7)

    # Turning statistics on must not undo a maximum the user chose.
    kept <- apply_stat_annotations(fig, stat_result, y.min = 0, y.max = 20)
    expect_equal(kept$x$layout$yaxis$range[2], 20)

    # ... but a maximum that would clip the brackets is raised to fit them.
    raised <- apply_stat_annotations(fig, stat_result, y.min = 0, y.max = 5)
    expect_equal(raised$x$layout$yaxis$range[2], 8.7)

    # With no maximum supplied, the figure's own top is what gets compared.
    from_fig <- apply_stat_annotations(fig, stat_result, y.min = 0)
    expect_equal(from_fig$x$layout$yaxis$range[2], 20)
})

test_that("apply_stat_annotations gives a two-ended range with no requested or existing bottom", {
    fig <- list(x = list(layout = list()))
    class(fig) <- "plotly"
    stat_result <- list(annotations = list(), shapes = list(list(type = "line")), y.max = 12, y.min = 2)

    for (y.min in list(NULL, NA)) {
        result <- apply_stat_annotations(fig, stat_result, y.min = y.min, y.max = NA)
        expect_length(result$x$layout$yaxis$range, 2)
        expect_equal(result$x$layout$yaxis$range[2], 12)
        expect_lt(result$x$layout$yaxis$range[1], 2)
    }
})

test_that("brackets added after the axis styling survive the build (#319)", {
    # The styling used to queue a copy of the whole axis, which at build time put
    # back the range from before the brackets raised it, leaving them off the plot.
    fig <- dittoViz::yPlot(example_iris, "Sepal.Length", "Species", plots = "boxplot", do.hover = TRUE)
    fig <- apply_subplot_axis_styling(fig, list(showgrid = FALSE), list(showgrid = FALSE))

    stats_df <- compute_pairwise_stats(example_iris, x = "Species", y = "Sepal.Length")
    stat_result <- create_stat_annotations(
        stats_df, fig = fig, df = example_iris, x = "Species", y = "Sepal.Length"
    )
    fig <- apply_stat_annotations(fig, stat_result)

    built <- expect_brackets_within_axes(fig, min.count = 3)
    expect_gte(built$x$layout$yaxis$range[2], stat_result$y.max)
})

test_that("create_stat_annotations measures brackets against finite values only", {
    # log10(0) is -Inf, which ggplot drops; it must not make the brackets'
    # spacing infinite.
    df <- test_df
    df$value[1] <- -Inf
    stats_df <- compute_pairwise_stats(df[is.finite(df$value), ], x = "group", y = "value")

    result <- create_stat_annotations(stats_df, fig = NULL, df = df, x = "group", y = "value")
    ys <- unlist(lapply(result$shapes, function(s) c(s$y0, s$y1)))
    expect_true(all(is.finite(ys)))
    expect_equal(result$y.min, min(df$value[is.finite(df$value)]))
    expect_true(is.finite(result$y.max))

    all_bad <- data.frame(group = c("A", "A", "B", "B"), value = c(-Inf, NaN, -Inf, NA))
    expect_null(create_stat_annotations(.one_pair(), fig = NULL, df = all_bad, x = "group", y = "value")$y.max)
})

# Two facets on very different scales, drawn with a free y scale.
.free_scale_fixture <- function() {
    set.seed(7)
    data.frame(
        grp = rep(rep(c("A", "B"), each = 10), 2),
        panel = rep(c("small", "large"), each = 20),
        value = c(rnorm(10, 5), rnorm(10, 7), rnorm(10, 500, 20), rnorm(10, 700, 20)),
        stringsAsFactors = FALSE
    )
}

test_that("under a free y scale each panel's brackets sit on that panel's own data", {
    df <- .free_scale_fixture()
    fig <- dittoViz::yPlot(
        df, "value", "grp", split.by = "panel", plots = "boxplot",
        split.adjust = list(scales = "free_y"), do.hover = TRUE
    )

    for (per.facet in c(TRUE, FALSE)) {
        stats_df <- compute_pairwise_stats(
            df, x = "grp", y = "value", facet.by = "panel", per.facet = per.facet
        )
        stat_result <- create_stat_annotations(
            stats_df, fig = fig, df = df, x = "grp", y = "value",
            facet.by = "panel", free.y = TRUE
        )

        # One range per panel, each measured against that panel's values.
        ranges <- stat_result$y.range.by.axis
        expect_length(ranges, 2)
        tops <- vapply(ranges, `[`, numeric(1), 2)
        expect_lt(min(tops), 50)
        expect_gt(max(tops), 700)

        # A bracket on the small panel sits just above its data rather than at the
        # large panel's height, and every bracket is inside its own panel's axis.
        styled <- apply_stat_annotations(fig, stat_result, y.min = 0, y.max = 1000)
        built <- expect_brackets_within_axes(styled, min.count = 2)
        axis_tops <- vapply(c("yaxis", "yaxis2"), function(a) max(unlist(built$x$layout[[a]]$range)), numeric(1))
        expect_lt(min(axis_tops), 50)
    }
})

test_that("without free.y, faceted brackets share the tallest panel's height", {
    df <- .free_scale_fixture()
    fig <- dittoViz::yPlot(df, "value", "grp", split.by = "panel", plots = "boxplot", do.hover = TRUE)
    stats_df <- compute_pairwise_stats(df, x = "grp", y = "value", facet.by = "panel")
    stat_result <- create_stat_annotations(stats_df, fig = fig, df = df, x = "grp", y = "value", facet.by = "panel")

    expect_null(stat_result$y.range.by.axis)
    heights <- unique(round(vapply(stat_result$annotations, function(a) a$y, numeric(1)), 6))
    expect_length(heights, 1)
    expect_gt(heights, max(df$value))
})

test_that("stat_bracket_y_max reserves exactly the room the brackets are drawn in", {
    df <- example_iris
    x <- "Species"
    y <- "Sepal.Length"

    stats_df <- compute_pairwise_stats(df = df, x = x, y = y, test = "wilcox.test")
    drawn_top <- function(hide.ns = FALSE, ...) {
        create_stat_annotations(
            stats_df = stats_df, fig = NULL, df = df, x = x, y = y,
            display = "symbol", hide.ns = hide.ns, ...
        )$y.max
    }

    expect_equal(
        stat_bracket_y_max(df, x = x, y = y),
        drawn_top()
    )
    # Geometry settings feed through the same formula the drawing code uses.
    expect_equal(
        stat_bracket_y_max(df, x = x, y = y, step.increase = 0.3, text.bump = 0.1),
        drawn_top(step.increase = 0.3, text.bump = 0.1)
    )
    # Hiding non-significant brackets must not leave room for ones never drawn.
    expect_equal(
        stat_bracket_y_max(df, x = x, y = y, hide.ns = TRUE),
        drawn_top(hide.ns = TRUE)
    )
    # A single explicit pair needs one level rather than two.
    expect_lt(
        stat_bracket_y_max(df, x = x, y = y, pairs = list(c("setosa", "virginica"))),
        stat_bracket_y_max(df, x = x, y = y)
    )
    expect_gt(stat_bracket_y_max(df, x = x, y = y), max(df[[y]]))
})

test_that("stat_bracket_y_max returns NULL when no brackets would be drawn", {
    df <- example_iris

    expect_null(stat_bracket_y_max(df[0, ], "Species", "Sepal.Length"))
    expect_null(stat_bracket_y_max(df, "nope", "Sepal.Length"))
    expect_null(stat_bracket_y_max(df, "Species", "nope"))
    expect_null(stat_bracket_y_max(df, "Species", ""))
    # One group leaves nothing to compare.
    expect_null(stat_bracket_y_max(df[df$Species == "setosa", ], "Species", "Sepal.Length"))
    # Omnibus tests produce a caption, not brackets.
    expect_null(stat_bracket_y_max(df, "Species", "Sepal.Length", test = "kruskal.test"))
})

test_that("the comparison layout matches what compute_pairwise_stats runs", {
    df <- example_iris

    stats_df <- compute_pairwise_stats(df = df, x = "Species", y = "Sepal.Length")
    layout <- .pairwise_layout(df, "Species", NULL, NULL)

    expect_equal(nrow(layout), nrow(stats_df))
    expect_equal(layout$group1, stats_df$group1)
    expect_equal(layout$group2, stats_df$group2)
})

test_that(".get_x_pos dodges only the groups present at that x category", {
    df <- rbind(
        data.frame(tissue = "blood", grp = c("A", "B", "C")),
        data.frame(tissue = "lung", grp = c("A", "B"))
    )
    df$grp <- factor(df$grp, levels = c("A", "B", "C"))
    x.order <- c("blood", "lung")

    pos <- function(group_label, x_level, dodge.width = 1) {
        VizModules:::.get_x_pos(
            group_label, x_level, x.order, "grp", df,
            x = "tissue", dodge.width = dodge.width
        )
    }

    # blood splits three ways...
    expect_equal(pos("A", "blood"), 1 - 1 / 3, tolerance = 1e-8)
    expect_equal(pos("B", "blood"), 1, tolerance = 1e-8)
    expect_equal(pos("C", "blood"), 1 + 1 / 3, tolerance = 1e-8)
    # ...lung only two, because C is not there. This is the #356 case: the old
    # formula used the global group count and put A/B at 1.6/2.0 instead.
    expect_equal(pos("A", "lung"), 2 - 0.25, tolerance = 1e-8)
    expect_equal(pos("B", "lung"), 2 + 0.25, tolerance = 1e-8)

    # dodge.width scales the offsets, as position_dodge() does.
    expect_equal(pos("A", "lung", dodge.width = 0.5), 2 - 0.125, tolerance = 1e-8)

    # Without a grouping column the label is an x category itself.
    expect_equal(
        VizModules:::.get_x_pos("lung", NA_character_, x.order, NULL, df),
        2
    )
})

# Two x categories, the second without group C.
.absent_group_fixture <- function(seed) {
    withr::with_seed(seed, {
        d <- rbind(
            data.frame(tissue = "blood", grp = rep(c("A", "B", "C"), each = 6)),
            data.frame(tissue = "lung", grp = rep(c("A", "B"), each = 6))
        )
        d$val <- rnorm(nrow(d))
        d$tissue <- factor(d$tissue, levels = c("blood", "lung"))
        d$grp <- factor(d$grp, levels = c("A", "B", "C"))
        d
    })
}

test_that(".get_x_pos agrees with the positions .align_box_positions uses", {
    df <- .absent_group_fixture(7)

    fig <- plotly::ggplotly(plotthis::BoxPlot(
        df,
        x = "tissue", y = "val", group_by = "grp"
    ))
    aligned <- VizModules:::.align_box_positions(fig, dodge.width = 1, box.width = 0.8)

    for (trace in aligned$x$data) {
        if (is.null(trace$type) || trace$type != "box") next
        for (x_level in levels(df$tissue)) {
            expected <- VizModules:::.get_x_pos(
                trace$name, x_level, levels(df$tissue), "grp", df,
                x = "tissue", dodge.width = 1
            )
            drawn <- unique(as.numeric(trace$x))
            drawn <- drawn[round(drawn) == match(x_level, levels(df$tissue))]
            if (length(drawn) == 0) next
            expect_equal(drawn, expected, tolerance = 1e-8,
                info = sprintf("group %s at %s", trace$name, x_level)
            )
        }
    }
})

test_that("comparisons against a group absent from an x category are not drawn", {
    df <- .absent_group_fixture(3)

    # All-pairs comparisons include A vs C and B vs C at "lung", where C has no
    # data at all -- those come back with an NA p-value and no box to bracket.
    stats_df <- compute_pairwise_stats(df, x = "tissue", y = "val", group.by = "grp")
    expect_true(any(is.na(stats_df$p.adj)))

    packed <- VizModules:::.assign_bracket_levels(
        stats_df[, c("group1", "group2", "x_level", "facet_level", "p.adj", "p.signif")],
        levels(df$tissue), "grp", df, 0.025,
        x = "tissue", dodge.width = 1
    )

    expect_false(any(is.na(packed$x0_pos)))
    expect_false(any(is.na(packed$x1_pos)))
    expect_false(any(is.na(packed$y_level)))
    expect_false(any(packed$x_level == "lung" & packed$group2 == "C"))
    # The three comparisons at "blood" plus A vs B at "lung" remain.
    expect_equal(nrow(packed), 4)

    # And the whole path builds rather than erroring on the NA positions.
    fig <- dittoViz::yPlot(
        df,
        var = "val", group.by = "tissue", color.by = "grp",
        plots = c("boxplot", "jitter"), do.hover = TRUE
    )
    result <- create_stat_annotations(
        stats_df = stats_df, fig = fig, df = df, x = "tissue", y = "val",
        display = "p.adj", hide.ns = FALSE, group.by = "grp", dodge.width = 1
    )
    expect_length(result$annotations, 4)
})

test_that("default_stat_pairs selects the defaulted comparisons in either orientation", {
    offered <- c("Entry vs Mid", "Entry vs Senior", "Mid vs Senior")

    expect_equal(
        default_stat_pairs(list(stat.pairs = c("Mid vs Entry", "Mid vs Senior")), offered),
        c("Entry vs Mid", "Mid vs Senior")
    )
    # Nothing named, or nothing named that is on offer: an empty selection,
    # which tests every pair.
    expect_equal(default_stat_pairs(NULL, offered), "")
    expect_equal(default_stat_pairs(list(stat.pairs = "Lead vs Entry"), offered), "")
    expect_equal(default_stat_pairs(list(stat.pairs = "Entry vs Mid"), character(0)), "")
    expect_equal(default_stat_pairs(list(stat.pairs = 3), offered), "")
})

# ─── Grouping columns as the plots draw them ────────────────────────────────

# The categories (1, 2, ... in the order drawn) the brackets run between.
.bracket_ends <- function(res) {
    sort(unique(round(unlist(lapply(res$shapes, function(s) c(s$x0, s$x1))))))
}

test_that("brackets follow the order ggplot2 draws the categories in (#380)", {
    df <- data.frame(g = rep(c("C", "A", "B"), each = 8), y = as.numeric(1:24))
    ends <- function(df, fig = NULL, ...) {
        stats <- compute_pairwise_stats(df, "g", "y", ...)
        .bracket_ends(create_stat_annotations(stats, fig = fig, df = df, x = "g", y = "y"))
    }
    # A character column is sorted, and an unused factor level takes no position.
    expect_equal(ends(df, pairs = list(c("A", "B"))), 1:2)
    two <- df[df$g != "B", ]
    two$g <- factor(two$g, levels = c("A", "B", "C"))
    expect_equal(ends(two), 1:2)

    # plotthis keeps a character column in order of appearance, C, A, B, which the axis says.
    fig <- plotly::ggplotly(plotthis::BoxPlot(df, x = "g", y = "y"))
    expect_equal(ends(df, fig, pairs = list(c("A", "B"))), 2:3)
})

test_that("brackets sit on the categories of a native plotly axis, which count from 0 (#387)", {
    stats <- compute_pairwise_stats(example_iris, "Species", "Sepal.Length")
    fig <- plotly::plot_ly(example_iris, x = ~Species, y = ~Sepal.Length, type = "box")
    res <- create_stat_annotations(stats, fig, example_iris, "Species", "Sepal.Length")
    expect_equal(.bracket_ends(res), 0:2)
})

test_that("each panel of a free x scale has its brackets on its own categories", {
    df <- data.frame(
        g = rep(c("A", "B", "C", "B", "C"), each = 6), f = rep(c("p", "q"), c(18, 12)), y = as.numeric(1:30)
    )
    fig <- plotly::ggplotly(plotthis::BoxPlot(df, x = "g", y = "y", facet_by = "f", facet_scales = "free_x"))
    for (per.facet in c(TRUE, FALSE)) {
        stats <- compute_pairwise_stats(
            df, "g", "y", pairs = list(c("B", "C")), facet.by = "f", per.facet = per.facet
        )
        res <- create_stat_annotations(stats, fig, df, "g", "y", facet.by = "f")
        ends <- vapply(split(res$shapes, vapply(res$shapes, `[[`, "", "xref")), function(shapes) {
            range(round(unlist(lapply(shapes, function(s) c(s$x0, s$x1)))))
        }, numeric(2))
        # B and C are second and third in panel p, first and second in panel q.
        expect_equal(ends[, "x"], c(2, 3), info = per.facet)
        expect_equal(ends[, "x2"], c(1, 2), info = per.facet)
    }
})

test_that("a tibble gives the results of the data frame it holds (#382)", {
    skip_if_not_installed("tibble")
    expect_equal(
        compute_pairwise_stats(tibble::as_tibble(iris), "Species", "Sepal.Length"),
        compute_pairwise_stats(iris, "Species", "Sepal.Length")
    )
})

test_that("a row with no group takes no part in the statistics (#381, #383)", {
    before <- seq(10, 24, 2)
    after <- before + rep(1:2, 4)
    df <- data.frame(g = rep(c("before", "after"), each = 8), y = c(before, after), h = rep(c("u", "v"), 8))
    gap <- rbind(df[1:3, ], data.frame(g = NA, y = 99, h = "u"), df[4:16, ])

    paired <- compute_pairwise_stats(gap, "g", "y", test = "t.test", paired = TRUE)
    expect_equal(paired$p.value, t.test(before, after, paired = TRUE)$p.value)
    expect_equal(generate_pair_strings(gap, "g"), "before vs after")

    # First, where the NA row used to be read as an omnibus result.
    first <- gap[c(4, 1:3, 5:17), ]
    res <- create_stat_annotations(compute_pairwise_stats(first, "g", "y"), NULL, first, "g", "y")
    expect_length(res$annotations, 1)
    expect_equal(stat_bracket_y_max(first, "g", "y"), stat_bracket_y_max(first, "g", "y", pairs = list(c("before", "after"))))

    # The same for the nested grouping and for the facets.
    names(gap)[c(1, 3)] <- c("h", "g")
    expect_false(anyNA(compute_pairwise_stats(gap, "g", "y", group.by = "h")[c("group1", "group2")]))
    expect_setequal(compute_pairwise_stats(gap, "g", "y", facet.by = "h")$facet_level, c("before", "after"))
})

test_that("a p-value above sig.threshold is never starred (#384)", {
    expect_equal(.p_to_signif(c(0.0017, 0.0005, 0.00005, NA), 0.001, c("***" = 0.001, "**" = 0.01)),
        c("ns", "***", "***", "NA"))
})

test_that("a level named 'all' is compared like any other (#385)", {
    df <- data.frame(g = rep(c("all", "treated", "control"), each = 8), y = as.numeric(1:24))
    res <- create_stat_annotations(compute_pairwise_stats(df, "g", "y"), NULL, df, "g", "y", bracket.style = "flat")
    expect_length(res$shapes, 3)
    expect_length(res$annotations, 3)
})

test_that("levels containing ' vs ' survive the trip through pair strings (#385)", {
    df <- data.frame(contrast = rep(c("KO vs WT", "Het vs WT"), each = 6), lfc = c(1:6, 4:9))
    pair <- generate_pair_strings(df, "contrast")
    expect_equal(parse_pair_strings(pair, unique(df$contrast)), list(c("KO vs WT", "Het vs WT")))
    # A default names the pair in either orientation.
    expect_equal(default_stat_pairs(list(stat.pairs = "Het vs WT vs KO vs WT"), pair), pair)
    expect_equal(
        stat_bracket_headroom(df, "contrast", "lfc", input = list(stat.pairs = pair)),
        stat_bracket_y_max(df, "contrast", "lfc")
    )
})

test_that("create_stat_annotations rejects a display or bracket style it does not know (#386)", {
    draw <- function(...) create_stat_annotations(.one_pair(), NULL, test_df, "group", "value", ...)
    expect_error(draw(display = "stars"), "p.adj")
    expect_error(draw(bracket.style = "bracket"), "capped")
})
