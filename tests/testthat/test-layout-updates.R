# finalize_manual_edits() sends a render that changes only the layout as a
# layout-only message, cancelling the render (see .send_layout_only()).

# A stand-in for a module session, inside the render of output `mod-plot`
# (or of none, with `output = NULL`), recording the custom messages sent.
.layout_session <- function(output = "mod-plot") {
    env <- new.env()
    env$messages <- list()
    env$getCurrentOutputInfo <- function() if (!is.null(output)) list(name = output)
    env$sendCustomMessage <- function(type, message) {
        env$messages[[length(env$messages) + 1]] <- list(type = type, message = message)
    }
    env$ns <- function(id) paste0("mod-", id)
    env
}

.layout_store <- function() {
    list(
        edits = reactiveValues(legend = NULL, annotations = list(), colorbar = NULL, title = NULL),
        rendered_fig = reactiveVal(NULL),
        sent = new.env(parent = emptyenv()),
        refresh = reactiveVal(0)
    )
}

.layout_fig <- function(title = "A", y = mtcars$mpg) {
    plotly::plot_ly(x = mtcars$wt, y = y, type = "scatter", mode = "markers") |>
        plotly::layout(title = list(text = title), margin = list(t = 40))
}

.finalize <- function(fig, store, session) {
    isolate(finalize_manual_edits(fig, "mod-src", store, session))
}

test_that("a render changing only the layout sends just the new layout", {
    session <- .layout_session()
    store <- .layout_store()

    first <- .finalize(.layout_fig("A"), store, session)
    expect_s3_class(first, "plotly")
    # Built here; renderPlotly() builds it once more, and the hook left runs after
    # that build only to put its margins back.
    unmargined <- first
    unmargined$x$layout$margin <- NULL
    expect_false(is.null(first$x$layout$margin))
    expect_identical(first$preRenderHook(unmargined)$x$layout$margin, first$x$layout$margin)
    expect_length(session$messages, 0)

    expect_error(.finalize(.layout_fig("B"), store, session), class = "shiny.output.cancel")
    expect_length(session$messages, 1)
    msg <- session$messages[[1]]
    expect_identical(msg$type, "vizmodules-plotly-layout")
    expect_identical(msg$message$id, "mod-plot")
    expect_identical(msg$message$refresh, "mod-plot.refresh")
    layout <- jsonlite::fromJSON(msg$message$layout, simplifyVector = FALSE)
    expect_identical(layout$title$text, "B")
    expect_true(layout$transition)
    expect_false(grepl(as.character(mtcars$mpg[1]), msg$message$layout, fixed = TRUE)) # no trace data
    # The figure recorded for mapping relayout events is the one now drawn.
    expect_identical(isolate(store$rendered_fig())$x$layout$title$text, "B")

    # Nothing changed: still a message, so a browser that cannot apply it can ask
    # for the whole figure, but with no layout to apply.
    expect_error(.finalize(.layout_fig("B"), store, session), class = "shiny.output.cancel")
    expect_length(session$messages, 2)
    expect_null(session$messages[[2]]$message$layout)

    # New trace data goes out whole.
    out <- .finalize(.layout_fig("B", y = mtcars$mpg * 2), store, session)
    expect_s3_class(out, "plotly")
    expect_length(session$messages, 2)
})

test_that("figures update in place without plotly.js animating them", {
    # The widget only needs layout.transition set. An object would make plotly.js
    # animate a colour-only update, which never redraws the legend.
    fig <- .update_in_place(.layout_fig("A"))
    expect_true(fig$x$layout$transition)
    built <- plotly::plotly_build(fig)
    expect_true(built$x$layout$transition)

    # A transition the figure already has is its own.
    own <- plotly::plotly_build(plotly::layout(.layout_fig("A"), transition = list(duration = 500)))
    expect_identical(.update_in_place(own)$x$layout$transition, list(duration = 500))
})

