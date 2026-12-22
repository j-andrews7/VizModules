test_that("dumbbellPlot draws a marker trace per x variable, joined row by row by one segment trace", {
    df <- data.frame(
        School = c("MIT", "Stanford", "Harvard"),
        Women = c(112, 94, 96),
        Men = c(152, 151, 165)
    )
    fig <- dumbbellPlot(
        data = df, x = c("Women", "Men"), y = "School",
        palette.selection = c("pink", "blue")
    )

    expect_s3_class(fig, "plotly")
    built <- plotly::plotly_build(fig)
    # The rows are drawn in the order of the first x variable.
    drawn <- df[order(df$Women), ]

    markers <- Filter(function(t) identical(t$mode, "markers") && !is.null(t$name), built$x$data)
    expect_equal(vapply(markers, function(t) t$name, character(1)), c("Women", "Men"))
    for (m in markers) {
        expect_equal(as.numeric(m[["x"]]), drawn[[m$name]], info = m$name)
        expect_equal(as.character(m[["y"]]), drawn$School, info = m$name)
    }
    # The axis lists the categories as the traces do, unless the layout names an order of its own.
    shown <- built$x$layout$yaxis$categoryarray
    expect_true(is.null(shown) || identical(as.character(shown), drawn$School),
        label = "the y-axis keeps the order the rows are drawn in")

    segments <- Filter(function(t) identical(t$mode, "lines"), built$x$data)
    expect_length(segments, 1)
    # One segment per row, from its first x value to its second; plotly separates them with NA.
    ends <- as.numeric(segments[[1]][["x"]])
    expect_equal(ends[!is.na(ends)], c(rbind(drawn$Women, drawn$Men)))
})

test_that("dumbbellPlot applies its segment colour, x adjustment and axis styling", {
    df <- data.frame(
        School = c("MIT", "Stanford"),
        Women = c(94, 96),
        Men = c(152, 151)
    )
    built <- suppressWarnings(plotly::plotly_build(dumbbellPlot(
        data = df, x = c("Women", "Men"), y = "School",
        palette.selection = c("pink", "blue"),
        line.colour = "#FF0000", x.adjustment = "log2", axis.showline = FALSE
    )))

    segments <- Filter(function(t) identical(t$mode, "lines"), built$x$data)
    expect_length(segments, 1)
    expect_equal(segments[[1]]$line$color, "#FF0000")

    markers <- Filter(function(t) identical(t$mode, "markers") && !is.null(t$name), built$x$data)
    expect_equal(sort(unlist(lapply(markers, `[[`, "x"))), sort(log2(c(df$Women, df$Men))))

    expect_false(built$x$layout$xaxis$showline)
})

test_that("dumbbellPlot handles axis flipping", {
    df <- data.frame(
        School = c("MIT", "Stanford"),
        Women = c(94, 96),
        Men = c(152, 151)
    )
    fig <- dumbbellPlot(
        data = df, x = c("Women", "Men"), y = "School",
        palette.selection = c("pink", "blue"),
        flip.x = TRUE, flip.y = TRUE
    )

    built <- plotly::plotly_build(fig)
    expect_equal(built$x$layout$xaxis$autorange, "reversed")
    expect_equal(built$x$layout$yaxis$autorange, "reversed")
})

# Axis-title annotations as left by axis_titles_as_annotations() / build_facet_annotations().
.axis_title_anns <- function(fig) {
    Filter(function(a) identical(a$annotationType, "axis"), fig$x$layout$annotations)
}

