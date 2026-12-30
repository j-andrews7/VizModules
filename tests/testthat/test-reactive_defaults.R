# A minimal module assembled from the real helpers, so these tests exercise the
# same code path every plot module uses.
mini_plot_server <- function(id, data, defaults = NULL, runs) {
    shiny::moduleServer(id, function(input, output, session) {
        params <- setup_reactive_defaults(defaults, input, session)

        generate <- shiny::reactive({
            isolate_fn <- setup_auto_update_logic(input, params)
            runs(shiny::isolate(runs()) + 1L)
            list(data = data(), main = isolate_fn(input$main))
        })

        # Stands in for the plot output that pulls the reactive on every flush.
        shiny::observe(generate())
    })
}


test_that("get_default resolves reactive entries, validating the resolved value", {
    # A reactive resolves to its current value, which is also what a module's
    # Reset passes to update*Input().
    title <- shiny::reactiveVal("first")
    expect_equal(get_default(list(main = title), "main", "fallback"), "first")
    title("second")
    expect_equal(get_default(list(main = title), "main", "fallback"), "second")
    expect_equal(
        get_default(list(main = shiny::reactive("from reactive")), "main", "fallback"),
        "from reactive"
    )

    # The validator sees the resolved value, not the reactive itself.
    expect_equal(get_default(list(n = shiny::reactiveVal(10)), "n", 5, is.numeric), 10)
    expect_equal(get_default(list(n = shiny::reactiveVal("x")), "n", 5, is.numeric), 5)

    # A plain function is a literal value, not something to call.
    fn <- function() "not a reactive"
    expect_identical(get_default(list(main = fn), "main", "fallback"), fn)
})

test_that("reactive default sync reshapes color maps for the multi-color picker", {
    expect_equal(
        .input_sync_message(c(A = "#FF0000", B = "#00FF00")),
        list(value = list(
            list(name = "A", value = "#FF0000"),
            list(name = "B", value = "#00FF00")
        ))
    )
    expect_equal(.input_sync_message("a title"), list(value = "a title"))
    expect_equal(.input_sync_message(c("#FF0000")), list(value = "#FF0000"))
})

test_that(".input_key recognises direct input accesses only", {
    expect_equal(.input_key(quote(input$main)), "main")
    expect_equal(.input_key(quote(input[["main"]])), "main")

    expect_null(.input_key(quote(as.numeric(input$size))))
    expect_null(.input_key(quote(palette_groups())))
    expect_null(.input_key(quote(input)))
    expect_null(.input_key(quote("main")))
    expect_null(.input_key(quote(other$main)))
    expect_null(.input_key(quote(input[[key]])))
})

test_that("setup_reactive_defaults backs no inputs when nothing is reactive", {
    for (defaults in list(NULL, list(), list(main = "fixed", size = 3), list(function() 1))) {
        params <- setup_reactive_defaults(defaults, list(main = "typed"), NULL)
        expect_identical(params$keys, character(0))
        expect_false(params$has("main"))
        expect_equal(params$get("main"), "typed")
    }
})

test_that("static defaults leave the input-reading path untouched", {
    shiny::testServer(
        mini_plot_server,
        args = list(
            data = shiny::reactive("d"),
            defaults = list(main = "fixed"),
            runs = shiny::reactiveVal(0L)
        ),
        {
            expect_false(params$has("main"))

            session$setInputs(auto.update = TRUE, main = "typed")
            expect_equal(generate()$main, "typed")
            expect_equal(params$get("main"), "typed")
        }
    )
})

test_that("a reactive default reaches the render in a single re-run", {
    data_rv <- shiny::reactiveVal("S1")
    title_rv <- shiny::reactiveVal("S1")
    runs <- shiny::reactiveVal(0L)

    shiny::testServer(
        mini_plot_server,
        args = list(
            data = shiny::reactive(data_rv()),
            defaults = list(main = title_rv),
            runs = runs
        ),
        {
            session$setInputs(auto.update = TRUE)
            expect_equal(generate()$main, "S1")

            # Data and title change together, exactly as they do in a parent app.
            before <- runs()
            data_rv("S2")
            title_rv("S2")
            session$flushReact()

            expect_equal(generate()$main, "S2")
            expect_equal(runs(), before + 1L)

            # The client echo of sendInputMessage() must not cost a second run.
            before <- runs()
            session$setInputs(main = "S2")
            expect_equal(generate()$main, "S2")
            expect_equal(runs(), before)
        }
    )
})