test_that("a figure without a uirevision keeps the view until its traces change", {
    session <- .layout_session()
    store <- .layout_store()
    first <- .finalize(.layout_fig("A"), store, session)
    expect_identical(first$x$layout$uirevision, "mod-plot-traces-1")
    expect_error(.finalize(.layout_fig("B"), store, session), class = "shiny.output.cancel")
    sent <- jsonlite::fromJSON(session$messages[[1]]$message$layout, simplifyVector = FALSE)
    expect_identical(sent$uirevision, "mod-plot-traces-1")
    expect_identical(.finalize(.layout_fig("B", y = mtcars$mpg * 2), store, session)$x$layout$uirevision,
        "mod-plot-traces-2")

    # One set by the module, as the cached modules do per build, is left alone.
    own <- function(title) plotly::layout(.layout_fig(title), uirevision = "build-7")
    store <- .layout_store()
    expect_identical(.finalize(own("A"), store, .layout_session())$x$layout$uirevision, "build-7")
})

test_that("a new uirevision is sent whole, however little else changed", {
    session <- .layout_session()
    store <- .layout_store()
    fig <- function(title, revision) plotly::layout(.layout_fig(title), uirevision = revision)
    .finalize(fig("A", "build-1"), store, session)

    # The same plot restyled: its traces stay, and with them the view.
    expect_error(.finalize(fig("B", "build-1"), store, session), class = "shiny.output.cancel")
    expect_length(session$messages, 1)

    # A redraw that only changes the layout (the annotations for a selection, say)
    # is a new plot: the traces in the browser hold its selected points and hidden
    # legend entries, which only fresh ones clear.
    out <- .finalize(fig("B", "build-2"), store, session)
    expect_s3_class(out, "plotly")
    expect_identical(out$x$layout$uirevision, "build-2")
    expect_length(session$messages, 1)

    # And it is what the next update is compared with.
    expect_error(.finalize(fig("C", "build-2"), store, session), class = "shiny.output.cancel")
})

test_that("the layout sent decodes as it would inside a full render", {
    session <- .layout_session()
    store <- .layout_store()
    .finalize(.layout_fig("A"), store, session)
    fig <- .layout_fig("A") |> plotly::layout(xaxis = list(range = c(1, 5)), shapes = list(list(type = "line")))
    expect_error(.finalize(fig, store, session), class = "shiny.output.cancel")

    full <- plotly::plotly_build(fig)
    full_json <- jsonlite::fromJSON(htmlwidgets:::toJSON(list(x = full$x)), simplifyVector = FALSE)$x
    sent <- jsonlite::fromJSON(session$messages[[1]]$message$layout, simplifyVector = FALSE)
    expect_identical(sent$xaxis$range, list(1L, 5L))
    expect_identical(sent$shapes, list(list(type = "line")))
    expect_identical(sent$margin, full_json$layout$margin)
})

test_that("a changed config, hook, or JavaScript in the layout sends the whole figure", {
    session <- .layout_session()
    store <- .layout_store()
    .finalize(.layout_fig("A"), store, session)

    expect_s3_class(.finalize(plotly::config(.layout_fig("A"), displaylogo = TRUE), store, session), "plotly")
    with_hook <- htmlwidgets::onRender(.layout_fig("A"), "function(el) {}")
    expect_s3_class(.finalize(with_hook, store, session), "plotly")
    with_js <- with_hook
    with_js$x$layout$meta <- htmlwidgets::JS("1 + 1")
    expect_s3_class(.finalize(with_js, store, session), "plotly")
    expect_length(session$messages, 0)
})

test_that("a title typed into the plot is kept, with a top margin wide enough for it", {
    # As apply_title_layout() places it: just above the plot area.
    titled <- function(top, faceted = FALSE) {
        fig <- plotly::plot_ly(x = mtcars$wt, y = mtcars$mpg, type = "scatter", mode = "markers") |>
            plotly::layout(
                title = list(font = list(size = 28), yref = "paper", y = 1, yanchor = "bottom", pad = list(b = 10)),
                margin = list(t = top)
            ) |>
            plotly::config(edits = list(titleText = !faceted))
        plotly::plotly_build(fig)
    }

    # Typing it reports title.text, which is captured.
    edits <- VizModules:::.capture_manual_edits(list(), list("title.text" = "Typed"), NULL)
    expect_identical(edits$title, "Typed")

    session <- .layout_session()
    store <- .layout_store()
    store$edits$title <- "Typed"
    out <- .finalize(titled(0), store, session)
    expect_identical(out$x$layout$title$text, "Typed")
    expect_equal(out$x$layout$margin$t, ceiling(10 + 1.3 * 28 + 4))

    # A wider margin is left as it is.
    store <- .layout_store()
    store$edits$title <- "Typed"
    wide <- .finalize(titled(90), store, .layout_session())
    expect_equal(wide$x$layout$margin$t, 90)

    # A faceted figure has no title to edit, so the typed one waits until it does.
    store <- .layout_store()
    store$edits$title <- "Typed"
    faceted <- .finalize(titled(0, faceted = TRUE), store, .layout_session())
    expect_null(faceted$x$layout$title$text)
    expect_equal(faceted$x$layout$margin$t, 0)

    reset_manual_edits(store)
    expect_null(isolate(store$edits$title))
})