test_that("dumbbellPlot applies axis title font to single-panel titles (#326)", {
    df <- data.frame(
        School = c("MIT", "Stanford", "Harvard"),
        Women = c(94, 96, 112),
        Men = c(152, 151, 165)
    )
    fig <- dumbbellPlot(
        data = df, x = c("Women", "Men"), y = "School",
        palette.selection = c("pink", "blue"),
        x.title = "Value", y.title = "School",
        axis.title.font.size = 36, axis.title.font.color = "#F51313",
        axis.title.font.family = "Courier New"
    )

    built <- plotly::plotly_build(fig)
    expect_equal(built$x$layout$xaxis$title$text, "Value")
    expect_equal(built$x$layout$yaxis$title$text, "School")
    expect_equal(built$x$layout$xaxis$title$font$size, 36)
    expect_equal(built$x$layout$yaxis$title$font$color, "#F51313")

    # The module converts single-panel titles to draggable annotations; the font must survive.
    anns <- .axis_title_anns(axis_titles_as_annotations(fig))
    expect_length(anns, 2)
    for (a in anns) {
        expect_equal(a$font$size, 36)
        expect_equal(a$font$color, "#F51313")
        expect_equal(a$font$family, "Courier New")
    }
})

test_that("dumbbellPlot applies its axis title and facet title fonts to a faceted figure (#326)", {
    df <- data.frame(
        School = c("MIT", "Stanford", "Harvard", "Yale"),
        Women = c(94, 96, 112, 88),
        Men = c(152, 151, 165, 140),
        Region = c("East", "West", "East", "East")
    )
    built <- plotly::plotly_build(dumbbellPlot(
        data = df, x = c("Women", "Men"), y = "School",
        palette.selection = c("pink", "blue"), facet.by = "Region",
        x.title = "Value", y.title = "School",
        axis.title.font.size = 30, axis.title.font.color = "#0000FF",
        facet.title.font.size = 40, facet.title.font.color = "#FF0000",
        facet.title.font.family = "Courier New"
    ))

    # The shared axis titles.
    anns <- .axis_title_anns(built)
    expect_length(anns, 2)
    for (a in anns) {
        expect_equal(a$font$size, 30)
        expect_equal(a$font$color, "#0000FF")
    }

    # The panel titles. Their font is set inside the plot function: the module's later
    # annotation restyle cannot see annotations that layout() holds until build time.
    titles <- Filter(function(a) is.null(a$annotationType), built$x$layout$annotations)
    expect_length(titles, 2)
    for (a in titles) {
        expect_equal(a$font, list(size = 40, color = "#FF0000", family = "Courier New"))
    }
})

test_that("dumbbellPlot honours gridline visibility and colour on every panel", {
    df <- data.frame(
        School = c("MIT", "Stanford", "Harvard", "Yale"),
        Women = c(94, 96, 112, 88),
        Men = c(152, 151, 165, 140),
        Region = c("East", "West", "East", "East")
    )
    built <- plotly::plotly_build(dumbbellPlot(
        data = df, x = c("Women", "Men"), y = "School",
        palette.selection = c("pink", "blue"),
        show.grid.x = FALSE, grid.color = "#FF0000"
    ))
    expect_false(built$x$layout$xaxis$showgrid)
    expect_true(built$x$layout$yaxis$showgrid)
    expect_equal(built$x$layout$yaxis$gridcolor, "#FF0000")

    built_facet <- plotly::plotly_build(dumbbellPlot(
        data = df, x = c("Women", "Men"), y = "School",
        palette.selection = c("pink", "blue"), facet.by = "Region",
        show.grid.y = FALSE, grid.color = "#FF0000"
    ))
    lay <- built_facet$x$layout
    x_axes <- grep("^xaxis[0-9]*$", names(lay), value = TRUE)
    y_axes <- grep("^yaxis[0-9]*$", names(lay), value = TRUE)
    expect_true("xaxis2" %in% x_axes)
    for (a in x_axes) expect_true(lay[[a]]$showgrid)
    for (a in y_axes) expect_false(lay[[a]]$showgrid)
    for (a in c(x_axes, y_axes)) expect_equal(lay[[a]]$gridcolor, "#FF0000")
})

