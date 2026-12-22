# Axis titles are anchored to the edge of the plot area and pushed out by a pixel
# shift the depth of the tick labels there, so their distance from the tick
# labels does not change with the size the plot is drawn at (see .place_titles()).

.placement_input <- function(...) {
    utils::modifyList(list(
        title.font.size = 20, title.font.family = "Arial", title.font.color = "#000000",
        axis.title.horizontal.position = 0.5, axis.title.font.size = 16,
        axis.title.font.family = "Arial", axis.title.font.color = "#000000",
        facet.title.font.size = 14, facet.title.font.family = "Arial", facet.title.font.color = "#000000",
        axis.tickfont.size = 12, axis.tickfont.family = "Arial", axis.tickfont.color = "#000000",
        axis.tickangle.x = 0, axis.tickangle.y = 0, axis.ticks = "outside",
        axis.tickcolor = "#000000", axis.ticklen = 5, axis.tickwidth = 1,
        show.grid.x = TRUE, show.grid.y = TRUE, grid.color = "#CCCCCC",
        download.format = "svg", legend.text.size = 12, legend.title.size = 14
    ), list(...))
}

# `p` is a ggplot or a figure already converted: plotly::ggplotly() passes a
# plotly figure through, and the styling returns a copy, so a test styling one
# plot several ways converts it once.
.styled <- function(p, ..., facet.by = NULL, title_y = NULL) {
    suppressWarnings(apply_uniform_styling(plotly::ggplotly(p), .placement_input(...),
        isolate_fn = identity, facet.by = facet.by, title_y = title_y
    ))
}

# A value built on first use and returned from then on.
.once <- function(build) {
    value <- NULL
    function() {
        if (is.null(value)) value <<- build()
        value
    }
}

# The converted figures more than one test styles.
.scatter_fig <- .once(function() {
    suppressWarnings(plotly::ggplotly(ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point()))
})
.cyl_facet_fig <- .once(function() {
    suppressWarnings(plotly::ggplotly(
        ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point() + ggplot2::facet_wrap(~cyl)
    ))
})

# The x and y axis title annotations of a figure.
.titles <- function(fig) {
    anns <- Filter(function(a) identical(a$annotationType, "axis"), fig$x$layout$annotations)
    is_y <- vapply(anns, function(a) identical(a$textangle, -90), logical(1))
    list(x = anns[!is_y][[1]], y = anns[is_y][[1]])
}

.dept <- data.frame(
    dept = rep(c("Engineering", "Operations", "Marketing"), each = 4),
    salary = c(61, 72, 80, 95, 55, 60, 66, 70, 58, 64, 75, 81) * 1000
)

test_that("single-panel axis titles sit a pixel shift beyond the tick labels", {
    fig <- .styled(.scatter_fig())
    t <- .titles(fig)

    expect_equal(c(t$x$x, t$x$y), c(0.5, 0))
    expect_identical(t$x$yanchor, "top")
    expect_equal(t$x$yshift, -(VizModules:::.tick_label_extent(fig, "xaxis") + 6))

    expect_equal(c(t$y$x, t$y$y), c(0, 0.5))
    expect_identical(t$y$xanchor, "right")
    expect_equal(t$y$xshift, -(VizModules:::.tick_label_extent(fig, "yaxis") + 6))
    expect_lt(t$y$xshift, -(5 + 3)) # past the ticks and plotly's label gap
})

test_that("the shift follows the tick labels as styled", {
    p <- suppressWarnings(plotly::ggplotly(
        ggplot2::ggplot(.dept, ggplot2::aes(dept, salary)) + ggplot2::geom_boxplot()
    ))
    base <- .titles(.styled(p))

    # Larger tick labels push both titles further out.
    big <- .titles(.styled(p, axis.tickfont.size = 24))
    expect_lt(big$y$xshift, base$y$xshift)
    expect_lt(big$x$yshift, base$x$yshift)

    # Long category labels turned 45 or 90 degrees reach further down than flat ones.
    turned <- .titles(.styled(p, axis.tickangle.x = 45))
    upright <- .titles(.styled(p, axis.tickangle.x = 90))
    expect_lt(turned$x$yshift, base$x$yshift - 20)
    expect_lt(upright$x$yshift, turned$x$yshift)

    # Ticks drawn inside the plot area no longer count.
    inside <- .titles(.styled(p, axis.ticks = "inside"))
    expect_equal(inside$y$xshift, base$y$xshift + 5)

    # Wider fonts reach further than Arial.
    expect_lt(.titles(.styled(p, axis.tickfont.family = "Verdana"))$y$xshift, base$y$xshift)
})

