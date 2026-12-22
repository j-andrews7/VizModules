#' Server logic for BoxPlot module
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
#' @return The `moduleServer` function for the BoxPlot module.
#'
#' @import shiny
#' @import plotly
#' @importFrom stats na.omit
#' @importFrom colourpicker updateColourInput
#' @importFrom plotthis BoxPlot
#' @importFrom shinyjs hide show delay
#' @importFrom shinyWidgets updateMaterialSwitch
#' @importFrom ggplot2 coord_cartesian coord_flip
#'
#' @export
#' @author Jacob Martin, Jared Andrews
plotthis_BoxPlotServer <- function(id, data, hide.inputs = NULL, hide.tabs = NULL, defaults = NULL) {
    stopifnot(is.reactive(data))
    data <- require_data_frame(data)

    moduleServer(id, function(input, output, session) {
        params <- setup_reactive_defaults(defaults, input, session)

        # Constant for y-axis scaling to ensure highest box reaches ~90% of chart height


        # Hide individual inputs/tabs if specified. The inputs UI is injected by the
        # parent app via renderUI (and re-injected when the dataset changes), so the
        # hiding must be (re)applied after the controls exist in the DOM rather than
        # once at module initialization.
        if (!is.null(hide.inputs) || !is.null(hide.tabs)) {
            observeEvent(data(), {
                delay(100, {
                    hide_input(session, hide.inputs)
                    for (tab.name in hide.tabs) hideTab(inputId = "BoxPlotTabsetPanel", target = tab.name)
                })
            })
        }

        ns <- session$ns

        # Persist manual legend/annotation/colorbar repositioning across rebuilds.
        plot_source <- session$ns("box")
        edit_store <- setup_manual_edits(input, session, plot_source)

        default_palette_name <- "dittoColors"

        # Store last computed stats table for download
        palette_lookup <- flatten_palette_options(default_palettes()[["choices"]])
        default_palette_values <- palette_lookup[[default_palette_name]]
        if (is.null(default_palette_values) || length(default_palette_values) == 0) {
            default_palette_values <- if (length(palette_lookup) > 0) palette_lookup[[1]] else character(0)
        }

        palette_groups <- reactive({
            df <- data()
            if (is.null(df)) {
                return(character(0))
            }

            group_col <- input$group.by
            x_col <- input$x.data

            if (!is.null(group_col) && nzchar(group_col) && group_col %in% names(df)) {
                unique(na.omit(as.character(df[[group_col]])))
            } else if (!is.null(x_col) && nzchar(x_col) && x_col %in% names(df)) {
                unique(na.omit(as.character(df[[x_col]])))
            } else {
                character(0)
            }
        })

        # What the plot actually colours by. The picker is rebuilt whenever the group
        # set changes and is re-seeded from this same resolution, so the value it
        # then reports resolves to the palette already in use. A reactiveVal only
        # invalidates on a real change, so that costs nothing, while a colour the
        # user actually picks comes straight through.
        palette_store <- setup_group_colors(
            input, "palette.colours", palette_groups,
            default_palette_values, defaults, params
        )

        output$palette.selection <- renderUI({
            groups <- palette_groups()
            if (length(groups) == 0) {
                return(NULL)
            }

            initial_colors <- isolate(resolve_palette(
                groups, input$palette.colours, default_palette_values,
                default_group_colors(defaults, "palette.colours")
            ))

            # The picker is seeded with this, so it is also what the plot should be
            # drawing with from now until the user changes something. Setting it here
            # rather than waiting for the client to report back keeps the first draw
            # on the right palette.
            palette_store(initial_colors)

            multiColorPicker(
                ns("palette.colours"),
                label = "Plot colors",
                groups = groups,
                palette_options = default_palettes()[["choices"]],
                selected_palette = default_palette_name,
                colors = initial_colors,
                compact = TRUE
            )
        })

        # The comparisons on offer for the current x and group.by.
        pair_choices <- function() generate_pair_strings(data(), input$x.data, input$group.by)

        # The dragged x order the plot draws, NULL for the default one.
        x_order <- setup_level_order(input, session, data, reactive(input$x.data), defaults)

        # Update stat comparison pairs when x or group.by changes, selecting any
        # that defaults$stat.pairs names (all pairs are tested when none are).
        observeEvent(c(input$x.data, input$group.by), {
            req(input$x.data)
            pair_strings <- pair_choices()
            # Pause readers until the client echoes the new selection, otherwise
            # the plot renders once now and again when that echo lands.
            freezeReactiveValue(input, "stat.pairs")
            update_viz_select(session, "stat.pairs",
                choices = c("", pair_strings),
                selected = default_stat_pairs(defaults, pair_strings)
            )
        }, priority = 998)

        # Reset functionality
        observeEvent(input$reset, {
            updateCheckboxInput(session, "webgl", value = get_default(defaults, "webgl", TRUE, is.logical))
            char.choices <- c("", names(data())[vapply(data(), function(x) !is.numeric(x), logical(1))])
            num.choices <- c("", names(data())[vapply(data(), is.numeric, logical(1))])
            default.y <- get_default(defaults, "y.data", num.choices[2], function(x) x %in% num.choices)

            # Limits for the column y.data is being reset to. The y.data observer
            # only recomputes them when the selection changes, which a reset to the
            # current column does not.
            y.range <- .calculate_range(
                df = data(), data_col_y = default.y,
                axis_scale_factor = .y_axis_scale_factor, grouping = FALSE
            )
            max.y <- if (!is.null(y.range)) y.range$max else 1
            min.y <- if (!is.null(y.range)) y.range$min else 0

            # Data. Group By is the capped pool the UI offers (see plotthis_BoxPlotInputsUI()).
            group.choices <- discrete_choices(data(), keep = get_default(defaults, "group.by", NULL))
            update_viz_select(session, "group.by",
                selected = get_default(defaults, "group.by", "", function(x) x == "" || x %in% group.choices)
            )
            update_viz_select(session, "x.data",
                selected = get_default(defaults, "x.data", char.choices[2], function(x) x %in% char.choices)
            )
            update_viz_select(session, "y.data", selected = default.y)
            updateMaterialSwitch(session, "show.outliers",
                value = get_default(defaults, "show.outliers", TRUE, is.logical)
            )

            # Adjustments
            updateTextInput(session, "sort_x", value = get_default(defaults, "sort_x", ""))
            updateMaterialSwitch(session, "rotate", value = get_default(defaults, "rotate", FALSE, is.logical))
            reset.y.min <- get_default(defaults, "y.min", min.y, is.numeric)
            reset.y.max <- get_default(defaults, "y.max", max.y, is.numeric)
            y_range_store(list(min = reset.y.min, max = reset.y.max))
            updateNumericInput(session, "y.min", value = reset.y.min)
            updateNumericInput(session, "y.max", value = reset.y.max)

            # Points
            updateMaterialSwitch(session, "add.points", value = get_default(defaults, "add.points", FALSE, is.logical))
            updateNumericInput(session, "pt.size", value = get_default(defaults, "pt.size", 1, is.numeric))
            updateNumericInput(session, "pt.alpha", value = get_default(defaults, "pt.alpha", 1, is.numeric))
            updateNumericInput(session, "jitter.width", value = get_default(defaults, "jitter.width", 0.3, is.numeric))
            updateNumericInput(session, "boxplot.width", value = get_default(defaults, "boxplot.width", 0.8, is.numeric))

            # Colors
            updateColourInput(session, "pt.color",
                value = get_default(defaults, "pt.color", "#000000")
            )

            # Annotations
            updateTextInput(session, "highlight", value = get_default(defaults, "highlight", ""))
            updateColourInput(session, "highlight.colour",
                value = get_default(defaults, "highlight.colour", "#000000")
            )
            updateNumericInput(session, "highlight.size",
                value = get_default(defaults, "highlight.size", 1, is.numeric)
            )
            updateNumericInput(session, "highlight.alpha",
                value = get_default(defaults, "highlight.alpha", 1, is.numeric)
            )

            # Facet
            update_viz_select(session, "facet.by",
                selected = get_default(defaults, "facet.by", "", function(x) x == "" || x %in% char.choices)
            )
            update_viz_select(session, "facet.scale",
                selected = get_default(defaults, "facet.scale", "fixed")
            )
            updateNumericInput(session, "facet.ncol", value = get_default(defaults, "facet.ncol", NA, is.numeric))
            updateNumericInput(session, "facet.nrow", value = get_default(defaults, "facet.nrow", NA, is.numeric))
            updateMaterialSwitch(session, "facet.by.row",
                value = get_default(defaults, "facet.by.row", TRUE, is.logical)
            )

            # Action Button
            # Group colors
            reset_group_colors(session, "palette.colours", defaults, palette_groups(), default_palette_values)

            reset_plotly_inputs(session, defaults)
            reset_manual_edits(edit_store)
            reset_legend_inputs(session, defaults)

            # Lines
            reset_lines_inputs(session, defaults = defaults)

            # Axes
            reset_axes_inputs(session, defaults)

            # Stats
            reset_stats_inputs(session, defaults, pair_choices())
        })

        # How high the significance brackets will reach, so the y-axis can reserve
        # room for them rather than have the plot drawn with them clipped.
        stat_headroom <- function() {
            if (!isTRUE(input$stats.enabled)) {
                return(NULL)
            }
            # Rotated, the values run along the x-axis and no brackets are drawn;
            # under a free scale plotthis drops the limits and each panel spans its
            # own data, so there is no shared limit to reserve room in.
            if (isTRUE(input$rotate) || .box_free_y(input$facet.by, input$facet.scale)) {
                return(NULL)
            }

            stat_bracket_headroom(
                # Measured against the x order drawn, which sets which brackets
                # can share a level.
                df = .box_ordered_data(
                    data(), input$x.data, input$sort_x, x_order(), blank_to_null(input$group.by)
                )$data,
                x = input$x.data, y = input$y.data,
                # A numeric group.by is a fill gradient, not a nested grouping,
                # exactly as the render treats it.
                group.by = blank_to_null(input$group.by, data(), numeric_is_null = TRUE),
                facet.by = blank_to_null(input$facet.by),
                per.facet = isTRUE(input$stat.per.facet),
                input = input,
                dodge.width = .PLOTTHIS_DODGE_WIDTH
            )
        }

        # What the plot actually draws with. The limits are pushed into the y.min and
        # y.max controls below, which is a client round-trip; reading the store rather
        # than the raw inputs means the echo of a limit just set costs no rebuild.
        y_range_store <- setup_axis_range(
            input, session,
            headroom = stat_headroom, params = params
        )

        # Update y-axis range when y data column is changed. Limits given as
        # y.min/y.max defaults stand until y.data first changes.
        seeded_limits <- .seed_axis_limits(defaults, "y.min", "y.max")
        observeEvent(input$y.data, {
            y_range <- .calculate_range(df = data(), data_col_y = input$y.data, axis_scale_factor = .y_axis_scale_factor, grouping = FALSE)
            y_range <- seeded_limits(y_range, input$y.data)
            if (!is.null(y_range)) {
                y_range_store(list(min = y_range$min, max = y_range$max))
                updateNumericInput(session, "y.max", value = y_range$max)
                updateNumericInput(session, "y.min", value = y_range$min)
            }
            # Just after setup_axis_range()'s observer and before the render, so the
            # plot draws once with the new column's limits rather than the old ones.
        }, priority = 999)

        observeEvent(c(input$facet.by, input$x.data),
            {
                req(!is.null(input$facet.by), !is.null(input$x.data))
                if (input$facet.by == input$x.data) {
                    # Pause readers until the client echoes the new scale, else the
                    # plot renders once now and again when that echo lands.
                    freezeReactiveValue(input, "facet.scale")
                    update_viz_select(session, "facet.scale", selected = "free_x")
                }
            },
            ignoreInit = FALSE, priority = 998
        )

        observeEvent(input$facet.by, {
            toggle_facet_title_inputs(session, nz_value(input$facet.by), hidden = hide.inputs)
        })

        # The plot itself: everything that changes what is drawn, with the stats
        # table and any notes raised along the way. It is cached (see
        # cached_structure()), so it must have no side effects; the styling
        # inputs are applied to it in generate_BoxPlot().
        draw_BoxPlot <- function(isolate_fn) {
            notes <- list()
            stats_df <- NULL

            # Resolved server-side, so they already clear any significance brackets.
            y.limits <- isolate_fn(y_range_store())

            # Facet By Null option Upstream:
            facet.by <- NULL
            if (nz_value(isolate_fn(input$facet.by))) {
                facet.by <- isolate_fn(input$facet.by)
            }

            group.by <- NULL
            if (nz_value(isolate_fn(input$group.by))) {
                group.by <- isolate_fn(input$group.by)
            }

            # The x order -- Sort X By when set, else the dragged X Order -- is set
            # on the frame itself, so the plot, the tests and the brackets all
            # read the same one. Faceted, every panel shares it.
            x.col <- isolate_fn(input$x.data)
            ordered <- .box_ordered_data(
                data(), x.col, isolate_fn(input$sort_x), isolate_fn(x_order()), group.by
            )
            if (!ordered$sort.ok) {
                notes <- c(notes, list(.structure_note(
                    paste0(
                        "'Sort X By' was ignored. Use data columns with basic math and ",
                        "summary functions only (e.g. 'mean(", isolate_fn(input$y.data), ")')."
                    ),
                    id = "sort-x-ignored", type = "warning"
                )))
            }
            df <- ordered$data
            highlight <- validate_expression(isolate_fn(input$highlight), names(data()))

            # Convert NA to NULL for facet.ncol and facet.nrow
            facet.ncol <- na_to_null(isolate_fn(input$facet.ncol))
            facet.nrow <- na_to_null(isolate_fn(input$facet.nrow))

            palette_values <- resolve_palette(
                isolate_fn(palette_groups()),
                isolate_fn(palette_store()),
                default_palette_values,
                default_group_colors(defaults, "palette.colours")
            )
            palcolor_arg <- NULL
            if (!is.null(palette_values) && length(palette_values) > 0) {
                # BoxPlot expects a named list for palcolor when manually setting colors
                palcolor_arg <- as.list(palette_values)
            }

            theme_args <- create_ggplot_axis_style(input, isolate_fn = isolate_fn)

            # A numeric group.by is not a nesting (the UI only offers categorical
            # columns, but a default can name one); ignore it, as the stats do.
            if (!is.null(group.by) && is.numeric(df[[group.by]])) {
                group.by <- NULL
            }
            facet <- .plotthis_facet(df, facet.by)
            p <- BoxPlot(
                data = facet$data,
                x = x.col,
                y = isolate_fn(input$y.data),
                flip = isolate_fn(input$rotate),
                theme = "theme_this",
                theme_args = theme_args,
                y_max = y.limits$max,
                y_min = y.limits$min,
                add_point = isolate_fn(input$add.points),
                pt_size = isolate_fn(input$pt.size),
                pt_alpha = isolate_fn(input$pt.alpha),
                jitter_width = .box_num(isolate_fn(input$jitter.width), 0.3),
                pt_color = isolate_fn(input$pt.color),
                palcolor = palcolor_arg,
                facet_by = facet$facet.by,
                facet_scales = isolate_fn(input$facet.scale),
                facet_ncol = facet.ncol,
                facet_nrow = facet.nrow,
                facet_byrow = isolate_fn(input$facet.by.row),
                group_by = group.by,
                highlight = highlight,
                highlight_color = isolate_fn(input$highlight.colour),
                highlight_size = isolate_fn(input$highlight.size),
                highlight_alpha = isolate_fn(input$highlight.alpha)
            )

            # plotthis only raises the top of the value axis to y_max; a limit below
            # the data's maximum has to be set on the plot. Under a free scale it sets
            # no limits at all.
            top <- .box_num(y.limits$max, NULL)
            limits <- p$coordinates$limits$y
            if (!is.null(top) && !is.null(limits)) {
                set_limits <- if (isTRUE(isolate_fn(input$rotate))) coord_flip else coord_cartesian
                p <- suppressMessages(p + set_limits(ylim = c(limits[1], top)))
            }
            fig <- ggplotly(p)
            # plotthis never draws outliers. They would repeat points already shown.
            if (isTRUE(isolate_fn(input$show.outliers)) && !isTRUE(isolate_fn(input$add.points))) {
                fig <- .show_box_outliers(fig)
            }
            # Put the boxes back on the coordinates ggplot dodged them to, which is
            # where the jitter points already are.
            fig <- .align_box_positions(
                fig,
                dodge.width = .PLOTTHIS_DODGE_WIDTH,
                box.width = .box_num(isolate_fn(input$boxplot.width), 0.8)
            )
            if (!is.null(facet.by) && nzchar(facet.by)) {
                fig <- apply_facet_subplot_spacing(
                    fig,
                    spacing = c(isolate_fn(input$subplot.margin.x), isolate_fn(input$subplot.margin.y)),
                    ncol = facet.ncol,
                    nrow = facet.nrow
                )
            }

            # Statistical annotations
            if (isolate_fn(input$stats.enabled)) {
                stat_pairs <- parse_pair_strings(
                    isolate_fn(input$stat.pairs), .group_levels(df[[group.by %||% x.col]])
                )
                stats_df <- compute_pairwise_stats(
                    df = df, x = x.col,
                    y = isolate_fn(input$y.data), pairs = stat_pairs,
                    test = isolate_fn(input$stat.test),
                    p.adjust.method = isolate_fn(input$stat.p.adjust),
                    paired = isolate_fn(input$stat.paired),
                    group.by = group.by, facet.by = facet.by,
                    per.facet = isolate_fn(input$stat.per.facet),
                    sig.threshold = isolate_fn(input$stat.sig.threshold)
                )

                if (isTRUE(isolate_fn(input$rotate))) {
                    # Rotated, the values run along the x-axis and there is no room
                    # above them for brackets. The tests still reach the source download.
                    notes <- c(notes, list(.brackets_skipped_note()))
                } else {
                    stat_result <- create_stat_annotations(
                        stats_df = stats_df, fig = fig, df = df,
                        x = x.col, y = isolate_fn(input$y.data),
                        display = isolate_fn(input$stat.display),
                        hide.ns = isolate_fn(input$stat.hide.ns),
                        sig.threshold = isolate_fn(input$stat.sig.threshold),
                        line.color = isolate_fn(input$stat.line.color),
                        line.width = isolate_fn(input$stat.line.width),
                        bracket.style = isolate_fn(input$stat.bracket.style),
                        group.by = group.by, facet.by = facet.by,
                        step.increase = isolate_fn(input$stat.step.increase),
                        text.bump = isolate_fn(input$stat.text.bump),
                        bracket.inset = isolate_fn(input$stat.bracket.inset),
                        # Brackets between two groups sit on the same slot centres
                        # .align_box_positions() puts the boxes on.
                        dodge.width = .PLOTTHIS_DODGE_WIDTH,
                        # plotthis drops the y limits under a free scale, so each
                        # panel spans its own data and needs its own bracket heights.
                        free.y = .box_free_y(facet.by, isolate_fn(input$facet.scale))
                    )

                    fig <- apply_stat_annotations(
                        fig,
                        stat_result,
                        y.min = y.limits$min,
                        y.max = y.limits$max
                    )
                }
            }


            # Hide jitter points from legend if they are shown
            if (isolate_fn(input$add.points)) {
                fig <- .hide_jitter_from_legend(fig)
            }

            # Many points draw far faster with WebGL (see auto_webgl()).
            if (!isFALSE(isolate_fn(input$webgl))) {
                fig <- auto_webgl(fig)
            }

            # Nothing was tested when stats are off, so the source download gets no
            # table from an earlier figure.
            list(fig = .ensure_built(fig), facet.by = facet.by, stats = stats_df, notes = notes)
        }
        base_BoxPlot <- cached_structure(
            draw_BoxPlot, input, session, data, params = params,
            extra = function() list(y_range_store(), palette_groups(), palette_store(), x_order())
        )
        notify <- .structure_notifier(session)

        # The stats table behind the brackets drawn, for the source download.
        last_stats_df <- reactive(base_BoxPlot()$stats)

        # The plot, styled: titles, fonts, axes, reference lines and legend.
        generate_BoxPlot <- reactive({
            isolate_fn <- setup_auto_update_logic(input, params)
            base <- base_BoxPlot()
            notify(base)
            apply_uniform_styling(base$fig, input, isolate_fn,
                facet.by = base$facet.by, padding.axes = "x"
            )
        })

        # Returning all UI inputs:
        AllInputs <- reactive({
            x <- reactiveValuesToList(input)
            x
        })
    
        # Render the plot output
        output$BoxPlot <- renderPlotly({
            req(input$x.data, input$y.data)
            fig <- apply_render_margins(generate_BoxPlot(), input)

            fig <- finalize_manual_edits(fig, plot_source, edit_store, session)

            fig
        })

        # Download handler for source (plot + data + stats)
        plot_source_reactive <- reactive({
            collect_source_data(
                plot_reactive = generate_BoxPlot,
                stats_reactive = last_stats_df,
                inputs_reactive = AllInputs()
            )
        })

        output$download.source <- create_source_download_handler(
            data_list = plot_source_reactive,
            filename_base = "BoxPlot_source"
        )

        return(plot_source_reactive)
    })
}