test_that("dumbbellPlot frames every facet panel, not just the first", {
    # The shared y axis only belongs to the first panel, so axis lines alone left
    # the others without a left/top/right edge.
    df <- data.frame(
        School = c("MIT", "Stanford", "Harvard", "Yale"),
        Women = c(94, 96, 112, 188),
        Men = c(52, 101, 165, 145),
        Grp = c("STEM", "STEM", "LA", "LA")
    )
    build <- function(...) {
        plotly::plotly_build(dumbbellPlot(
            data = df, x = c("Women", "Men"), y = "School",
            palette.selection = c("orange", "skyblue"), facet.by = "Grp", ...
        ))
    }

    built <- build()
    panels <- Filter(function(s) identical(s$type, "rect"), built$x$layout$shapes)
    expect_length(panels, 2)
    for (p in panels) {
        expect_identical(p$xref, "paper")
        expect_equal(c(p$y0, p$y1), c(0, 1))
    }
    expect_equal(c(panels[[1]]$x0, panels[[1]]$x1), built$x$layout$xaxis$domain)
    expect_equal(c(panels[[2]]$x0, panels[[2]]$x1), built$x$layout$xaxis2$domain)

    # Facet titles are centred over the panels rather than over an evenly split paper.
    titles <- Filter(function(a) is.null(a$annotationType), built$x$layout$annotations)
    expect_equal(titles[[2]]$x, mean(built$x$layout$xaxis2$domain))

    edges <- build(axis.mirror = FALSE)$x$layout$shapes
    expect_length(edges, 4)
    expect_true(all(vapply(edges, function(s) identical(s$type, "line"), logical(1))))

    expect_length(build(axis.showline = FALSE)$x$layout$shapes, 0)
})

# Colour by Y: every marker trace of a category, keyed by the category.
.dumbbell_marker_colours <- function(fig) {
    built <- plotly::plotly_build(fig)
    markers <- Filter(function(t) identical(t$mode, "markers") && !is.null(t$name), built$x$data)
    list(
        colours = vapply(markers, function(t) t$marker$color, character(1)),
        names = vapply(markers, function(t) t$name, character(1)),
        legend = vapply(markers, function(t) isTRUE(t$showlegend), logical(1))
    )
}

test_that("colouring by Y matches each category's own colour, not its sorted position", {
    # Sorting by Women puts B first, then C, then A.
    df <- data.frame(school = c("A", "B", "C"), women = c(30, 10, 20), men = c(40, 15, 25))
    pal <- c(A = "#FF0000", B = "#00FF00", C = "#0000FF")

    for (x in list(c("women", "men"), "women")) {
        m <- .dumbbell_marker_colours(suppressWarnings(dumbbellPlot(
            df, x = x, y = "school", colour.by = "Y variables", palette.selection = pal
        )))
        expect_equal(m$colours, unname(pal[m$names]), info = paste(x, collapse = "+"))
        # One legend entry per category.
        expect_setequal(m$names[m$legend], names(pal))
        expect_equal(sum(m$legend), 3)
    }

    # An unnamed palette follows the order the categories appear in the data.
    m <- .dumbbell_marker_colours(suppressWarnings(dumbbellPlot(
        df, x = c("women", "men"), y = "school", colour.by = "Y variables", palette.selection = unname(pal)
    )))
    expect_equal(m$colours, unname(pal[m$names]))
})

test_that("a Y category keeps its colour in every facet", {
    df <- data.frame(
        school = c("A", "B", "C", "A", "B", "C"),
        women = c(30, 10, 20, 5, 50, 25),
        men = c(40, 15, 25, 10, 60, 30),
        grp = rep(c("g1", "g2"), each = 3)
    )
    pal <- c(A = "#FF0000", B = "#00FF00", C = "#0000FF")
    m <- .dumbbell_marker_colours(suppressWarnings(dumbbellPlot(
        df, x = c("women", "men"), y = "school", colour.by = "Y variables",
        palette.selection = pal, facet.by = "grp"
    )))
    expect_equal(m$colours, unname(pal[m$names]))
    # Legend entries come from the first facet only.
    expect_equal(sum(m$legend), 3)
})