test_that("title and legend defaults reach the plot, and a change to a reactive one replaces the edit", {
    values_of <- function(defaults, ...) {
        VizModules:::.setup_edit_defaults(defaults, NULL, .layout_store(), ...)(identity)
    }
    expect_identical(values_of(list(title.text = "Fixed")), list(title.text = "Fixed"))
    expect_identical(values_of(NULL), list(title.text = ""))
    expect_identical(values_of(list(title.text = 3))$title.text, "")
    expect_identical(values_of(list(title.text = c("a", "b")))$title.text, "")

    # The legend position falls back to the plot function's defaults.
    expect_identical(values_of(NULL, legend = TRUE), list(title.text = "", legend.x = 0.5, legend.y = -0.1))
    legend <- values_of(list(legend.x = 1.02, legend.y = "top"), legend = TRUE)
    expect_identical(legend[c("legend.x", "legend.y")], list(legend.x = 1.02, legend.y = -0.1))

    title_rv <- reactiveVal("S1")
    x_rv <- reactiveVal(0.2)
    shiny::testServer(
        function(id) {
            moduleServer(id, function(input, output, session) {
                params <- setup_reactive_defaults(list(title.text = title_rv, legend.x = x_rv), input, session)
                store <- .layout_store()
                edit_defaults <- VizModules:::.setup_edit_defaults(NULL, params, store, legend = TRUE)
            })
        },
        {
            first <- edit_defaults(identity)
            expect_identical(first[c("title.text", "legend.x")], list(title.text = "S1", legend.x = 0.2))

            # A typed title and a dragged legend are kept until their defaults change.
            store$edits$title <- "Typed"
            store$edits$legend <- list(x = 0.9, y = 0.9)
            session$flushReact()
            expect_identical(store$edits$title, "Typed")
            expect_identical(store$edits$legend, list(x = 0.9, y = 0.9))

            title_rv("S2")
            session$flushReact()
            expect_identical(edit_defaults(identity)$title.text, "S2")
            expect_null(store$edits$title)
            expect_identical(store$edits$legend, list(x = 0.9, y = 0.9))

            x_rv(0.8)
            session$flushReact()
            expect_identical(edit_defaults(identity)$legend.x, 0.8)
            expect_null(store$edits$legend)
        }
    )
})

test_that("a parallel coordinates plot keeps its top margin through renderPlotly()'s build", {
    session <- .layout_session()
    store <- .layout_store()
    fig <- parallelCoordinatesPlot(example_sales, dimensions = c("units", "revenue", "profit"))
    fig <- apply_render_margins(fig, list(margin.t = 120, margin.b = 30, margin.l = 30, margin.r = 30))
    out <- .finalize(fig, store, session)
    expect_equal(out$x$layout$margin$t, 120)

    # As renderPlotly() and htmlwidgets do: build it, then run its hook.
    built <- plotly::plotly_build(out)
    expect_equal(built$preRenderHook(built)$x$layout$margin$t, 120)
})

test_that("reversing an axis, or putting it back, is sent whole as a new plot", {
    # Under one uirevision plotly.js keeps an autoranged axis's direction, so a
    # layout-only update left the Flip switches doing nothing.
    session <- .layout_session()
    store <- .layout_store()
    fig <- function(direction, title = "A") plotly::layout(.layout_fig(title), yaxis = list(autorange = direction))
    revision <- function(out) out$x$layout$uirevision

    first <- .finalize(fig(TRUE), store, session)
    flipped <- .finalize(fig("reversed"), store, session)
    expect_identical(flipped$x$layout$yaxis$autorange, "reversed")
    expect_false(identical(revision(flipped), revision(first)))
    expect_length(session$messages, 0)

    # Restyling a reversed plot is still a layout-only update.
    expect_error(.finalize(fig("reversed", "B"), store, session), class = "shiny.output.cancel")
    expect_length(session$messages, 1)

    back <- .finalize(fig(TRUE, "B"), store, session)
    expect_false(identical(revision(back), revision(flipped)))
    expect_length(session$messages, 1)
})