#' Draw the outlier points of a figure's boxes
#'
#' With `boxpoints` off, plotly also runs the whiskers to the extremes; turning it
#' on stops them at 1.5 times the interquartile range. The points take the box's
#' line colour, as ggplot2 draws them.
#'
#' @param fig A plotly figure.
#' @return `fig` with outliers on its box traces.
#'
#' @author Jared Andrews
#' @rdname INTERNAL_show_box_outliers
#' @keywords internal
.show_box_outliers <- function(fig) {
    fig$x$data <- lapply(fig$x$data, function(tr) {
        if (identical(tr$type, "box")) {
            tr$boxpoints <- "outliers"
            tr$marker$color <- tr$line$color
            tr$marker$opacity <- 1
        }
        tr
    })
    fig
}


#' Does a box plot give each facet panel its own y scale?
#'
#' plotthis applies `y_min`/`y_max` only when the y scale is shared; under a free
#' one each panel spans its own data, so its brackets must be measured per panel.
#'
#' @param facet.by The `facet.by` input.
#' @param facet.scale The `facet.scale` input.
#'
#' @return `TRUE` when the plot is faceted and `facet.scale` is `"free"` or
#'   `"free_y"`.
#'
#' @author Jared Andrews
#' @rdname INTERNAL_box_free_y
#' @keywords internal
.box_free_y <- function(facet.by, facet.scale) {
    nz_value(facet.by) && isTRUE(facet.scale %in% c("free", "free_y"))
}