test_that("faceted titles sit beside the leftmost column and below the bottom row", {
    p <- suppressWarnings(plotly::ggplotly(
        ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point() + ggplot2::facet_wrap(~cyl, nrow = 2)
    ))
    fig <- .styled(p, facet.by = "cyl")
    t <- .titles(fig)
    lay <- fig$x$layout

    ys <- grep("^yaxis[0-9]*$", names(lay), value = TRUE)
    expect_equal(t$y$x, 0)
    expect_equal(t$y$y, mean(range(unlist(lapply(ys, function(a) lay[[a]]$domain)))))
    expect_equal(t$x$y, min(unlist(lapply(ys, function(a) lay[[a]]$domain))))
    expect_identical(t$y$xanchor, "right")

    # The shift comes from the restyled tick labels, not ggplotly's own estimate.
    expect_equal(t$y$xshift, -(VizModules:::.tick_label_extent(fig, "yaxis") + 6))
    big <- .titles(.styled(p, facet.by = "cyl", axis.tickfont.size = 24))
    expect_lt(big$y$xshift, t$y$xshift)
    expect_lt(big$x$yshift, t$x$yshift)
})

test_that("with free scales, only the leftmost column's tick labels move the y title", {
    d <- data.frame(g = rep(c("A", "B"), each = 5), x = rep(1:5, 2), y = c(1:5, (1:5) * 1e6))
    p <- ggplot2::ggplot(d, ggplot2::aes(x, y)) + ggplot2::geom_point() +
        ggplot2::facet_wrap(~g, ncol = 2, scales = "free_y")
    fig <- .styled(p, facet.by = "g")
    left <- VizModules:::.tick_label_extent(fig, "yaxis")
    expect_gt(VizModules:::.tick_label_extent(fig, "yaxis2"), left)
    expect_equal(.titles(fig)$y$xshift, -(left + 6))
})

test_that("axes plotly labels itself get an estimate from their range or categories", {
    fig <- plotly::plot_ly(mtcars, x = ~wt, y = ~ mpg * 1000, type = "scatter", mode = "markers")
    fig <- axis_titles_as_annotations(plotly::layout(fig, xaxis = list(title = "wt"), yaxis = list(title = "mpg")))
    labels <- VizModules:::.axis_tick_labels(fig, "yaxis")
    expect_gt(length(labels), 1)
    expect_true(all(grepl("k$", labels)))
    expect_true(is.finite(.titles(fig)$y$xshift) && .titles(fig)$y$xshift < 0)

    cats <- plotly::plot_ly(x = c("alpha", "beta", "gamma"), y = 1:3, type = "bar")
    expect_equal(VizModules:::.axis_tick_labels(plotly::plotly_build(cats), "xaxis"), c("alpha", "beta", "gamma"))
})

test_that("apply_render_margins widens a margin too narrow for its title, and only then", {
    fig <- plotly::plot_ly(mtcars, x = ~wt, y = ~mpg, type = "scatter", mode = "markers")
    fig <- axis_titles_as_annotations(plotly::layout(fig, xaxis = list(title = "wt"), yaxis = list(title = "mpg")))
    room <- fig$x$.vizmodules_room

    narrow <- apply_render_margins(fig, list(margin.t = 5, margin.b = 5, margin.l = 5, margin.r = 7))
    m <- narrow$x$layout$margin
    expect_equal(c(m$l, m$b), ceiling(c(room$l, room$b)))
    expect_equal(c(m$t, m$r), c(5, 7)) # nothing above or right of this plot
    expect_null(narrow$x$.vizmodules_room)

    wide <- apply_render_margins(fig, list(margin.l = 500, margin.b = NA))$x$layout$margin
    expect_equal(c(wide$l, wide$b), c(500, ceiling(room$b)))

    # Any side can be asked for room, the right one included.
    fig <- VizModules:::.add_room(fig, r = 61.2, t = 3)
    m <- apply_render_margins(fig, list(margin.t = 40, margin.r = 30))$x$layout$margin
    expect_equal(c(m$t, m$r), c(40, 62))
})