test_that("the Flip switches of linePlot and dumbbellPlot send a new plot", {
    check <- function(server, data, output_id, inputs) {
        testServer(server, args = list(data = reactive(data)), {
            layout <- function(...) {
                session$setInputs(...)
                jsonlite::fromJSON(suppressWarnings(output[[output_id]]))$x$layout
            }
            first <- do.call(layout, inputs)
            for (axis in c("x", "y")) {
                flip <- paste0("flip.", axis)
                on <- do.call(layout, stats::setNames(list(TRUE), flip))
                expect_identical(on[[paste0(axis, "axis")]]$autorange, "reversed", info = paste(output_id, flip))
                expect_false(identical(on$uirevision, first$uirevision), info = paste(output_id, flip))
                off <- do.call(layout, stats::setNames(list(FALSE), flip))
                expect_true(off[[paste0(axis, "axis")]]$autorange, info = paste(output_id, flip))
                expect_false(identical(off$uirevision, on$uirevision), info = paste(output_id, flip))
            }
        })
    }
    check(linePlotServer, example_sales, "linePlot", .line_inputs(flip.x = FALSE, flip.y = FALSE))
    check(dumbbellPlotServer, example_school_earnings, "dumbbellPlot", list(
        x.value = c("Women", "Men"), y.value = "School", colour.by = "X variables",
        flip.x = FALSE, flip.y = FALSE, auto.update = TRUE
    ))
})

test_that("layout-only updates need a render, the option, and a figure sent to that output", {
    fig <- .layout_fig("A")

    # Outside a render, finalize_manual_edits() returns the figure as before, unbuilt.
    session <- .layout_session(output = NULL)
    store <- .layout_store()
    out <- .finalize(fig, store, session)
    # A figure built for a render carries the margin-keeping hook instead, so the
    # hook being plotly's own is what tells the two apart.
    expect_identical(out$preRenderHook, fig$preRenderHook)
    expect_false(isTRUE(out$x$.vizmodules_built))
    expect_identical(.finalize(fig, store, session)$x$source, "mod-src")

    # Turned off.
    session <- .layout_session()
    withr::local_options(VizModules.layout.updates = FALSE)
    .finalize(fig, store, session)
    expect_s3_class(.finalize(.layout_fig("B"), store, session), "plotly")
    expect_length(session$messages, 0)
    withr::local_options(VizModules.layout.updates = NULL)

    # Another output, or a store whose record was cleared (the browser asked for
    # the whole figure), sends it whole.
    store <- .layout_store()
    .finalize(fig, store, session)
    expect_s3_class(.finalize(.layout_fig("B"), store, .layout_session("mod-other")), "plotly")
    store$sent$rest <- NULL
    expect_s3_class(.finalize(.layout_fig("C"), store, session), "plotly")
    expect_length(session$messages, 0)
})

test_that("a module re-renders a styling change as a layout-only update", {
    testServer(plotthis_BoxPlotServer, args = list(data = reactive(example_demographics)), {
        do.call(session$setInputs, .box_inputs())
        expect_no_error(output$BoxPlot)
        # testServer() re-raises the cancelled render when the output is read.
        session$setInputs(title.font.size = 30)
        expect_error(output$BoxPlot, class = "shiny.output.cancel")
        session$setInputs(y.data = "age")
        expect_identical(jsonlite::fromJSON(output$BoxPlot)$x$layout$title$font$size, 30L)

        # The browser asking for the whole figure gets it.
        session$setInputs(title.font.size = 31)
        expect_error(output$BoxPlot, class = "shiny.output.cancel")
        session$setInputs(plot.refresh = 1)
        expect_identical(jsonlite::fromJSON(output$BoxPlot)$x$layout$title$font$size, 31L)
    })
})