#' The box plot's data with its x levels in the order drawn
#'
#' A Sort X By key wins over the dragged X Order. Either way the order is set on
#' the frame as factor levels, which plotthis keeps, and which the tests and
#' brackets read, so all three agree. The key is evaluated once per x level over
#' all the data, as [plotthis::BoxPlot()]'s `sort_x` does, so a faceted plot
#' shares one order across its panels.
#'
#' @param df The module's data.
#' @param x The x column.
#' @param sort.text The Sort X By text.
#' @param x.order The dragged order, or `NULL`.
#' @param group.by The nested grouping column, or `NULL`. plotthis draws a
#'   character column in its order of appearance, so the levels of this and `x`
#'   are set to that for the brackets to follow.
#'
#' @return `list(data, sort.ok)`; `sort.ok` is `FALSE` when a non-blank key was
#'   rejected or could not be evaluated, and was therefore ignored.
#'
#' @author Jared Andrews
#' @rdname INTERNAL_box_ordered_data
#' @keywords internal
.box_ordered_data <- function(df, x, sort.text, x.order = NULL, group.by = NULL) {
    sort.levels <- NULL
    sort.ok <- TRUE
    if (nz_value(sort.text) && nzchar(trimws(sort.text))) {
        # The typed text is code, so it has to clear the same AST check as every
        # other user expression before it is evaluated.
        sort.x <- suppressWarnings(.validate_expression_with(sort.text, names(df), .sort_allowed_calls()))
        sort.levels <- .box_sort_levels(df, x, sort.x)
        sort.ok <- !is.null(sort.levels)
    }
    df <- apply_level_order(df, x, sort.levels %__% x.order)
    for (col in intersect(c(x, group.by), names(df))) {
        if (is.character(df[[col]])) {
            df[[col]] <- factor(df[[col]], levels = .group_levels(df[[col]]))
        }
    }
    list(data = df, sort.ok = sort.ok)
}