test_that("dumbbellPlot sizes its markers with point.size (#361)", {
    df <- data.frame(
        school = c("A", "B", "C", "A", "B", "C"),
        women = c(30, 10, 20, 5, 50, 25),
        men = c(40, 15, 25, 10, 60, 30),
        grp = rep(c("g1", "g2"), each = 3)
    )
    marker_sizes <- function(...) {
        built <- suppressWarnings(plotly::plotly_build(dumbbellPlot(
            df, x = c("women", "men"), y = "school", palette.selection = c("#FF0000", "#0000FF"), ...
        )))
        markers <- Filter(function(t) identical(t$mode, "markers") && !is.null(t$name), built$x$data)
        vapply(markers, function(t) t$marker$size, numeric(1))
    }

    for (colour.by in c("X variables", "Y variables")) {
        for (facet.by in list(NULL, "grp")) {
            info <- paste(colour.by, toString(facet.by))
            sizes <- marker_sizes(colour.by = colour.by, facet.by = facet.by, point.size = 14)
            expect_true(length(sizes) >= 2, info = info)
            expect_true(all(sizes == 14), info = info)
        }
    }
    # The default, for an unset or blank size.
    expect_true(all(marker_sizes() == 12))
    expect_true(all(marker_sizes(point.size = NA) == 12))
})

test_that("a named X palette is matched to the x variables by name", {
    df <- data.frame(school = c("A", "B"), women = c(30, 10), men = c(40, 15))
    m <- .dumbbell_marker_colours(dumbbellPlot(
        df, x = c("women", "men"), y = "school", colour.by = "X variables",
        palette.selection = c(men = "#0000FF", women = "#FF0000")
    ))
    expect_equal(m$colours[m$names == "women"], "#FF0000")
    expect_equal(m$colours[m$names == "men"], "#0000FF")
})

test_that("the dumbbellPlot module offers the shape drawing tools its Shape inputs style (#316)", {
    shiny::testServer(
        dumbbellPlotServer,
        args = list(id = "db", data = shiny::reactive(example_school_earnings)),
        {
            session$setInputs(
                x.value = c("Women", "Men"), y.value = "School", colour.by = "X variables",
                facet.by = "", facet.scales = "fixed", auto.update = TRUE, update = 0, flip.x = FALSE, flip.y = FALSE,
                legend.show = TRUE, shape.fill = "#FF000080", shape.line.color = "#0000FF",
                shape.line.width = 2, shape.linetype = "dash", shape.opacity = 0.5
            )
            suppressWarnings(session$flushReact())
            fig <- generate_dumbbellPlot()

            expect_true(all(c("drawrect", "drawcircle", "eraseshape") %in% unlist(fig$x$config$modeBarButtonsToAdd)))
            newshape <- plotly::plotly_build(fig)$x$layout$newshape
            expect_equal(newshape$fillcolor, "#FF000080")
            expect_equal(newshape$line$color, "#0000FF")
            expect_equal(newshape$line$dash, "dash")
            expect_equal(newshape$opacity, 0.5)
        }
    )
})

test_that("dumbbellPlot styles each axis's tick labels separately", {
    df <- data.frame(School = c("MIT", "Stanford"), Women = c(94, 96), Men = c(152, 151))
    layout <- suppressWarnings(plotly::plotly_build(dumbbellPlot(
        data = df, x = c("Women", "Men"), y = "School", palette.selection = c("pink", "blue"),
        axis.tickfont.size = 11, axis.tickfont.size.y = 16, axis.tickfont.color.x = "#00FF00"
    )))$x$layout
    expect_equal(c(layout$xaxis$tickfont$size, layout$yaxis$tickfont$size), c(11, 16))
    expect_equal(c(layout$xaxis$tickfont$color, layout$yaxis$tickfont$color), c("#00FF00", "black"))
})