test_that("user edits win locally and are overwritten by the next external change", {
    title_rv <- shiny::reactiveVal("S1")
    runs <- shiny::reactiveVal(0L)

    shiny::testServer(
        mini_plot_server,
        args = list(
            data = shiny::reactive("d"),
            defaults = list(main = title_rv),
            runs = runs
        ),
        {
            session$setInputs(auto.update = TRUE)

            before <- runs()
            session$setInputs(main = "user typed")
            expect_equal(generate()$main, "user typed")
            expect_equal(runs(), before + 1L)

            title_rv("S2")
            session$flushReact()
            expect_equal(generate()$main, "S2")
        }
    )
})

test_that("auto.update = FALSE still gates a reactive default behind the update button", {
    title_rv <- shiny::reactiveVal("S1")
    runs <- shiny::reactiveVal(0L)

    shiny::testServer(
        mini_plot_server,
        args = list(
            data = shiny::reactive("d"),
            defaults = list(main = title_rv),
            runs = runs
        ),
        {
            session$setInputs(auto.update = FALSE, update = 0)
            expect_equal(generate()$main, "S1")

            before <- runs()
            title_rv("S2")
            session$flushReact()
            expect_equal(runs(), before)
            expect_equal(generate()$main, "S1")

            session$setInputs(update = 1)
            expect_equal(runs(), before + 1L)
            expect_equal(generate()$main, "S2")
        }
    )
})

test_that("a real module server accepts a reactive default without disturbing static ones", {
    y_rv <- shiny::reactiveVal("Sepal.Length")

    shiny::testServer(
        plotthis_BoxPlotServer,
        args = list(
            data = shiny::reactive(example_iris),
            defaults = list(x.data = "Species", y.data = y_rv)
        ),
        {
            expect_false(is.null(params))
            expect_true(params$has("y.data"))
            expect_false(params$has("x.data"))

            y_rv("Petal.Width")
            # The module's plotly event observers warn without a browser attached.
            suppressWarnings(session$flushReact())
            expect_equal(params$get("y.data"), "Petal.Width")
        }
    )
})

test_that("a reactive colour map is sent to its picker as hex (#413)", {
    sent <- .input_sync_message(c(A = "orange", B = "#00ff00", C = "not a colour"))$value
    expect_equal(vapply(sent, `[[`, "", "name"), c("A", "B", "C"))
    expect_equal(vapply(sent, `[[`, "", "value"), c("#FFA500", "#00FF00", "not a colour"))
})

test_that("the palette's groups follow a reactive color column in the same flush", {
    # The browser has not reported the new column yet, as `input` never changes here.
    follows <- function(server, defaults, key, columns, groups, levels = "palette_groups") {
        column <- shiny::reactiveVal(columns[1])
        defaults[[key]] <- column
        shiny::testServer(server, args = list(data = shiny::reactive(example_iris), defaults = defaults), {
            suppressWarnings(session$setInputs(auto.update = TRUE))
            expect_equal(session$env[[levels]](), groups[[1]])
            column(columns[2])
            suppressWarnings(session$flushReact())
            expect_equal(session$env[[levels]](), groups[[2]])
        })
    }
    example_iris$Site <- rep(c("North", "South"), length.out = nrow(example_iris))
    species <- unique(as.character(example_iris$Species))
    sites <- c("North", "South")

    follows(
        dittoViz_scatterPlotServer, list(x.by = "Sepal.Length", y.by = "Sepal.Width"), "color.by",
        c("Sepal.Width", "Site"), list(character(0), sites), "color_levels"
    )
    follows(
        dittoViz_scatterPlotServer, list(x.by = "Sepal.Length", y.by = "Sepal.Width"), "color.by",
        c("Species", ""), list(species, character(0)), "color_levels"
    )
    for (server in list(dittoViz_yPlotServer, plotthis_BoxPlotServer, plotthis_DensityPlotServer, linePlotServer)) {
        follows(server, list(), "group.by", c("Species", "Site"), list(species, sites))
    }
    follows(plotthis_BarPlotServer, list(), "fill.by", c("Species", "Site"), list(species, sites))
})
