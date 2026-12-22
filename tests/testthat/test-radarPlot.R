test_that("radarPlot draws one closed scatterpolar trace", {
    df <- data.frame(
        category = c("Speed", "Strength", "Defense", "Stamina", "Agility"),
        value = c(8, 6, 7, 9, 5)
    )
    fig <- radarPlot(df = df, theta = "category", r = "value")

    expect_s3_class(fig, "plotly")
    built <- plotly::plotly_build(fig)
    # The traces holding data: plot_ly(type = "scatterpolar") starts the figure with an empty one.
    drawn <- Filter(function(tr) length(tr[["r"]]) > 0, built$x$data)
    expect_length(drawn, 1)
    trace <- drawn[[1]]
    expect_identical(trace$type, "scatterpolar")
    # The polygon is closed by repeating its first point.
    expect_equal(as.numeric(trace[["r"]]), c(df$value, df$value[1]))
    expect_equal(as.character(trace$theta), c(df$category, df$category[1]))
})

test_that("radarPlot draws one coloured trace per group", {
    df <- data.frame(
        category = rep(c("Speed", "Strength", "Defense"), 2),
        value = c(8, 6, 7, 5, 9, 4),
        player = rep(c("Alice", "Bob"), each = 3)
    )
    built <- plotly::plotly_build(radarPlot(
        df = df, theta = "category", r = "value", group = "player",
        colors = c("#FF0000", "#0000FF")
    ))

    groups <- Filter(function(tr) !is.null(tr$name), built$x$data)
    expect_equal(vapply(groups, function(tr) tr$name, character(1)), c("Alice", "Bob"))
    expect_equal(vapply(groups, function(tr) tr$line$color, character(1)), c("#FF0000", "#0000FF"))

    # Without colours, each group still gets its own from the fallback palette.
    built <- plotly::plotly_build(radarPlot(df = df, theta = "category", r = "value", group = "player"))
    groups <- Filter(function(tr) !is.null(tr$name), built$x$data)
    expect_length(unique(vapply(groups, function(tr) tr$line$color, character(1))), 2)
})

test_that("radarPlot passes its trace styling through", {
    df <- data.frame(category = c("A", "B", "C"), value = c(4, 7, 2))
    attrs <- radarPlot(
        df = df, theta = "category", r = "value",
        fill = "none", line.width = 4, line.dash = "dash",
        marker.size = 10, marker.symbol = "square", opacity = 0.3
    )$x$attrs[[2]]

    expect_equal(attrs$fill, "none")
    expect_equal(attrs$line$width, 4)
    expect_equal(attrs$line$dash, "dash")
    expect_equal(attrs$marker$size, 10)
    expect_equal(attrs$marker$symbol, "square")
    expect_equal(attrs$opacity, 0.3)
    expect_equal(radarPlot(df = df, theta = "category", r = "value", fill = "toself")$x$attrs[[2]]$fill, "toself")
})

test_that("radarPlot applies its polar layout options", {
    df <- data.frame(category = c("A", "B", "C"), value = c(4, 7, 2))
    polar <- plotly::plotly_build(radarPlot(
        df = df, theta = "category", r = "value",
        radial.visible = FALSE, radial.range = c(0, 10),
        angular.direction = "counterclockwise", angular.rotation = 45,
        polar.bgcolor = "#EAEAEA"
    ))$x$layout$polar

    expect_false(polar$radialaxis$visible)
    expect_equal(polar$radialaxis$range, c(0, 10))
    expect_equal(polar$angularaxis$direction, "counterclockwise")
    expect_equal(polar$angularaxis$rotation, 45)
    expect_equal(polar$bgcolor, "#EAEAEA")
})

test_that("radarPlot Group leaves out categoricals with too many levels", {
    df <- .wide_id_df()
    group <- .select_choices(as.character(radarPlotInputsUI("radar", df)), "radar-group")
    expect_true(all(c("grp", "grp2", "flag") %in% group))
    expect_false(any(c("id", "val") %in% group))

    # An explicit default naming the wide column is honoured.
    html <- as.character(radarPlotInputsUI("radar", df, defaults = list(group = "id")))
    expect_true("id" %in% .select_choices(html, "radar-group"))
})

test_that("radarPlotServer draws the title and legend position set in defaults", {
    df <- data.frame(category = rep(c("a", "b", "c"), 2), value = 1:6, player = rep(c("P", "Q"), each = 3))
    shiny::testServer(
        radarPlotServer,
        args = list(
            data = shiny::reactive(df),
            defaults = list(title.text = "Skills", legend.x = 1.02, legend.y = 0.5)
        ),
        {
            session$setInputs(auto.update = TRUE, theta = "category", r = "value", group = "player", fill = "none")
            layout <- suppressMessages(plotly::plotly_build(generate_radarPlot()))$x$layout
            expect_identical(layout$title$text, "Skills")
            expect_equal(c(layout$legend$x, layout$legend$y), c(1.02, 0.5))
        }
    )
})

test_that("radarPlotInputsUI starts Title Size at 26", {
    df <- data.frame(category = c("a", "b"), value = 1:2)
    html <- as.character(radarPlotInputsUI("radar", df))
    expect_match(html, 'id="radar-title\\.font\\.size"[^>]*value="26"')
})

test_that("radarPlot leaves out rows in no group, and walks every polygon round in one order (#426)", {
    polygons <- function(...) {
        built <- plotly::plotly_build(radarPlot(..., theta = "cat", r = "val"))
        list(
            path = vapply(built$x$data, function(t) paste(t$theta, collapse = ""), ""),
            r = vapply(built$x$data, function(t) paste(t$r, collapse = ""), ""),
            axis = built$x$layout$polar$angularaxis$categoryarray
        )
    }
    d <- data.frame(cat = c("A", "B", "C", "C", "A", "B", "A"), val = 1:7, grp = c(rep(c("g1", "g2"), each = 3), NA))
    expect_equal(polygons(d, group = "grp"), list(path = c("ABCA", "ABCA"), r = c("1231", "5645"), axis = c("A", "B", "C")))

    d$cat <- factor(d$cat, levels = c("C", "B", "A"))
    expect_equal(polygons(d, group = "grp")$path, c("CBAC", "CBAC"))
    expect_equal(polygons(d[4:6, ])$path, "CBAC")
    # Categories repeated within a polygon have no single order.
    expect_equal(polygons(d[1:6, ])$path, "ABCCABA")
})

test_that("radarPlot draws no placeholder trace (#429)", {
    built <- plotly::plotly_build(radarPlot(example_skills, theta = "category", r = "value", group = "player"))
    expect_equal(vapply(built$x$data, function(t) as.character(t$name), ""), unique(as.character(example_skills$player)))
})
