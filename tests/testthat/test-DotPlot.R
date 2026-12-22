# Build the dot plot figure for `inputs` in a fresh session.
.dot_figure <- function(df, inputs) {
    fig <- NULL
    shiny::testServer(
        plotthis_DotPlotServer,
        args = list(id = "dot", data = shiny::reactive(df)),
        {
            suppressWarnings({
                do.call(session$setInputs, inputs)
                session$flushReact()
            })
            fig <<- suppressWarnings(generate_DotPlot())
        }
    )
    fig
}

# The figure for the default inputs, built once and shared by the tests that read it.
.dot_default_figure <- local({
    fig <- NULL
    function() {
        if (is.null(fig)) {
            fig <<- .dot_figure(example_markers, .dot_inputs())
        }
        fig
    }
})

# The size legend's break labels and circle diameters (px), top to bottom.
.dot_size_legend <- function(fig) {
    texts <- vapply(plotly::plotly_build(fig)$x$layout$annotations, function(a) a$text, character(1))
    circles <- texts[grepl("font-size", texts)]
    font_px <- as.numeric(sub(".*font-size:([0-9.eE+-]+)px.*", "\\1", circles))
    list(labels = texts[grepl("^[0-9.]+$", texts)], diameters = font_px * .CIRCLE_GLYPH_DIAMETER_RATIO)
}

test_that("Size Scale Min/Max set the values the dot sizes and the size legend span (#359)", {
    pct <- example_markers$pct_expressed

    fig <- .dot_figure(example_markers, .dot_inputs(size.scale.min = 0, size.scale.max = 100))
    legend <- .dot_size_legend(fig)
    expect_equal(legend$labels, c("0", "25", "50", "75", "100"))
    expect_equal(legend$diameters, .size_scale_px(c(0, 25, 50, 75, 100), c(1, 6), c(0, 100)))
    # The dots are drawn on the same scale as the legend.
    expect_equal(sort(.extract_marker_sizes(fig)), sort(.size_scale_px(pct, c(1, 6), c(0, 100))))

    # Left blank, both follow the data's range, as before.
    fig <- .dot_default_figure()
    expect_equal(sort(.extract_marker_sizes(fig)), sort(.size_scale_px(pct, c(1, 6), range(pct))))
    labels <- as.numeric(.dot_size_legend(fig)$labels)
    expect_equal(range(labels), range(pct))
})

test_that("dots beyond the Size Scale limits are drawn at the end sizes, not dropped", {
    pct <- example_markers$pct_expressed
    fig <- .dot_figure(example_markers, .dot_inputs(size.min = 2, size.max = 8, size.scale.min = 20, size.scale.max = 60))
    sizes <- .extract_marker_sizes(fig)
    expect_length(sizes, length(pct))
    expect_equal(range(sizes), .size_scale_px(c(20, 60), c(2, 8), c(20, 60)))
})

test_that("the colorbar hangs from the top of the plot, and the size legend sits beneath it", {
    fig <- plotly::plotly_build(.dot_default_figure())
    bars <- Filter(Negate(is.null), lapply(fig$x$data, function(tr) tr$marker$colorbar))
    expect_length(bars, 1)
    expect_equal(bars[[1]][c("y", "yanchor", "len")], list(y = 1, yanchor = "top", len = 0.5))

    legend <- Filter(function(a) identical(a$annotationGroup, "size legend"), fig$x$layout$annotations)
    expect_equal(unique(vapply(legend, function(a) a$y, numeric(1))), 1 - bars[[1]]$len)
    # The right margin is widened to hold it.
    expect_gt(fig$x$.vizmodules_room$r, 30)
})

test_that("the module draws without the Fill Cutoff input (#405)", {
    inputs <- .dot_inputs()
    expect_s3_class(.dot_figure(example_markers, inputs[setdiff(names(inputs), "fill.cutoff")]), "plotly")
})