test_that("the margin inputs default to 40 pixels at the top and 30 elsewhere", {
    html <- as.character(uniform_plotly_inputs_ui(shiny::NS("p")))
    value <- function(id) {
        tag <- regmatches(html, regexpr(sprintf("id=\"p-%s\"[^>]*", id), html))
        as.numeric(sub(".*value=\"([0-9]+)\".*", "\\1", tag))
    }
    expect_equal(vapply(c("margin.t", "margin.b", "margin.l", "margin.r"), value, numeric(1)),
        c(margin.t = 40, margin.b = 30, margin.l = 30, margin.r = 30))
})

test_that("pie, radar, and parallel coordinates titles sit above their outer labels, which get the room they need", {
    m <- list(margin.t = 40, margin.b = 30, margin.l = 30, margin.r = 30)
    sbr <- stats::aggregate(revenue ~ region, example_sales, sum)
    figs <- list(
        pie = piePlot(sbr, labels = "region", values = "revenue", title.text = "Revenue"),
        radar = suppressWarnings(radarPlot(example_skills, theta = "category", r = "value", group = "player",
            title.text = "Skills")),
        parcoords = parallelCoordinatesPlot(example_sales, dimensions = c("region", "units", "profit"),
            title.text = "Sales")
    )
    for (nm in names(figs)) {
        fig <- figs[[nm]]
        room <- fig$x$.vizmodules_room
        title <- suppressMessages(plotly::plotly_build(fig))$x$layout$title
        expect_identical(c(title$yref, title$yanchor), c("paper", "bottom"), info = nm)
        expect_equal(title$y, 1, info = nm)
        # Raised clear of what is drawn above the plot, with the title's own height on top.
        expect_gt(room$t, title$pad$b + 18, label = nm)
        margin <- suppressMessages(apply_render_margins(fig, m))$x$layout$margin
        expect_equal(margin$t, ceiling(room$t), info = nm)
    }

    # Untitled, the room still holds a line of title, where a module plot draws the
    # placeholder to click to type one.
    untitled <- piePlot(sbr, labels = "region", values = "revenue")
    expect_equal(untitled$x$.vizmodules_room$t, figs$pie$x$.vizmodules_room$t)

    # Outside slice labels widen a pie's margins themselves.
    expect_true(plotly::plotly_build(figs$pie)$x$data[[1]]$automargin)

    # A radar's labels at the sides (Strength, Defense, Agility, Vision) need room
    # there; the top label (Speed) raises the title.
    radar <- figs$radar$x$.vizmodules_room
    expect_gt(min(radar$l, radar$r), VizModules:::.text_width_px("Vision", 12))
    expect_gt(suppressMessages(plotly::plotly_build(figs$radar))$x$layout$title$pad$b, 10 + 12)

    # The first parallel coordinates axis has its tick labels on its left.
    pc <- figs$parcoords$x$.vizmodules_room
    expect_gt(pc$l, VizModules:::.text_width_px("International", 10, "Arial") + 4)
    # Building a parcoords figure drops a queued top margin, so the margins are
    # written into the built figure, where they stay.
    margin <- apply_render_margins(figs$parcoords, m)
    expect_true(isTRUE(margin$x$.vizmodules_built))
    expect_equal(VizModules:::.ensure_built(margin)$x$layout$margin$t, ceiling(pc$t))
})

test_that("a radar plot's labels need room on the sides they face", {
    reach <- VizModules:::.radar_label_reach
    # Four categories, clockwise from the top: top, right, bottom, left.
    r <- reach(c("north", "east", "south", "west"))
    expect_equal(c(r$t, r$b), rep(8 + 1.3 * 12, 2))
    expect_equal(c(r$l, r$r), 8 + c(VizModules:::.text_width_px("west", 12), VizModules:::.text_width_px("east", 12)))
    # Counterclockwise, east and west swap sides.
    r <- reach(c("north", "east", "south", "west"), direction = "counterclockwise")
    expect_equal(r$r, 8 + VizModules:::.text_width_px("west", 12))
    # Turned a quarter, no label faces the top or bottom.
    expect_equal(reach(c("a", "b"), rotation = 0)[c("t", "b")], list(t = 0, b = 0))
})