.earnings_plot <- function(..., data = example_school_earnings, x = c("Women", "Men")) {
    dumbbellPlot(data, x = x, y = "School", palette.selection = c("#1B9E77", "#D95F02", "#7570B3", "#E7298A",
        "#66A61E", "#E6AB02"), ...)
}

test_that("dumbbellPlot draws no placeholder trace, and its y axis follows the rows (#429, #430)", {
    schools <- example_school_earnings$School
    by_women <- schools[order(example_school_earnings$Women)]
    for (colour.by in c("X variables", "Y variables")) {
        expect_no_warning(built <- plotly::plotly_build(.earnings_plot(colour.by = colour.by)))
        expect_equal(as.character(built$x$layout$yaxis$categoryarray), by_women, info = colour.by)
        expect_false(any(vapply(built$x$data, function(t) length(t[["x"]]) == 0, NA)))
    }
    built <- plotly::plotly_build(.earnings_plot(order.by = "Men"))
    expect_equal(as.character(built$x$layout$yaxis$categoryarray), schools[order(example_school_earnings$Men)])
})

test_that("dumbbellPlot lists every group of a faceted figure once (#424)", {
    m <- .dumbbell_marker_colours(.earnings_plot(colour.by = "Y variables", facet.by = "Group"))
    expect_setequal(m$names[m$legend], example_school_earnings$School)
    expect_equal(sum(m$legend), 6)
})

test_that("dumbbellPlot facets follow level order and keep rows with no facet value (#427)", {
    d <- example_school_earnings
    d$Group <- factor(d$Group, levels = c("STEM-heavy", "Liberal Arts"))
    d$Group[3] <- NA
    built <- plotly::plotly_build(.earnings_plot(data = d, facet.by = "Group", x.title = "x", y.title = "y"))
    titles <- Filter(function(a) is.null(a$annotationType), built$x$layout$annotations)
    expect_equal(vapply(titles, function(a) a$text, ""), c("STEM-heavy", "Liberal Arts", "NA"))
    last <- built$x$data[[length(built$x$data)]]
    expect_equal(as.character(last[["y"]]), d$School[3])
})

test_that("an X adjustment leaves dumbbellPlot's legend names and named palette alone (#430, #431)", {
    pal <- c(Men = "#0000FF", Women = "#00FF00")
    for (fn in list("log2", log2)) {
        fig <- dumbbellPlot(example_school_earnings, x = c("Women", "Men"), y = "School",
            palette.selection = pal, x.adjustment = fn)
        m <- .dumbbell_marker_colours(fig)
        expect_equal(m$names, c("Women", "Men"))
        expect_equal(m$colours, unname(pal[m$names]))
    }
})

test_that("the dumbbellPlot module names its adjustment, honours order.by, and exports every facet", {
    shiny::testServer(
        dumbbellPlotServer,
        args = list(data = shiny::reactive(example_school_earnings), defaults = list(order.by = "Men")),
        {
            session$setInputs(
                x.value = c("Women", "Men"), y.value = "School", colour.by = "Y variables", x.adjustment = "log2",
                facet.by = "", facet.scales = "fixed", auto.update = TRUE, update = 0, flip.x = FALSE,
                flip.y = FALSE, legend.show = TRUE, subplot.margin.x = 0.05, subplot.margin.y = 0.05
            )
            built <- plotly::plotly_build(generate_dumbbellPlot())
            expect_true("log2(Value)" %in% vapply(built$x$layout$annotations, function(a) a$text, ""))
            expect_equal(
                as.character(built$x$layout$yaxis$categoryarray),
                example_school_earnings$School[order(example_school_earnings$Men)]
            )

            session$setInputs(facet.by = "Group")
            exported <- session$returned()$plot_data
            expect_equal(nrow(exported), nrow(example_school_earnings))
            expect_true(all(c("School", "Group", "Women.adj", "Men.adj") %in% names(exported)))
        }
    )
})
