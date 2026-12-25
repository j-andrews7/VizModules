#' Server logic for scatterPlot module
#'
#' @param id The ID for the Shiny module.
#' @param data A `reactive` containing the data frame to plot. Values that are not
#'   data frames are coerced with [as.data.frame()]; a `NULL` value is treated as
#'   "not ready yet" and the module waits for data.
#' @param hide.inputs A character vector of input IDs to hide.
#'   These will still be initialized and their values passed to the plot function,
#'   but the user will not be able to see/adjust them in the UI.
#' @param hide.tabs A character vector of tab names to hide.
#'   Inputs in these tabs will still be initialized and their values passed to the plot function,
#'   but the user will not be able to see/adjust them in the UI.
#' @param defaults A named list of default values for the inputs. When the reset button is
#'   clicked, inputs are reset to these values rather than hardcoded fallbacks. Typically
#'   the same list passed to the corresponding UI function. An entry may also be a
#'   [shiny::reactive()] or [shiny::reactiveVal()], in which case the input tracks it as the
#'   parent app's state changes; see [setup_reactive_defaults()].
#' @param fig.fn An optional function `function(fig, input, isolate_fn)` returning the
#'   figure, for a wrapper module to add to or adjust the plot (extra layers, annotations,
#'   axis title text) before it is finalised. It runs in the figure's styling step (see
#'   [apply_uniform_styling()]), after the legend is styled and before the axis titles
#'   become draggable annotations, so whatever it adds reaches the rendered plot,
#'   manual-edit persistence and the source download alike. It sees the finished plot,
#'   marginal distributions included. That step is not cached, so it can read any
#'   reactive value. `input` is this module's input, which a wrapper sharing the module's
#'   `id` also writes its own inputs to. Read inputs as `isolate_fn(input$key)` so they
#'   respect the module's auto-update setting.
#' @return The `moduleServer` function for the scatterPlot module.
#'
#' @import shiny
#' @import plotly
#' @importFrom dittoViz scatterPlot colLevels
#' @importFrom ggplot2 theme_bw waiver theme
#' @importFrom shinyjs hide runjs delay
#' @importFrom stats setNames
#' @importFrom colourpicker colourInput updateColourInput
#'
#' @seealso [dittoViz::scatterPlot()], [VizModules::dittoViz_scatterPlotInputsUI()],
#' [VizModules::dittoViz_scatterPlotOutputUI()], [VizModules::dittoViz_scatterPlotApp()]
#'
#' @export
#' @author Jared Andrews
dittoViz_scatterPlotServer <- function(id, data, hide.inputs = NULL, hide.tabs = NULL, defaults = NULL,
                                       fig.fn = NULL) {
    stopifnot(is.reactive(data))
    stopifnot(is.null(fig.fn) || is.function(fig.fn))
    data <- require_data_frame(data)

    moduleServer(id, function(input, output, session) {
        params <- setup_reactive_defaults(defaults, input, session)
        ns <- session$ns
        default_palette_values <- default_palettes()[["choices"]][["Defaults"]][["dittoColors"]]
        # Unique source ID for plotly event_data, scoped to this module instance
        plot_source <- session$ns("scatter")
        # Hide individual inputs/tabs if specified. The inputs UI is injected by the
        # parent app via renderUI (and re-injected when the dataset changes), so the
        # hiding must be (re)applied after the controls exist in the DOM rather than
        # once at module initialization.
        if (!is.null(hide.inputs) || !is.null(hide.tabs)) {
            observeEvent(data(), {
                delay(100, {
                    hide_input(session, hide.inputs)
                    for (tab.name in hide.tabs) hideTab(inputId = "scatterPlotTabsetPanel", target = tab.name)
                })
            })
        }

        # Keep the X/Y data selectors in step with the data. Only refresh when
        # the set of columns actually changes (not on every row-filter), to
        # preserve the user's current selection. Mirrors the analogous `var`
        # refresh in dittoViz_yPlotServer(): the InputsUI is often built from a
        # light placeholder frame (e.g. a handful of columns) while the true
        # `data` reactive carries the full column set (e.g. a wide gene table),
        # so choices/selections must be refreshed once real data flows in.
        xy_choice_cache <- reactiveVal(NULL)
        observeEvent(data(), {
            df <- data()
            req(df)
            cols <- names(df)
            if (identical(cols, xy_choice_cache())) {
                return()
            }
            xy_choice_cache(cols)
            choices <- c("", cols)

            current.x <- isolate(input$x.by)
            default.x <- get_default(
                defaults, "x.by",
                if (length(cols)) cols[1] else "",
                function(x) x %in% choices
            )
            selected.x <- if (!is.null(current.x) && nzchar(current.x) && current.x %in% choices) {
                current.x
            } else {
                default.x
            }
            # x.by/y.by are required, so the refreshed choices omit the "(none)" option.
            update_viz_select(session, "x.by", choices = cols, selected = selected.x)

            current.y <- isolate(input$y.by)
            default.y <- get_default(
                defaults, "y.by",
                if (length(cols) > 1) cols[2] else "",
                function(x) x %in% choices
            )
            selected.y <- if (!is.null(current.y) && nzchar(current.y) && current.y %in% choices) {
                current.y
            } else {
                default.y
            }
            update_viz_select(session, "y.by", choices = cols, selected = selected.y)
        }, ignoreNULL = TRUE)

        # Available color groups for the current color.by selection
        # NOTE: We intentionally don't use colLevels() here because it converts
        # to character then back to factor, which sorts levels alphabetically.
        # ggplot2/dittoViz respect the original factor level order, so we must too.
        # They are the levels plotted, after any color adjustment: `as.factor` makes
        # groups of a numeric column.
        color_levels <- reactive({
            df <- data()
            color_by <- .input_value(input, "color.by", params)

            if (is.null(df) || is.null(color_by) || color_by == "" || !color_by %in% names(df)) {
                return(character(0))
            }

            # An adjustment that fails on this column is reported by the plot itself.
            col_data <- tryCatch(
                adjusted_values(
                    df[[color_by]], .input_value(input, "color.adjustment", params),
                    .input_value(input, "color.adj.fxn", params)
                ),
                error = function(e) df[[color_by]]
            )

            if (is.numeric(col_data)) {
                return(character(0))
            }

            # For factors, use the defined levels (preserves order)
            # For character/other, convert to factor (alphabetical order)
            if (is.factor(col_data)) {
                levels(col_data)
            } else {
                levels(as.factor(col_data))
            }
        })

        # What the plot actually colours by. The picker is rebuilt whenever the group
        # set changes and is re-seeded from this same resolution, so the value it
        # then reports resolves to the palette already in use. A reactiveVal only
        # invalidates on a real change, so that costs nothing, while a colour the
        # user actually picks comes straight through.
        palette_store <- setup_group_colors(
            input, "color.panel", color_levels,
            default_palette_values, defaults, params
        )

        # Render the multiColorPicker for discrete color mappings or single colourInput
        output$color.panel.ui <- renderUI({
            groups <- color_levels()

            if (length(groups) == 0) {
                # No grouping - show single color picker for point color
                initial_color <- isolate(input$single.point.color)
                if (is.null(initial_color) || !nzchar(initial_color)) {
                    initial_color <- get_default(defaults, "single.point.color", "#000000", is.character)
                }
                return(colourInput(
                    ns("single.point.color"),
                    label = "Point color",
                    value = initial_color
                ))
            }

            initial_colors <- isolate(resolve_palette(
                groups, input$color.panel, default_palette_values,
                default_group_colors(defaults, "color.panel")
            ))

            # The picker is seeded with this, so it is also what the plot should be
            # drawing with from now until the user changes something. Setting it here
            # rather than waiting for the client to report back keeps the first draw
            # on the right palette.
            palette_store(initial_colors)

            multiColorPicker(
                ns("color.panel"),
                label = "Color palette",
                groups = groups,
                palette_options = default_palettes()[["choices"]],
                selected_palette = "dittoColors",
                colors = initial_colors,
                compact = TRUE
            )
        })

        # Get color panel aligned to the current groups
        color.panel <- reactive({
            isolate_fn <- setup_auto_update_logic(input, params)

            levels <- color_levels()

            # When there are no color levels, use single point color. Its picker is
            # only drawn once the Colors tab is opened, so until then fall back to the
            # colour that picker (and the points) start on, not the palette's first.
            if (length(levels) == 0) {
                single_color <- isolate_fn(input$single.point.color)
                if (!is.null(single_color) && nzchar(single_color)) {
                    return(single_color)
                } else {
                    return(get_default(defaults, "single.point.color", "#000000", is.character))
                }
            }

            resolve_palette(
                levels,
                isolate_fn(palette_store()),
                default_palette_values,
                default_group_colors(defaults, "color.panel")
            )
        })

        # The groups a trajectory can visit: the Trajectory Group By column's levels,
        # in factor order as for colour. Held in a reactiveVal that changes only when
        # they do, so filtering the data table does not rebuild the Trajectories list.
        traj_state <- reactiveVal(NULL)
        observe({
            by <- input$trajectory.group.by %||% get_default(defaults, "trajectory.group.by", "")
            df <- data()
            levels <- if (nz_value(by) && by %in% names(df)) {
                col <- df[[by]]
                if (is.factor(col)) levels(col) else levels(as.factor(col))
            } else {
                character(0)
            }
            state <- list(by = if (nz_value(by)) by else "", levels = levels)
            if (!identical(state, isolate(traj_state()))) traj_state(state)
        })

        # One Trajectories row per path, each picking its groups in order. Its rows
        # carry over while the column stays the same. A new column clears them, as
        # their groups belong to the old one, unless it is the default column, which
        # brings back the default paths. A group no longer in the data stays
        # selectable, so a filter does not quietly edit a path.
        default_traj_by <- get_default(defaults, "trajectory.group.by", "")
        traj_rendered_by <- NULL
        output$add.trajectory.by.groups.ui <- renderUI({
            state <- traj_state()
            req(state)
            if (length(state$levels) == 0) {
                return(helpText("Choose a Trajectory Group By column to draw trajectories between its groups."))
            }
            current <- isolate(input$add.trajectory.by.groups)
            paths <- if (!is.null(current) && identical(state$by, traj_rendered_by)) {
                .trajectory_paths(current)
            } else if (identical(state$by, default_traj_by)) {
                .trajectory_paths(get_default(defaults, "add.trajectory.by.groups", NULL))
            } else {
                list()
            }
            traj_rendered_by <<- state$by
            multiDynamicInput(
                ns("add.trajectory.by.groups"), "Trajectories",
                row_spec = list(groups = list(type = "select", args = list(
                    label = "Groups, in order", choices = unique(c(state$levels, unlist(paths))), multiple = TRUE
                ))),
                elements = .trajectory_rows(paths),
                max_per_row = 1,
                add_label = "+ Add Trajectory"
            )
        })
        # Built while the Trajectory tab is hidden too, so default paths are drawn
        # before anyone opens it.
        outputOptions(output, "add.trajectory.by.groups.ui", suspendWhenHidden = FALSE)

        # Store for manual layout edits (legend/annotation/axis-title/colorbar
        # moves) so they persist across re-renders. See setup_manual_edits().
        edit_store <- setup_manual_edits(input, session, plot_source)

        # Axis side(s) whose title is regenerated (not persisted) because a data
        # adjustment is active; set in generate_scatterPlot() and read at render.
        regen_keys_rv <- reactiveVal(character(0))

        # x/y variables at the last build; when one changes we drop any persisted
        # manual title text for that axis so it regenerates for the new variable.
        last_axis_by <- reactiveVal(NULL)

        # Points gathered from box/lasso selections, until the traces they index change
        selected.data <- .setup_point_selection(input, plot_source, edit_store$drawn, data, layout = function() {
            list(
                input$x.by, input$y.by, input$color.by, input$shape.by, input$split.by,
                input$x.adj.fxn, input$y.adj.fxn, input$color.adj.fxn, input$color.adjustment,
                input$plot.order, input$show.others, input$split.show.all.others,
                input$do.contour, input$do.ellipse
            )
        })

        # Reset all inputs to defaults
        observeEvent(input$reset, {
            # Get data for defaults
            choices <- c("", names(data()))
            num.choices <- c("", names(data())[vapply(data(), is.numeric, logical(1))])
            cat.choices <- c("", names(data())[vapply(data(), function(x) !is.numeric(x), logical(1))])

            # Data
            update_viz_select(session, "x.by",
                selected = get_default(defaults, "x.by", choices[2], function(x) x %in% choices)
            )
            update_viz_select(session, "y.by",
                selected = get_default(defaults, "y.by", choices[3], function(x) x %in% choices)
            )
            update_viz_select(session, "color.by",
                selected = get_default(defaults, "color.by", "", function(x) x == "" || x %in% choices)
            )
            update_viz_select(session, "shape.by",
                selected = get_default(defaults, "shape.by", "", function(x) x == "" || x %in% choices)
            )
            update_viz_select(session, "split.by",
                selected = get_default(defaults, "split.by", "", function(x) all(x == "") || all(x %in% choices))
            )

            # Adjustments
            update_viz_select(session, "x.adjustment", selected = get_default(defaults, "x.adjustment", ""))
            update_viz_select(session, "y.adjustment", selected = get_default(defaults, "y.adjustment", ""))
            update_viz_select(session, "color.adjustment", selected = get_default(defaults, "color.adjustment", ""))
            update_viz_select(session, "x.adj.fxn", selected = get_default(defaults, "x.adj.fxn", ""))
            update_viz_select(session, "y.adj.fxn", selected = get_default(defaults, "y.adj.fxn", ""))
            update_viz_select(session, "color.adj.fxn", selected = get_default(defaults, "color.adj.fxn", ""))

            # Points
            update_viz_select(session, "size.by", selected = get_default(defaults, "size.by", ""))
            updateNumericInput(session, "size", value = get_default(defaults, "size", 1, is.numeric))
            updateNumericInput(session, "size.min", value = get_default(defaults, "size.min", 1, is.numeric))
            updateNumericInput(session, "size.max", value = get_default(defaults, "size.max", 6, is.numeric))
            updateNumericInput(session, "size.scale.min",
                value = get_default(defaults, "size.scale.min", NA, is.numeric)
            )
            updateNumericInput(session, "size.scale.max",
                value = get_default(defaults, "size.scale.max", NA, is.numeric)
            )
            updateNumericInput(session, "opacity", value = get_default(defaults, "opacity", 1, is.numeric))
            updateCheckboxInput(session, "show.others",
                value = get_default(defaults, "show.others", TRUE, is.logical)
            )
            updateCheckboxInput(session, "split.show.all.others",
                value = get_default(defaults, "split.show.all.others", TRUE, is.logical)
            )
            update_viz_select(session, "plot.order", selected = get_default(defaults, "plot.order", "unordered"))
            updateTextInput(session, "shape.panel",
                value = get_default(defaults, "shape.panel", "16, 15, 17, 23, 25, 8")
            )

            # Colors
            updateColourInput(session, "min.color",
                value = get_default(defaults, "min.color", "#F0E442")
            )
            updateColourInput(session, "max.color",
                value = get_default(defaults, "max.color", "#0072B2")
            )
            updateColourInput(session, "contour.color",
                value = get_default(defaults, "contour.color", "black")
            )
            update_viz_select(session, "contour.linetype",
                selected = get_default(defaults, "contour.linetype", "solid")
            )
            updateColourInput(session, "single.point.color",
                value = get_default(defaults, "single.point.color", "#000000")
            )

            # Reset multiColorPicker to the supplied mapping, or its initial palette
            reset_group_colors(session, "color.panel", defaults, color_levels(), default_palette_values)

            # Facets
            updateNumericInput(session, "split.nrow", value = get_default(defaults, "split.nrow", NA, is.numeric))
            updateNumericInput(session, "split.ncol", value = get_default(defaults, "split.ncol", NA, is.numeric))
            update_viz_select(session, "split.adjust.scales",
                selected = get_default(defaults, "split.adjust.scales", "fixed")
            )

            # Annotations
            reset_annotation_inputs(session, defaults, choices)
            selected.data(NULL)

            # Legend (legend.show is reset with the other uniform legend inputs)
            updateTextInput(session, "legend.color.title",
                value = get_default(defaults, "legend.color.title", "make")
            )
            updateTextInput(session, "legend.color.breaks",
                value = get_default(defaults, "legend.color.breaks", "")
            )
            updateNumericInput(session, "min.value", value = get_default(defaults, "min.value", NA, is.numeric))
            updateNumericInput(session, "max.value", value = get_default(defaults, "max.value", NA, is.numeric))

            # Trajectory
            update_viz_select(session, "trajectory.group.by",
                selected = get_default(defaults, "trajectory.group.by", "", function(x) x == "" || x %in% choices)
            )
            default_paths <- .trajectory_paths(get_default(defaults, "add.trajectory.by.groups", NULL))
            if (length(default_paths) > 0) {
                updateMultiDynamicInput(session, "add.trajectory.by.groups", elements = .trajectory_rows(default_paths))
            } else {
                updateMultiDynamicInput(session, "add.trajectory.by.groups", clear = TRUE)
            }
            updateNumericInput(session, "trajectory.arrow.size",
                value = get_default(defaults, "trajectory.arrow.size", 0.1, is.numeric)
            )

            # Marginals
            for (side in c("marginal.x", "marginal.y")) {
                update_viz_select(session, side,
                    selected = get_default(defaults, side, character(0), .valid_marginal_types)
                )
            }
            updateNumericInput(session, "marginal.x.size",
                value = get_default(defaults, "marginal.x.size", 0.15, is.numeric)
            )
            updateNumericInput(session, "marginal.y.size",
                value = get_default(defaults, "marginal.y.size", 0.15, is.numeric)
            )
            updateNumericInput(session, "marginal.opacity",
                value = get_default(defaults, "marginal.opacity", 0.5, is.numeric)
            )
            updateNumericInput(session, "marginal.bins",
                value = get_default(defaults, "marginal.bins", 30, is.numeric)
            )
            updateNumericInput(session, "marginal.binwidth",
                value = get_default(defaults, "marginal.binwidth", NA, is.numeric)
            )
            updateNumericInput(session, "marginal.density.adjust",
                value = get_default(defaults, "marginal.density.adjust", 1, is.numeric)
            )
            updateNumericInput(session, "marginal.rug.height",
                value = get_default(defaults, "marginal.rug.height", 0.3, is.numeric)
            )
            updateNumericInput(session, "marginal.rug.width",
                value = get_default(defaults, "marginal.rug.width", 1, is.numeric)
            )
            updateCheckboxInput(session, "marginal.axes",
                value = get_default(defaults, "marginal.axes", FALSE, is.logical)
            )

            # Plotly/Extras
            updateCheckboxInput(session, "webgl", value = get_default(defaults, "webgl", TRUE, is.logical))
            reset_plotly_inputs(session, defaults)
            reset_manual_edits(edit_store)
            reset_legend_inputs(session, defaults)
            updateNumericInput(session, "size.legend.x",
                value = get_default(defaults, "size.legend.x", 1.02, is.numeric)
            )
            updateNumericInput(session, "size.legend.y",
                value = get_default(defaults, "size.legend.y", 0.35, is.numeric)
            )
            updateCheckboxInput(session, "do.ellipse",
                value = get_default(defaults, "do.ellipse", FALSE, is.logical)
            )
            updateCheckboxInput(session, "do.contour",
                value = get_default(defaults, "do.contour", FALSE, is.logical)
            )
            update_viz_select(session, "hover.data",
                selected = get_default(defaults, "hover.data", "", function(x) all(x == "") || all(x %in% choices))
            )
            updateNumericInput(session, "hover.round.digits",
                value = get_default(defaults, "hover.round.digits", 5, is.numeric)
            )

            # Lines & Axes
            reset_lines_inputs(session, include.fit.lines = TRUE, defaults = defaults)
            reset_axes_inputs(session, defaults)
        })

        observeEvent(input$split.by, {
            split.set <- !is.null(input$split.by) && any(nzchar(input$split.by))
            toggle_facet_title_inputs(session, split.set, hidden = hide.inputs)
        }, ignoreNULL = FALSE)

        # A Size By column overrides Point Size with a size scale of its own.
        observeEvent(input$size.by, {
            size.scale.inputs <- c("size.min", "size.max", "size.scale.min", "size.scale.max")
            sized <- nz_value(input$size.by)
            hide_input(session, if (sized) "size" else size.scale.inputs)
            show_input(session, setdiff(if (sized) size.scale.inputs else "size", hide.inputs))
        }, ignoreInit = FALSE)

        # Each marginal control shows only while a side draws what it adjusts. An empty
        # multi-select never reports, so the opacity input, which always does once the
        # tab is rendered, is watched too. What the app hid via hide.inputs stays hidden.
        observeEvent(list(input$marginal.x, input$marginal.y, input$marginal.opacity), {
            top <- intersect(.marginal_types, input$marginal.x)
            right <- intersect(.marginal_types, input$marginal.y)
            has <- function(type) type %in% c(top, right)
            shares.rug <- function(side) "rug" %in% side && any(c("density", "histogram") %in% side)

            toggle_cells <- function(ids, show) {
                ids <- setdiff(ids, hide.inputs)
                if (show) show_input(session, ids) else hide_input(session, ids)
            }
            toggle_cells("marginal.x.size", length(top) > 0)
            toggle_cells("marginal.y.size", length(right) > 0)
            toggle_cells("marginal.opacity", length(c(top, right)) > 0)
            toggle_cells(c("marginal.bins", "marginal.binwidth"), has("histogram"))
            toggle_cells("marginal.density.adjust", has("density"))
            toggle_cells("marginal.rug.height", shares.rug(top) || shares.rug(right))
            toggle_cells("marginal.rug.width", has("rug"))
            toggle_cells("marginal.axes", has("density") || has("histogram"))
        }, ignoreNULL = FALSE)

        # Reactive expression to generate the plot (used by both output and download)
        # The plot itself: everything that changes what is drawn, with any notes
        # raised along the way and what the axis titles say. It is cached (see
        # cached_structure()), so it reads every input through isolate_fn and has
        # no side effects; the styling inputs, and a wrapper's fig.fn, are applied
        # in generate_scatterPlot().
        draw_scatterPlot <- function(isolate_fn) {
            notes <- list()

            # Change textInputs and selectInputs to NULL if empty
            null.na.inputs <- list(
                "trajectory.group.by" = na_to_null(isolate_fn(input$trajectory.group.by)),
                "color.by" = na_to_null(isolate_fn(input$color.by)),
                "shape.by" = na_to_null(isolate_fn(input$shape.by)),
                "size.by" = na_to_null(isolate_fn(input$size.by)),
                "split.by" = na_to_null(isolate_fn(input$split.by)),
                "annotate.by" = na_to_null(isolate_fn(input$annotate.by)),
                "x.adjustment" = na_to_null(isolate_fn(input$x.adjustment)),
                "y.adjustment" = na_to_null(isolate_fn(input$y.adjustment)),
                "color.adjustment" = na_to_null(isolate_fn(input$color.adjustment)),
                "x.adj.fxn" = na_to_null(isolate_fn(input$x.adj.fxn)),
                "y.adj.fxn" = na_to_null(isolate_fn(input$y.adj.fxn)),
                "color.adj.fxn" = na_to_null(isolate_fn(input$color.adj.fxn)),
                "split.nrow" = na_to_null(isolate_fn(input$split.nrow)),
                "split.ncol" = na_to_null(isolate_fn(input$split.ncol)),
                "hover.data" = na_to_null(isolate_fn(input$hover.data))
            )

            # Waiver inputs
            waiver.inputs <- list(
                "legend.color.breaks" = isolate_fn(input$legend.color.breaks)
            )

            # If input is empty, set to waiver()
            for (input.name in names(waiver.inputs)) {
                if (!nz_value(waiver.inputs[[input.name]])) {
                    waiver.inputs[[input.name]] <- waiver()
                } else {
                    waiver.inputs[[input.name]] <- as.numeric(.string_to_vector(waiver.inputs[[input.name]]))
                }
            }

            # Collect hover data
            if (identical(null.na.inputs$hover.data, NULL)) {
                hover.data <- unique(c(
                    null.na.inputs$annotate.by,
                    null.na.inputs$color.by,
                    paste0(null.na.inputs$color.by, ".color.adj"),
                    "color.multi", "color.which",
                    isolate_fn(input$x.by),
                    paste0(isolate_fn(input$x.by), ".x.adj"),
                    isolate_fn(input$y.by),
                    paste0(isolate_fn(input$y.by), ".y.adj"),
                    null.na.inputs$shape.by,
                    null.na.inputs$split.by,
                    null.na.inputs$size.by
                ))
            } else {
                hover.data <- unique(c(null.na.inputs$hover.data, null.na.inputs$annotate.by))
            }

            palette_values <- isolate_fn(color.panel())
            current_color_levels <- isolate_fn(color_levels())

            additional_theme <- create_ggplot_axis_style(input, isolate_fn = isolate_fn)
            theme_style <- theme_bw() + theme(
                panel.border = additional_theme$panel.border,
                axis.line = additional_theme$axis.line,
                axis.ticks = additional_theme$axis.ticks,
                strip.background = element_blank()
            )

            # The value range and point sizes a Size By column spans, resolved once
            # so the plot and its size legend agree.
            size.range <- .size_range(isolate_fn(input$size.min), isolate_fn(input$size.max))
            size.limits <- if (!is.null(null.na.inputs$size.by)) {
                .size_limits(
                    data()[[null.na.inputs$size.by]],
                    isolate_fn(input$size.scale.min), isolate_fn(input$size.scale.max)
                )
            }

            # Reflect any applied data adjustments in the axis titles so they
            # accurately describe the values displayed (e.g. "z-score(log2(units))").
            x_axis_label <- adjusted_axis_label(
                isolate_fn(input$x.by), null.na.inputs$x.adjustment, isolate_fn(input$x.adj.fxn)
            )
            y_axis_label <- adjusted_axis_label(
                isolate_fn(input$y.by), null.na.inputs$y.adjustment, isolate_fn(input$y.adj.fxn)
            )

            # Flag axis sides whose title is adjustment-derived so finalize_manual_edits()
            # regenerates rather than persists their text. adjusted_axis_label() returns the
            # base unchanged when no adjustment, so a difference means an adjustment is active.
            regen_keys <- c(
                if (!identical(x_axis_label, isolate_fn(input$x.by))) "axis:x",
                if (!identical(y_axis_label, isolate_fn(input$y.by))) "axis:y"
            )

            # The variables the axis titles name; see generate_scatterPlot().
            cur_by <- list(x = isolate_fn(input$x.by), y = isolate_fn(input$y.by))

            # Reflect any applied color data adjustments in the color.by legend title so it
            # accurately describes the values displayed (e.g. "z-score(log2(units))"). Only
            # the auto-generated title ("make") is rewritten so user-supplied titles are kept.
            legend_color_title <- isolate_fn(input$legend.color.title)
            color_adjustment_active <- !is.null(null.na.inputs$color.adjustment) ||
                !is.null(null.na.inputs$color.adj.fxn)
            if (identical(legend_color_title, "make") &&
                !is.null(null.na.inputs$color.by) && color_adjustment_active) {
                legend_color_title <- adjusted_axis_label(
                    null.na.inputs$color.by, null.na.inputs$color.adjustment, null.na.inputs$color.adj.fxn
                )
            }

            # Seeded so that a randomized Plot Order is the same on every redraw.
            p <- with_stable_seed(scatterPlot(
                data(),
                x.by = isolate_fn(input$x.by),
                y.by = isolate_fn(input$y.by),
                # Blank main title by default; dittoViz's "make" would otherwise
                # auto-generate one and re-render it every rebuild.
                main = NULL,
                xlab = x_axis_label,
                ylab = y_axis_label,
                color.by = null.na.inputs$color.by,
                shape.by = null.na.inputs$shape.by,
                split.by = null.na.inputs$split.by,
                size = if (!is.null(null.na.inputs$size.by)) {
                    null.na.inputs$size.by
                } else {
                    isolate_fn(input$size)
                },
                show.others = isolate_fn(input$show.others),
                # dittoViz would rescale before applying the function; handing it the
                # whole transform as one function applies the function first (log,
                # then z-score), which is what the axis titles and fit lines assume.
                x.adjustment = NULL,
                y.adjustment = NULL,
                color.adjustment = NULL,
                x.adj.fxn = adjustment_fn(null.na.inputs$x.adjustment, null.na.inputs$x.adj.fxn),
                y.adj.fxn = adjustment_fn(null.na.inputs$y.adjustment, null.na.inputs$y.adj.fxn),
                color.adj.fxn = adjustment_fn(null.na.inputs$color.adjustment, null.na.inputs$color.adj.fxn),
                split.show.all.others = isolate_fn(input$split.show.all.others),
                opacity = isolate_fn(input$opacity),
                # Named by group so a level with no points (left by a filter, or
                # never drawn) cannot shift the colours of the levels after it.
                color.panel = if (length(current_color_levels) == length(palette_values)) {
                    structure(unname(palette_values), names = current_color_levels)
                } else {
                    unname(palette_values)
                },
                colors = if (length(palette_values) > 0) seq_len(length(palette_values)) else NULL,
                split.nrow = null.na.inputs$split.nrow,
                split.ncol = null.na.inputs$split.ncol,
                split.adjust = list(scales = isolate_fn(input$split.adjust.scales)),
                shape.panel = as.numeric(.string_to_vector(isolate_fn(input$shape.panel))),
                rename.color.groups = NULL,
                rename.shape.groups = NULL,
                min.color = isolate_fn(input$min.color),
                max.color = isolate_fn(input$max.color),
                min.value = isolate_fn(input$min.value),
                max.value = isolate_fn(input$max.value),
                # dittoViz orders by the color column, and errors when there is none.
                plot.order = if (is.null(null.na.inputs$color.by) &&
                    isTRUE(isolate_fn(input$plot.order) %in% c("increasing", "decreasing"))) {
                    "unordered"
                } else {
                    isolate_fn(input$plot.order)
                },
                # dittoViz takes no size scale, but adds `theme` straight onto the
                # plot (unless show.grid.lines = FALSE, which would add a theme to
                # it), so a size scale can ride along with the theme.
                theme = if (!is.null(size.limits)) {
                    list(theme_style, .size_scale(size.range, size.limits))
                } else {
                    theme_style
                },
                do.hover = TRUE,
                hover.data = hover.data,
                hover.round.digits = isolate_fn(input$hover.round.digits),
                do.contour = isolate_fn(input$do.contour),
                contour.color = isolate_fn(input$contour.color),
                contour.linetype = isolate_fn(input$contour.linetype),
                # Trajectories are drawn below, from the plotted values: dittoViz's lose
                # their arrowheads in ggplotly and miss an adjusted axis's values.
                add.trajectory.by.groups = NULL,
                trajectory.group.by = NULL,
                do.ellipse = isolate_fn(input$do.ellipse),
                legend.show = isolate_fn(input$legend.show),
                legend.color.title = legend_color_title,
                legend.color.breaks = waiver.inputs$legend.color.breaks,
                legend.color.breaks.labels = waiver(),
                legend.shape.title = null.na.inputs$shape.by,
                data.out = TRUE
            ))

            plot_data <- p$Target_data
            # Colour mapping for fit lines â€” palette_values from color.panel() is already
            # fully resolved (match â†’ fallback â†’ rep_len â†’ setNames), so reuse it directly.
            color_mapping <- if (!is.null(null.na.inputs$color.by) && length(current_color_levels) > 0) {
                palette_values
            } else {
                NULL
            }

            fig <- p$plot

            if (!is.null(null.na.inputs$split.by) && any(nzchar(null.na.inputs$split.by))) {
                fig <- apply_facet_subplot_spacing(
                    fig,
                    spacing = c(isolate_fn(input$subplot.margin.x), isolate_fn(input$subplot.margin.y)),
                    ncol = null.na.inputs$split.ncol,
                    nrow = null.na.inputs$split.nrow
                )
            }

            # Apply single point color when color.by is not set
            if (is.null(null.na.inputs$color.by) && !is.null(fig$x$data)) {
                single_pt_color <- isolate_fn(input$single.point.color)
                if (!is.null(single_pt_color) && nzchar(single_pt_color)) {
                    for (i in seq_along(fig$x$data)) {
                        trace <- fig$x$data[[i]]
                        # Only modify scatter traces with markers (not lines, shapes, etc.)
                        if (!is.null(trace$mode) && grepl("markers", trace$mode)) {
                            fig$x$data[[i]]$marker$color <- single_pt_color
                            # Also apply to marker border/outline
                            if (is.null(fig$x$data[[i]]$marker$line)) {
                                fig$x$data[[i]]$marker$line <- list()
                            }
                            fig$x$data[[i]]$marker$line$color <- single_pt_color
                        }
                    }
                }
            }


            # Apply highlight styling to specified points
            highlight_points_raw <- isolate_fn(input$highlight.points)
            if (!is.null(null.na.inputs$annotate.by) &&
                !is.null(highlight_points_raw) &&
                highlight_points_raw != "") {
                highlight_vals <- parse_highlight_values(
                    highlight_points_raw, data()[[null.na.inputs$annotate.by]]
                )

                if (length(highlight_vals) > 0) {
                    fig <- apply_highlight_styling(
                        fig,
                        annotate.by = null.na.inputs$annotate.by,
                        highlight_vals = highlight_vals,
                        style = list(
                            color = isolate_fn(input$highlight.color),
                            size = isolate_fn(input$highlight.size),
                            border.color = isolate_fn(input$highlight.border.color),
                            border.width = isolate_fn(input$highlight.border.width)
                        ),
                        default.size = isolate_fn(input$size),
                        show.others = isolate_fn(input$show.others)
                    )
                }
            }

            # Create annotation parameters (used for both manual and auto annotations)
            annotation_params <- list(
                ax = isolate_fn(input$annotation.ax),
                ay = isolate_fn(input$annotation.ay),
                showarrow = isolate_fn(input$annotation.showarrow),
                arrowcolor = isolate_fn(input$annotation.arrowcolor),
                arrowhead = isolate_fn(input$annotation.arrowhead),
                arrowwidth = isolate_fn(input$annotation.arrowwidth),
                size = isolate_fn(input$annotation.size),
                color = isolate_fn(input$annotation.color)
            )

            selected <- isolate_fn(selected.data())
            if (!is.null(null.na.inputs$annotate.by) && !is.null(selected)) {
                # Create annotations for selected points using helper function
                annos <- create_selected_annotations(
                    selected_data = selected,
                    fig = fig,
                    annotate.by = isolate_fn(input$annotate.by),
                    annotation_params = annotation_params,
                    show.others = isolate_fn(input$show.others)
                )
            } else {
                annos <- NULL
            }

            # Auto-annotate highlighted points if enabled
            if (isTRUE(isolate_fn(input$highlight.auto.annotate)) &&
                !is.null(null.na.inputs$annotate.by) &&
                !is.null(highlight_points_raw) &&
                highlight_points_raw != "") {
                highlight_vals <- parse_highlight_values(
                    highlight_points_raw, data()[[null.na.inputs$annotate.by]]
                )

                if (length(highlight_vals) > 0) {
                    # Create annotations for highlighted points
                    highlight_annos <- create_highlight_annotations(
                        plot_data = plot_data,
                        fig = fig,
                        annotate.by = isolate_fn(input$annotate.by),
                        highlight_vals = highlight_vals,
                        x_col = isolate_fn(input$x.by),
                        y_col = isolate_fn(input$y.by),
                        annotation_params = annotation_params,
                        show.others = isolate_fn(input$show.others)
                    )

                    # Combine with existing annotations (avoiding duplicates)
                    annos <- merge_annotation_sets(annos, highlight_annos)
                }
            }

            fig <- fig |> layout(annotations = annos)


            if (isolate_fn(input$webgl)) {
                # Fix hover data issue with toWebGL() when there are layers without proper text attributes
                # Layers whose points share a single text element are typically background/other layers
                # that don't have meaningful hover data. These interfere with hover functionality when
                # converted to WebGL, so we skip hover info for them.
                if (!is.null(fig$x) && !is.null(fig$x$data)) {
                    for (i in seq_along(fig$x$data)) {
                        tr <- fig$x$data[[i]]
                        if (length(tr$text) == 1 && length(tr$x %||% tr$y) > 1) {
                            fig$x$data[[i]]$hoverinfo <- "skip"
                        }
                    }
                }
                fig <- fig |> toWebGL()
            }

            # Add fit lines if requested. Every read goes through isolate_fn so a
            # paused (Auto Update off) plot does not redraw for a fit-line tweak.
            #
            # Lines are fit to the values as plotted: dittoViz draws the points from
            # its adjusted columns (x.adjustment/x.adj.fxn and the y equivalents),
            # which p$cols_used names, so a fit to the raw columns would be drawn in
            # a different coordinate space from the points.
            x.plot <- p$cols_used$x.by
            y.plot <- p$cols_used$y.by
            want.fits <- isTRUE(isolate_fn(input$linear.model)) || isTRUE(isolate_fn(input$best.fit)) ||
                isTRUE(isolate_fn(input$custom.model.enable))
            numeric.xy <- is.numeric(plot_data[[x.plot]]) && is.numeric(plot_data[[y.plot]])
            if (want.fits && !numeric.xy) {
                notes <- c(notes, list(.structure_note(
                    paste(
                        "Fit lines need a numeric X and Y axis, so none are drawn while",
                        "an axis adjustment makes one categorical."
                    ),
                    id = "fit-lines-skipped"
                )))
            }
            fit_df <- if (numeric.xy) {
                plot_data[is.finite(plot_data[[x.plot]]) & is.finite(plot_data[[y.plot]]), , drop = FALSE]
            }

            # A color plotted as numbers is a gradient, not groups; grouping by it would
            # fit one line per distinct value.
            group_col <- blank_to_null(p$cols_used$color.by, plot_data, numeric_is_null = TRUE)
            # Whether the fit and model lines are listed in the legend (off by default).
            lines.in.legend <- isTRUE(isolate_fn(input$model.legend.show))

            # Linear model fits
            if (numeric.xy && isTRUE(isolate_fn(input$linear.model))) {
                fig <- .add_fit_lines_to_subplots(
                    fig = fig,
                    df = fit_df,
                    x.col = x.plot,
                    y.col = y.plot,
                    split.by = null.na.inputs$split.by,
                    group.col = group_col,
                    color_mapping = color_mapping,
                    line_color = isolate_fn(input$line.best.colour),
                    fit_type = "linear",
                    line_width = 3,
                    show.legend = lines.in.legend
                )
            } else if (numeric.xy && isTRUE(isolate_fn(input$best.fit))) {
                # LOESS smooth fit lines (only if linear model not selected)
                fig <- .add_fit_lines_to_subplots(
                    fig = fig,
                    df = fit_df,
                    x.col = x.plot,
                    y.col = y.plot,
                    split.by = null.na.inputs$split.by,
                    group.col = group_col,
                    color_mapping = color_mapping,
                    line_color = isolate_fn(input$line.best.colour),
                    fit_type = "loess",
                    span = isolate_fn(input$line.best.smoothness),
                    line_width = 3,
                    show.legend = lines.in.legend
                )
            }

            # User-defined custom model lines from the multiDynamicInput. Each
            # row supplies a model_type, formula, colour and width, plus any
            # backend-specific extra fields. Formula text is validated by
            # .safe_build_model() (allow-listed fit function + AST whitelist),
            # so no arbitrary code is executed.
            #
            # Formulas name the raw columns (e.g. `mpg ~ hp`), so the plotted values
            # are put under those names: a model is then fit to, and drawn over,
            # exactly what the points show.
            if (numeric.xy && isTRUE(isolate_fn(input$custom.model.enable))) {
                model_df <- fit_df
                model_df[[isolate_fn(input$x.by)]] <- fit_df[[x.plot]]
                model_df[[isolate_fn(input$y.by)]] <- fit_df[[y.plot]]

                model_rows <- isolate_fn(input$custom.models)
                if (!is.null(model_rows) && length(model_rows) > 0) {
                    for (row_name in names(model_rows)) {
                        row <- model_rows[[row_name]]
                        formula_text <- row$formula
                        if (is.null(formula_text) || !nzchar(trimws(formula_text))) {
                            next
                        }
                        # Collect extra fields beyond the known UI keys and
                        # forward them to the backend's fit function via ...
                        known_keys <- c("model_type", "formula", "line_colour", "line_width")
                        extra_args <- row[!names(row) %in% known_keys]
                        user_model <- do.call(.safe_build_model, c(
                            list(formula_text = formula_text,
                                 data         = model_df,
                                 fit_fn_name  = row$model_type,
                                 y.col        = isolate_fn(input$y.by),
                                 x.col        = isolate_fn(input$x.by)),
                            extra_args
                        ))
                        if (!is.null(user_model)) {
                            line_w <- suppressWarnings(as.numeric(row$line_width))
                            if (is.na(line_w)) line_w <- 2
                            backend <- get_model_backend(row$model_type)
                            fig <- .add_custom_model_lines_to_subplots(
                                fig           = fig,
                                df            = model_df,
                                x.col         = isolate_fn(input$x.by),
                                custom.models = setNames(list(user_model), row_name),
                                split.by      = null.na.inputs$split.by,
                                line_color    = row$line_colour %__% "#000000",
                                line_width    = line_w,
                                backend       = backend,
                                show.legend   = lines.in.legend
                            )
                        } else {
                            notes <- c(notes, list(.structure_note(
                                paste0(
                                    "Model '", row_name, "' was rejected. Put '", isolate_fn(input$y.by),
                                    "' alone on the left and '", isolate_fn(input$x.by), "' on the right, with ",
                                    "only data columns and basic math/transform terms ",
                                    "(e.g. '", isolate_fn(input$y.by), " ~ poly(",
                                    isolate_fn(input$x.by), ", 2)')."
                                ),
                                id = paste0("model-rejected-", row_name), type = "warning"
                            )))
                        }
                    }
                }
            }

            # Trajectories run through the group medians of the plotted values, taken
            # per facet panel. ggplotly drops the arrowheads of dittoViz's own, so each
            # path is drawn here, its head as an annotation arrow. Until the
            # Trajectories list has reported, the default paths stand in for it.
            traj.input <- isolate_fn(input$add.trajectory.by.groups)
            trajectories <- .trajectory_paths(
                if (is.null(traj.input)) get_default(defaults, "add.trajectory.by.groups", NULL) else traj.input
            )
            traj.group <- null.na.inputs$trajectory.group.by
            if (length(trajectories) > 0 && !is.null(traj.group) && traj.group %in% names(plot_data)) {
                if (!numeric.xy) {
                    notes <- c(notes, list(.structure_note(
                        paste(
                            "Trajectories need a numeric X and Y axis, so none are drawn while",
                            "an axis adjustment makes one categorical."
                        ),
                        id = "trajectories-skipped"
                    )))
                } else {
                    fig <- .add_trajectory_arrows(
                        fig,
                        df = plot_data,
                        x.col = x.plot,
                        y.col = y.plot,
                        group.col = traj.group,
                        trajectories = trajectories,
                        split.by = null.na.inputs$split.by,
                        arrow.size = isolate_fn(input$trajectory.arrow.size)
                    )
                }
            }

            # Custom size legend:
            # plotly drops the size legend when point size encodes a numeric
            # column (see plotly.R#705), so draw a manual circle legend from the
            # size scale when `size.by` is set. Hiding the legend hides this one too.
            fig <- add_size_legend(
                fig,
                data = data(),
                size.by = if (isFALSE(isolate_fn(input$legend.show))) NULL else null.na.inputs$size.by,
                limits = size.limits,
                size.range = size.range,
                title.size = isolate_fn(input$legend.title.size),
                text.size = isolate_fn(input$legend.text.size),
                start.y = isolate_fn(input$size.legend.y),
                start.x = isolate_fn(input$size.legend.x),
                font.family = isolate_fn(input$legend.font.family),
                font.color = isolate_fn(input$legend.font.color)
            )


            # Marginal distributions go on last: the helpers above treat any extra axis
            # as a facet panel, so none of them may see the marginals' axes (those
            # applied afterwards, in apply_uniform_styling(), skip them). They are
            # drawn from the plotted values, like the fit lines, and are not drawn on a
            # split plot or along an axis an adjustment has made categorical.
            marginal.top <- intersect(.marginal_types, isolate_fn(input$marginal.x))
            marginal.right <- intersect(.marginal_types, isolate_fn(input$marginal.y))
            if (length(marginal.top) || length(marginal.right)) {
                skip.note <- NULL
                if (!is.null(null.na.inputs$split.by)) {
                    skip.note <- "Marginal plots are not drawn on a split plot."
                    marginal.top <- marginal.right <- character(0)
                }
                if (length(marginal.top) && !is.numeric(plot_data[[x.plot]])) {
                    marginal.top <- character(0)
                    skip.note <- "Marginal plots need a numeric axis, so none are drawn along a categorical one."
                }
                if (length(marginal.right) && !is.numeric(plot_data[[y.plot]])) {
                    marginal.right <- character(0)
                    skip.note <- "Marginal plots need a numeric axis, so none are drawn along a categorical one."
                }
                if (!is.null(skip.note)) {
                    notes <- c(notes, list(.structure_note(skip.note, id = "marginals-skipped")))
                }

                # Groups as plotted, which also catches a numeric column an adjustment made
                # categorical; a numeric colour is a gradient and gives one distribution.
                color.plot <- p$cols_used$color.by
                marginal.groups <- if (!is.null(color.plot) && !is.numeric(plot_data[[color.plot]])) {
                    droplevels(as.factor(plot_data[[color.plot]]))
                }
                marginal.colors <- if (!is.null(marginal.groups)) {
                    marginal.levels <- levels(marginal.groups)
                    fallback <- rep_len(default_palette_values, length(marginal.levels))
                    cols <- if (!is.null(names(palette_values))) {
                        unname(palette_values[marginal.levels])
                    } else {
                        rep(NA_character_, length(marginal.levels))
                    }
                    cols[is.na(cols)] <- fallback[is.na(cols)]
                    setNames(cols, marginal.levels)
                } else {
                    palette_values[1]
                }

                fig <- add_marginal_plots(
                    fig,
                    x = plot_data[[x.plot]],
                    y = plot_data[[y.plot]],
                    groups = marginal.groups,
                    colors = marginal.colors,
                    top = marginal.top,
                    right = marginal.right,
                    top.size = isolate_fn(input$marginal.x.size),
                    right.size = isolate_fn(input$marginal.y.size),
                    opacity = isolate_fn(input$marginal.opacity),
                    bins = isolate_fn(input$marginal.bins),
                    binwidth = isolate_fn(input$marginal.binwidth),
                    density.adjust = isolate_fn(input$marginal.density.adjust),
                    rug.size = isolate_fn(input$marginal.rug.height),
                    rug.width = isolate_fn(input$marginal.rug.width),
                    show.axes = isTRUE(isolate_fn(input$marginal.axes))
                )
            }

            # Colour and shape each get a legend section, rather than ggplotly's one
            # entry per combination. Last, so the size legend and the marginals see
            # only the plot's own traces.
            fig <- .ensure_built(fig)
            color.plot <- p$cols_used$color.by
            shape.plot <- p$cols_used$shape.by
            if (!is.null(color.plot) && !is.null(shape.plot) && !is.numeric(plot_data[[color.plot]])) {
                fig <- split_color_shape_legend(
                    fig,
                    color.levels = levels(droplevels(as.factor(plot_data[[color.plot]]))),
                    shape.levels = levels(droplevels(as.factor(plot_data[[shape.plot]])))
                )
            }
            # plotly sizes each legend glyph from its trace's markers, so with size.by
            # the colour entries would come out at whatever size their first points
            # are. Size is read from the size legend instead; keep these uniform.
            if (!is.null(null.na.inputs$size.by)) {
                fig$x$layout$legend$itemsizing <- "constant"
            }

            list(
                fig = .ensure_built(fig), split.by = null.na.inputs$split.by, notes = notes,
                axis_by = cur_by, regen_keys = regen_keys
            )
        }
        base_scatterPlot <- cached_structure(
            draw_scatterPlot, input, session, data, params = params,
            extra = function() list(color.panel(), color_levels(), selected.data())
        )
        notify <- .structure_notifier(session)

        # The plot, styled: titles, fonts, axes, reference lines and legend, then a
        # wrapper's additions.
        generate_scatterPlot <- reactive({
            isolate_fn <- setup_auto_update_logic(input, params)
            base <- base_scatterPlot()
            notify(base)

            # Axis sides whose title text is regenerated rather than persisted, read
            # at render. The reads are isolated: the writes must not invalidate this.
            if (!identical(base$regen_keys, isolate(regen_keys_rv()))) {
                regen_keys_rv(base$regen_keys)
            }
            # When the x or y variable changes, drop any persisted manual title text
            # for that side so it regenerates for the new variable (position still
            # persists). Runs before finalize_manual_edits() in the same render pass.
            cur_by <- base$axis_by
            prev_by <- isolate(last_axis_by())
            if (!identical(cur_by, prev_by)) {
                if (is.null(prev_by) || !identical(cur_by$x, prev_by$x)) {
                    reset_axis_title_text(edit_store, "axis:x")
                }
                if (is.null(prev_by) || !identical(cur_by$y, prev_by$y)) {
                    reset_axis_title_text(edit_store, "axis:y")
                }
                last_axis_by(cur_by)
            }

            apply_uniform_styling(
                base$fig, input, isolate_fn,
                facet.by = base$split.by, fig.fn = fig.fn
            )
        })

        # Render the plot output
        output$scatterPlot <- renderPlotly({
            req(input$x.by, input$y.by, data())

            fig <- apply_render_margins(generate_scatterPlot(), input)
            # Restore manually repositioned legend/annotations/axis titles/colorbar
            # so they survive rebuilds, and wire up edit capture for this figure.
            fig <- finalize_manual_edits(
                fig, plot_source, edit_store, session,
                regen_keys = isolate(regen_keys_rv())
            )
            fig
        })

        # Download handler for source (plot + data)
        # Capture all UI inputs for the source download
        AllInputs <- reactive({
            x <- reactiveValuesToList(input)
            return(x)
        })

        plot_source_reactive <- reactive({
            collect_source_data(
                plot_reactive = generate_scatterPlot,
                inputs_reactive = AllInputs()
            )
        })

        output$download.source <- create_source_download_handler(
            data_list = plot_source_reactive,
            filename_base = "scatterPlot_source"
        )

        return(plot_source_reactive)
    })
}