test_that("the main title sits above the plot area, and above any facet strips", {
    p <- .scatter_fig()
    title <- .styled(p)$x$layout$title
    expect_identical(title$yref, "paper")
    expect_equal(title$y, 1)
    expect_identical(title$yanchor, "bottom")
    expect_equal(title$pad$b, 10)

    faceted <- .styled(.cyl_facet_fig(), facet.by = "cyl")
    expect_gt(faceted$x$layout$title$pad$b, 10 + 14) # the strips, in 14 px text
    expect_gt(faceted$x$.vizmodules_room$t, 14)

    # A numeric title_y keeps the title at that fraction of the figure's height.
    legacy <- .styled(p, title_y = 0.95)$x$layout$title
    expect_equal(legacy$y, 0.95)
    expect_identical(legacy$yanchor, "top")
    expect_null(legacy$yref)
})

test_that("placing a figure's titles again changes nothing", {
    figs <- list(single = .styled(.scatter_fig()), faceted = .styled(.cyl_facet_fig(), facet.by = "cyl"))
    for (nm in names(figs)) {
        fig <- figs[[nm]]
        again <- VizModules:::.place_titles(fig)
        expect_identical(again$x$layout, fig$x$layout, info = nm)
        expect_identical(again$x$.vizmodules_room, fig$x$.vizmodules_room, info = nm)
    }
})

test_that("tick label widths follow the font's character widths", {
    w <- VizModules:::.text_width_px
    expect_gt(w("WWW", 12), w("iii", 12))
    expect_equal(w("100000", 10), 6 * 0.556 * 10)
    expect_equal(w("abc", 10, "Courier New"), 3 * 0.6 * 10)
    expect_equal(w("ab<br>abcd", 10), w("abcd", 10))
    # Superscript exponents count smaller.
    expect_lt(w("1.5×10<sup>5</sup>", 10), w("1.5×105", 10))
})

test_that("missing values do not make a numeric axis categorical (#395)", {
    d <- data.frame(t = 1:20, est = sqrt(1:20))
    labels <- function(d) {
        fig <- plotly::plotly_build(linePlot(d, x = "t", y = "est", palette.selection = "#66C2A5"))
        .axis_tick_labels(fig, "yaxis")
    }
    complete <- labels(d)
    for (missing in c(NA, NaN)) {
        d$est[5] <- missing
        expect_equal(labels(d), complete)
    }
})

test_that("the row strips of a facet grid take the facet title font, and room on the right (#398)", {
    p <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) +
        ggplot2::geom_point() +
        ggplot2::facet_grid(am ~ cyl)
    out <- .styled(p, facet.title.font.size = 30, facet.title.font.color = "#FF0000", facet.by = c("am", "cyl"))
    strips <- Filter(function(a) a$text %in% c("0", "1", "4", "6", "8"), out$x$layout$annotations)
    expect_length(strips, 5)
    expect_true(all(vapply(strips, function(a) a$font$size == 30 && a$font$color == "#FF0000", NA)))
    expect_gt(out$x$.vizmodules_room$r, 30)
})

test_that("string titles of a native figure survive the styling (#394)", {
    native <- plotly::plot_ly(mtcars, x = ~wt, y = ~mpg, type = "scatter", mode = "markers")
    axis_titles <- function(out) {
        anns <- Filter(function(a) identical(a$annotationType, "axis"), out$x$layout$annotations)
        vapply(anns, function(a) a$text, "")
    }
    # Default axis titles, then ones queued with layout(), then ones already built.
    expect_setequal(axis_titles(.styled(native)), c("wt", "mpg"))
    titled <- plotly::layout(native, title = "Main", xaxis = list(title = "Weight"), yaxis = list(title = "MPG"))
    for (fig in list(titled, plotly::plotly_build(titled))) {
        out <- plotly::plotly_build(.styled(fig, title.font.size = 31))
        expect_identical(out$x$layout$title$text, "Main")
        expect_equal(out$x$layout$title$font$size, 31)
        expect_setequal(axis_titles(out), c("Weight", "MPG"))
    }

    # The axis styling step keeps them on its own too.
    alone <- apply_subplot_axis_styling(titled, list(title = list(font = list(size = 9))), list())
    expect_identical(plotly::plotly_build(alone)$x$layout$xaxis$title$text, "Weight")
})

test_that("a facet grid's blank axis titles take no margin room when styled (#394)", {
    p <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) +
        ggplot2::geom_point() +
        ggplot2::facet_wrap(~cyl)
    layout <- plotly::plotly_build(.styled(p, facet.by = "cyl"))$x$layout
    # plotly reserves room for a title whose text is "", but not for one without text.
    for (axis in grep("^[xy]axis", names(layout), value = TRUE)) {
        expect_null(layout[[axis]]$title$text, info = axis)
    }
})
