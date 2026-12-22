#' Input UI components for the AreaPlot module
#'
#' This should be placed in the UI where the inputs should be shown, with an `id`
#' that matches the `id` used in the `plotthis_AreaPlotServer()` and `plotthis_AreaPlotOutputUI()` functions.
#'
#' @details The user inputs for this module are separated from the outputs to allow for
#' more flexible UI design.
#'
#' The inputs will automatically be organized into a grid layout via the `organize_inputs()` function,
#' with `columns` controlling the number of columns in the grid.
#'
#' Defaults can be set for each input by providing a named list of values to the `defaults` argument.
#' Nearly all parameters for [plotthis::AreaPlot()] can be set via these inputs, so see the help
#' for that function for an exhaustive list.
#'
#' @section Plot parameters not implemented or with altered functionality:
#' The following [plotthis::AreaPlot()] parameters are not available via UI inputs:
#'
#' - `xlab` - X-axis label (plotly allows interactive editing)
#' - `ylab` - Y-axis label (plotly allows interactive editing)
#' - `title` - Plot title (plotly allows interactive editing)
#' - `subtitle` - Plot subtitle (not supported in plotly)
#' - `aspect.ratio` - Aspect ratio control (handled by plotly layout)
#' - `legend.position` - Legend positioning (plotly allows interactive repositioning)
#' - `split_by` - Split variable (returns a patchwork object, not supported in plotly), use `facet_by` instead
#' - `design` - Only applies if `split_by` is used
#' - `split_by_sep` - Only applies if `split_by` is used
#' - `axes` - Only applies if `split_by` is used
#' - `axis_titles` - Only applies if `split_by` is used
#' - `guides` - Only applies if `split_by` is used
#' - `byrow` - Only applies if `split_by` is used
#' - `nrow` - Only applies if `split_by` is used
#' - `ncol` - Only applies if `split_by` is used
#' - `x_sep` - Separator for multiple x columns (not yet implemented)
#' - `group_by_sep` - Separator for multiple group_by columns (not yet implemented)
#' - `group_name` - Group/fill legend name (not yet implemented)
#' - `palette` - Managed internally via the palette selection UI
#' - `palreverse` - Reverse the color palette (not yet implemented)
#' - `x_text_angle` - X-axis text angle (handled by axis.tickangle.x)
#' - `keep_empty` - Keep empty factor levels (not yet implemented)
#' - `keep_na` - Keep NA values (not yet implemented)
#' - `seed` - Random seed (not applicable)
#' - `combine` - Combine multiple plots (not applicable for plotly)
#' - `legend.direction` - Managed position of legend however this can be handled via plotly
#'
#' @section Plot parameters and defaults:
#' The following [plotthis::AreaPlot()] parameters can be accessed via UI inputs and/or the `defaults` argument:
#'
#' - `x` - X-axis variable (UI: "X values", default: 2nd categorical variable)
#' - `y` - Y-axis variable (UI: "Y values", default: 2nd numeric variable)
#' - `group_by` - Grouping variable for area fill (UI: "Group by", default: first categorical variable
#'   other than `x.data`, or "")
#' - `facet_by` - Faceting variable (UI: "Facet by", default: "")
#' - `facet_scales` - Facet scale behavior (UI: "Facet scale", default: "fixed")
#' - `facet_ncol` - Number of facet columns (UI: "Columns", default: NULL)
#' - `facet_nrow` - Number of facet rows (UI: "Rows", default: NULL)
#' - `facet_byrow` - Facet ordering direction (UI: "Facet by row", default: TRUE)
#' - `palcolor` - Custom color values (UI: palette picker, derived from palette)
#' - `alpha` - Area fill transparency (UI: "Alpha", default: 1)
#' - `scale_y` - Scale y-axis by total (UI: "Scale y-axis by total", default: FALSE)
#'
#' @section Parameters controlling additional functionality:
#' The following parameters implementing new functionality or controlling plotly-specific features are also available:
#'
#' - `title.font.size` - Plot title font size (UI: "Title Size", default: 26)
#' - `title.font.family` - Font family for title text (UI: "Title Font", default: "Arial")
#' - `title.font.color` - Color for plot title (UI: "Title Color", default: "#000000")
#' - `axis.title.font.size` - Axis title font size (UI: "Axis Title Size", default: 18)
#' - `axis.title.font.color` - Axis title font color (UI: "Axis Title Color", default: "#000000")
#' - `axis.title.font.family` - Axis title font family (UI: "Axis Title Font", default: "Arial")
#' - `axis.showline` - Show axis border lines (UI: "Show axis lines", default: TRUE)
#' - `axis.mirror` - Mirror axis lines on opposite side (UI: "Mirror axis lines", default: TRUE)
#' - `show.grid.x` - Show X-axis major gridlines (UI: "Show X major gridlines", default: TRUE)
#' - `show.grid.y` - Show Y-axis major gridlines (UI: "Show Y major gridlines", default: TRUE)
#' - `axis.linecolor` - Color of axis lines (UI: "Axis line color", default: "black")
#' - `axis.linewidth` - Width of axis lines (UI: "Axis line width", default: 0.5)
#' - `axis.tickfont.size.x` - Size of x-axis tick labels (UI: "X Tick Label Size", default: 12)
#' - `axis.tickfont.size.y` - Size of y-axis tick labels (UI: "Y Tick Label Size", default: 12)
#' - `axis.tickfont.color.x` - Color of x-axis tick labels (UI: "X Tick Label Color", default: "black")
#' - `axis.tickfont.color.y` - Color of y-axis tick labels (UI: "Y Tick Label Color", default: "black")
#'   (`axis.tickfont.size` and `axis.tickfont.color` in `defaults` set both axes)
#' - `axis.tickfont.family` - Font family for tick labels (UI: "Tick label font", default: "Arial")
#' - `axis.tickangle.x` - Rotation angle for X-axis tick labels (UI: "X-axis tick label angle", default: 0)
#' - `axis.tickangle.y` - Rotation angle for Y-axis tick labels (UI: "Y-axis tick label angle", default: 0)
#' - `axis.ticks` - Position of tick marks (UI: "Tick position", default: "outside")
#' - `axis.tickcolor` - Color of tick marks (UI: "Tick mark color", default: "black")
#' - `axis.ticklen` - Length of tick marks (UI: "Tick mark length", default: 5)
#' - `axis.tickwidth` - Width of tick marks (UI: "Tick mark width", default: 1)
#' - `axis.scientific` - Write numeric tick labels in scientific notation (UI: "Scientific Notation Ticks",
#'   default: FALSE; when off they never switch to it). See [apply_tick_notation()]
#' - `axis.padding.x` - Space between the data and the plot area's edges along X, as a fraction of the
#'   data's extent at each end (UI: "X Axis Padding", default: NA = the plot's own). See [apply_axis_padding()]
#' - `axis.padding.y` - Space between the data and the plot area's edges along Y, as a fraction of the
#'   data's extent at each end (UI: "Y Axis Padding", default: NA = the plot's own). See [apply_axis_padding()]
#' - `legend.show` - Show the legend and any colorbar (UI: "Show Legend", default: TRUE)
#' - `legend.font.family` - Font family of the legend title and labels (UI: "Legend Font", default: "Arial")
#' - `legend.font.color` - Font color of the legend title and labels (UI: "Legend Font Color", default: "#000000")
#' - `legend.title.size` - Legend title font size (UI: "Legend Title Size", default: 14)
#' - `legend.text.size` - Legend entry label font size (UI: "Legend Text Size", default: 12)
#' - `hline.intercepts` - Y-coordinates for horizontal reference lines (UI: "Y-intercepts", default: "")
#' - `hline.colors` - Colors for horizontal lines (UI: "Colors", default: "#000000")
#' - `hline.widths` - Widths for horizontal lines (UI: "Widths", default: "1")
#' - `hline.linetypes` - Line types for horizontal lines (UI: "Line types", default: "dashed")
#' - `hline.opacities` - Opacities for horizontal lines (UI: "Opacities (0-1)", default: "1")
#' - `vline.intercepts` - X-coordinates for vertical reference lines (UI: "X-intercepts", default: "")
#' - `vline.colors` - Colors for vertical lines (UI: "Colors", default: "#000000")
#' - `vline.widths` - Widths for vertical lines (UI: "Widths", default: "1")
#' - `vline.linetypes` - Line types for vertical lines (UI: "Line types", default: "dashed")
#' - `vline.opacities` - Opacities for vertical lines (UI: "Opacities (0-1)", default: "1")
#' - `abline.slopes` - Slopes for diagonal reference lines (UI: "Slopes", default: "")
#' - `abline.intercepts` - Y-intercepts for diagonal lines (UI: "Y-intercepts", default: "")
#' - `abline.colors` - Colors for diagonal lines (UI: "Colors", default: "#000000")
#' - `abline.widths` - Widths for diagonal lines (UI: "Widths", default: "1")
#' - `abline.linetypes` - Line types for diagonal lines (UI: "Line types", default: "dashed")
#' - `abline.opacities` - Opacities for diagonal lines (UI: "Opacities (0-1)", default: "1")
#' - `palette.colours` - Named character vector mapping group levels to colors, e.g.
#'   `c(A = "#FF0000", B = "blue")` (UI: "Plot colors"). Seeds the picker; unnamed groups fall
#'   back to the default palette and user edits take precedence.
#' - `single.fill.color` - Fill color used when no grouping is set (UI: "Fill color")
#'
#' @param id The ID for the Shiny module.
#' @param data The data frame used for plot generation.
#' @param defaults A named list of default values for the inputs. An entry may also be a
#'   [shiny::reactive()] or [shiny::reactiveVal()]; it is resolved with [shiny::isolate()] to
#'   seed the control, and the module then keeps it live (see [setup_reactive_defaults()]).
#' @param title An optional title for the UI grid.
#' @param columns Number of columns for the UI grid.
#' @return A Shiny tagList containing the UI elements
#'
#' @importFrom colourpicker colourInput
#' @import shiny
#' @importFrom shinyWidgets materialSwitch
#' @importFrom shinyBS tipify
#'
#' @export
#' @author Jacob Martin, Jared Andrews
#' @seealso [plotthis::AreaPlot()], [VizModules::organize_inputs()],
#' [VizModules::plotthis_AreaPlotOutputUI()], [VizModules::plotthis_AreaPlotServer()], [VizModules::plotthis_AreaPlotApp()]
#' @examplesIf interactive()
#' library(VizModules)
#' # Needs at least 2 categorical variables for grouping and x-axis
#' mtcars$cyl <- as.factor(mtcars$cyl)
#' mtcars$gear <- as.factor(mtcars$gear)
#' plotthis_AreaPlotInputsUI("areaPlot", mtcars)
plotthis_AreaPlotInputsUI <- function(id, data, defaults = NULL, title = NULL, columns = 2) {
    ns <- NS(id)

    # Get variables of data.
    choices <- c("", names(data))

    # Get numeric variables of data.
    num.choices <- c("", names(data)[vapply(data, is.numeric, logical(1))])
    cat.choices <- c("", names(data)[vapply(data, function(x) !is.numeric(x), logical(1))])
    # Group By and Facet By offer every categorical column but the X column,
    # matching what the server offers once X changes and on Reset.
    x.default <- get_default(defaults, "x.data", cat.choices[2], function(x) x %in% cat.choices)
    group_facet_choices <- setdiff(cat.choices, x.default)
    # Group By also leaves out categoricals with too many levels to draw (an ID
    # column asks for one area per row), unless the caller asked for one.
    group.choices <- setdiff(discrete_choices(data, keep = get_default(defaults, "group.by", NULL)), x.default)
    group.fallback <- c(group.choices, "")[1]

    selected <- list(
        "x", "y", "group_by", "scale_y",
        "facet_by", "facet_scales", "facet_ncol", "facet_nrow", "facet_byrow",
        "alpha"
    )

    documentParameters <- get_documentation(
        package_name = "plotthis::AreaPlot", type = "param",
        selected = selected, cap = TRUE
    )
    inputs <- list(
        "Data" = tagList(
            tipify(viz_select_input(ns("x.data"), "X Values",
                selected = x.default,
                choices = cat.choices[nzchar(cat.choices)]
            ), documentParameters$x, placement = "top", options = list(container = "body")),
            tipify(viz_select_input(ns("y.data"), "Y Values",
                selected = get_default(
                    defaults, "y.data", num.choices[2],
                    function(x) x %in% num.choices
                ),
                choices = num.choices[nzchar(num.choices)]
            ), documentParameters$y, placement = "top", options = list(container = "body")),
            tipify(viz_select_input(ns("group.by"), "Group By",
                selected = get_default(
                    defaults, "group.by", group.fallback,
                    function(x) x %in% c("", group.choices)
                ),
                choices = c("", group.choices)
            ), documentParameters$group_by, placement = "top", options = list(container = "body")),
            tipify(materialSwitch(ns("scale.y"), "Scale Y-Axis by Total",
                value = get_default(defaults, "scale.y", FALSE, is.logical),
                status = "success"
            ), documentParameters$scale_y, placement = "top", options = list(container = "body"))
        ),
        "Facet" = tagList(
            tipify(viz_select_input(ns("facet.by"), "Facet By",
                selected = get_default(
                    defaults, "facet.by", "",
                    function(x) x %in% c(group_facet_choices, "")
                ),
                choices = c(intersect(group_facet_choices, facet_check(data)), "")
            ), documentParameters$facet_by, placement = "top", options = list(container = "body")),
            tipify(viz_select_input(ns("facet.scale"), "Facet Scale",
                selected = get_default(
                    defaults, "facet.scale", "fixed",
                    function(x) x %in% c("fixed", "free", "free_x", "free_y")
                ),
                choices = c("fixed", "free", "free_x", "free_y")
            ), documentParameters$facet_scales, placement = "top", options = list(container = "body")),
            tipify(numericInput(ns("facet.ncol"), "Columns",
                value = get_default(defaults, "facet.ncol", NA, is.numeric),
                min = 0, max = 20
            ), documentParameters$facet_ncol, placement = "top", options = list(container = "body")),
            tipify(numericInput(ns("facet.nrow"), "Rows",
                value = get_default(defaults, "facet.nrow", NA, is.numeric),
                min = 0, max = 20
            ), documentParameters$facet_nrow, placement = "top", options = list(container = "body")),
            tipify(materialSwitch(ns("facet.by.row"), "Facet By Row",
                value = get_default(defaults, "facet.by.row", TRUE, is.logical),
                status = "success"
            ), documentParameters$facet_byrow, placement = "top", options = list(container = "body")),
            uniform_subplot_spacing_inputs_ui(ns, defaults)
        ),
        "Aesthetics" = tagList(
            uiOutput(ns("palette.selection")),
            tipify(numericInput(ns("alpha"), "Alpha",
                value = get_default(defaults, "alpha", 1, is.numeric),
                min = 0, max = 1
            ), documentParameters$alpha, placement = "top", options = list(container = "body"))
        ),
        "Legend" = uniform_legend_inputs_ui(ns, defaults),
        "Plotly" = uniform_plotly_inputs_ui(ns, defaults),
        "Axes" = uniform_axes_inputs_ui(ns, defaults),
        "Lines" = uniform_lines_inputs_ui(ns, defaults)
    )

    organize_inputs(
        inputs,
        id = ns("AreaPlotTabsetPanel"),
        title = title,
        tack = module_tack_ui(ns, defaults = defaults),
        columns = columns
    )
}

#' Output UI components for the AreaPlot module
#'
#' This should be placed in the UI where the plot should be shown.
#'
#' @param id The ID for the Shiny module.
#' @param resizable Logical; when `TRUE` (the default) the plot output
#'   is wrapped in [shinyjqui::jqui_resizable()] so it can be resized
#'   by dragging. Set to `FALSE` when embedding the output in a container
#'   that already provides resizing.
#'
#' @return A Shiny plotlyOutput for the AreaPlot
#'
#' @import shiny
#' @import plotly
#' @importFrom shinyjqui jqui_resizable
#'
#' @export
#' @author Jacob Martin
plotthis_AreaPlotOutputUI <- function(id, resizable = TRUE) {
    ns <- NS(id)
    plot_output <- plotlyOutput(ns("AreaPlot"))
    if (isTRUE(resizable)) {
        plot_output <- jqui_resizable(plot_output)
    }
    plot_output
}