#' The x levels ordered by a sort key
#'
#' Mirrors [plotthis::BoxPlot()]'s `sort_x`: the key is summarised per x level
#' and the levels are arranged by it, ascending, ties kept in their default order.
#'
#' @param df The module's data.
#' @param x The x column.
#' @param sort.x A validated sort expression, or `NULL`.
#'
#' @return A character vector of levels, or `NULL` when there is no key or it
#'   does not give one value per level.
#'
#' @importFrom dplyr summarise group_by across all_of
#'
#' @author Jared Andrews
#' @rdname INTERNAL_box_sort_levels
#' @keywords internal
.box_sort_levels <- function(df, x, sort.x) {
    if (is.null(sort.x) || is.null(df) || !nz_value(x) || !x %in% names(df)) {
        return(NULL)
    }
    expr <- str2lang(sort.x)
    summ <- tryCatch(
        suppressWarnings(summarise(
            group_by(df, across(all_of(x))),
            .sort_x = !!expr, .groups = "drop"
        )),
        error = function(e) NULL
    )
    if (is.null(summ) || anyDuplicated(summ[[x]]) || !is.atomic(summ$.sort_x)) {
        return(NULL)
    }
    lv <- as.character(summ[[x]][order(summ$.sort_x, method = "radix")])
    lv[!is.na(lv)]
}
