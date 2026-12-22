test_that("parallelCoordinatesPlot draws one parcoords axis per dimension", {
    for (dims in list(c("mpg", "hp"), c("mpg", "cyl", "disp", "hp"), c("mpg", "cyl", "disp", "hp", "wt"))) {
        trace <- plotly::plotly_build(parallelCoordinatesPlot(data = mtcars, dimensions = dims))$x$data[[1]]
        expect_identical(trace$type, "parcoords")
        expect_length(trace$dimensions, length(dims))
    }
})

test_that("parallelCoordinatesPlot colours lines by a numeric column on the chosen scale", {
    line <- plotly::plotly_build(parallelCoordinatesPlot(
        data = mtcars,
        dimensions = c("mpg", "cyl", "disp"),
        color.by = "hp",
        color.scale = "Viridis"
    ))$x$data[[1]]$line

    expect_equal(as.numeric(line$color), mtcars$hp)
    expect_equal(as.character(line$colorscale), "Viridis")
})

test_that("parallelCoordinatesPlot uses palette.selection for categorical color.by", {
    df <- mtcars
    df$grp <- rep(c("A", "B", "C"), length.out = nrow(df))
    pal <- c(A = "#FF0000", B = "#00FF00", C = "#0000FF")

    fig <- parallelCoordinatesPlot(
        data = df,
        dimensions = c("mpg", "cyl", "disp"),
        color.by = "grp",
        palette.selection = pal
    )

    expect_s3_class(fig, "plotly")
    built <- plotly::plotly_build(fig)
    line <- built$x$data[[1]]$line

    # Discrete colorscale should be a list of [position, color] stops, not a string
    expect_true(is.list(line$colorscale))
    # plotly's parcoords renderer drops colorscales with duplicate stop
    # positions, so the positions must be strictly increasing.
    positions <- vapply(line$colorscale, function(stop) stop[[1]], numeric(1))
    expect_false(is.unsorted(positions, strictly = TRUE))
    # The custom scale must be respected rather than auto-generated.
    expect_false(isTRUE(line$autocolorscale))
    # Colors used in the scale should match the palette
    scale_colors <- toupper(vapply(line$colorscale, function(stop) stop[[2]], character(1)))
    expect_true(all(toupper(unname(pal)) %in% scale_colors))
    # Colorbar should show categorical tick text
    expect_equal(as.character(line$colorbar$ticktext), c("A", "B", "C"))
    expect_equal(as.numeric(line$colorbar$tickvals), c(1, 2, 3))
    # Range is padded half a step so each integer value centres in its band
    expect_equal(line$cmin, 0.5)
    expect_equal(line$cmax, 3.5)
})

test_that("parallelCoordinatesPlot falls back to color.scale when palette.selection is NULL", {
    df <- mtcars
    df$grp <- rep(c("A", "B"), length.out = nrow(df))

    fig <- parallelCoordinatesPlot(
        data = df,
        dimensions = c("mpg", "cyl", "disp"),
        color.by = "grp",
        color.scale = "Viridis"
    )

    expect_s3_class(fig, "plotly")
    built <- plotly::plotly_build(fig)
    # When no palette.selection is given, the colorscale stays as the named plotly scale string
    expect_true(is.character(built$x$data[[1]]$line$colorscale))
    expect_equal(as.character(built$x$data[[1]]$line$colorscale), "Viridis")
})

test_that("parallelCoordinatesPlot shows or hides the colorbar", {
    for (show in c(TRUE, FALSE)) {
        line <- plotly::plotly_build(parallelCoordinatesPlot(
            data = mtcars, dimensions = c("mpg", "cyl", "disp"),
            color.by = "hp", show.colorbar = show
        ))$x$data[[1]]$line
        expect_identical(isTRUE(line$showscale), show)
    }
})

test_that("parallelCoordinatesPlot styles its label and tick fonts", {
    trace <- plotly::plotly_build(parallelCoordinatesPlot(
        data = mtcars,
        dimensions = c("mpg", "cyl", "disp"),
        label.font.size = 16, label.font.color = "#FF0000", label.font.family = "Courier",
        tick.font.size = 14, tick.font.color = "#0000FF", tick.font.family = "Times"
    ))$x$data[[1]]

    # parcoords lines take no width or opacity, so none is sent.
    expect_null(trace$line$width)
    expect_null(trace$line$opacity)
    expect_equal(trace$labelfont$size, 16)
    expect_equal(trace$labelfont$color, "#FF0000")
    expect_equal(trace$labelfont$family, "Courier")
    expect_equal(trace$tickfont$size, 14)
    expect_equal(trace$tickfont$color, "#0000FF")
    expect_equal(trace$tickfont$family, "Times")
})

test_that("parallelCoordinatesPlot Color By keeps numerics but leaves out wide categoricals", {
    df <- .wide_id_df()
    color <- .select_choices(as.character(parallelCoordinatesPlotInputsUI("pc", df)), "pc-color.by")
    # Numeric columns stay for the continuous colour scale; the 60-level ID column is gone.
    expect_true(all(c("val", "val2", "grp", "grp2", "flag") %in% color))
    expect_false("id" %in% color)

    # An explicit default naming the wide column is honoured.
    html <- as.character(parallelCoordinatesPlotInputsUI("pc", df, defaults = list(color.by = "id")))
    expect_true("id" %in% .select_choices(html, "pc-color.by"))
})

test_that("parallelCoordinatesPlotServer draws the title set in defaults", {
    df <- data.frame(a = 1:5, b = c(2, 4, 1, 5, 3), g = 5:1)
    shiny::testServer(
        parallelCoordinatesPlotServer,
        args = list(data = shiny::reactive(df), defaults = list(title.text = "Sales")),
        {
            session$setInputs(
                auto.update = TRUE, dimensions = c("a", "b"), color.by = "g", color.scale = "Viridis",
                label.font.size = 12, tick.font.size = 10, title.font.size = 26
            )
            expect_identical(plotly::plotly_build(generate_parallelCoordinatesPlot())$x$layout$title$text, "Sales")
        }
    )
})

test_that("parallelCoordinatesPlot seeds Dimensions from a reactive default (#418)", {
    ui <- function(dims) {
        html <- as.character(parallelCoordinatesPlotInputsUI("p", example_sales, defaults = list(dimensions = dims)))
        regmatches(html, regexpr('data-for="p-dimensions">.*?"selectedValue":\\[.*?\\]', html, perl = TRUE))
    }
    expect_match(ui(shiny::reactiveVal(c("units", "revenue"))), '["units","revenue"]', fixed = TRUE)
    expect_equal(ui("not a column"), ui(names(example_sales)))
})

test_that("a dragged parallelCoordinatesPlot colorbar is put back (#436)", {
    fig <- plotly::plotly_build(parallelCoordinatesPlot(
        example_sales, dimensions = c("units", "revenue"), color.by = "profit"
    ))
    moved <- .reapply_manual_edits(fig, list(colorbar = list(x = 0.87, y = 0.36)))
    expect_equal(moved$x$data[[1]]$line$colorbar[c("x", "y")], list(x = 0.87, y = 0.36))
})
