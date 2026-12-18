#' Input UI components for the linePlot module
#'
#' This should be placed in the UI where the inputs should be shown, with an `id`
#' that matches the `id` used in the `linePlotServer()` and `linePlotOutputUI()` functions.
#'
#' @details The user inputs for this module are separated from the outputs to allow for
#' more flexible UI design.
#'
#' The inputs will automatically be organized into a grid layout via the `organize_inputs()` function,
#' with `columns` controlling the number of columns in the grid.
#'
#' Defaults can be set for each input by providing a named list of values to the `defaults` argument.
#' Nearly all parameters for [VizModules::linePlot()] can be set via these inputs, so see the help
#' for that function for an exhaustive list.
#'
#' @section Plot parameters and defaults:
#' The following [VizModules::linePlot()] parameters can be accessed via UI inputs and/or the `defaults` argument:
#'
#' - `x` - X-axis variable(s) (UI: "Select X values", defaults key: `x.value`, default: 1st column, multiple: TRUE)
#' - `y` - Y-axis variable(s) (UI: "Select Y values", defaults key: `y.value`, default: 2nd column, multiple: TRUE)
#' - `title.font.size` - Plot title font size (UI: "Title Size", default: 26)
#' - `title.font.family` - Font family for title text (UI: "Title Font", default: "Arial")
#' - `title.font.color` - Color for plot title (UI: "Title Color", default: "#000000")
#' - `axis.title.font.size` - Axis title font size (UI: "Axis Title Size", default: 18)
#' - `axis.title.font.color` - Axis title font color (UI: "Axis Title Color", default: "#000000")
#' - `axis.title.font.family` - Axis title font family (UI: "Axis Title Font", default: "Arial")
#' - `group.by` - Grouping variable (UI: "Group by", default: 1st categorical variable)
#' - `order.by` - Order by Y values (UI: "Order by Y", default: FALSE)
#' - `x.adjustment` - X-axis adjustment function (UI: "X Adjustment", default: "")
#' - `y.adjustment` - Y-axis adjustment function (UI: "Y Adjustment", default: "")
#' - `facet.by` - Faceting variable (UI: "Facet by", default: "")
#' - `facet.scales` - Facet scale behavior (UI: "Facet scales", default: "fixed")
#' - `facet.nrow` - Number of rows in the facet grid (UI: "Rows", default: NULL; blank = auto)
#' - `facet.ncol` - Number of columns in the facet grid (UI: "Columns", default: NULL; blank = auto)
#' - `plot.mode` - Plot type (UI: "Plot type", default: "lines")
#' - `line.type` - Line type (UI: "Line type", default: "solid")
#' - `error.bar` - Show the interval as error bars (UI: "Error Bars", default: TRUE; requires a single X and a single
#'   Y, and a categorical X unless the error type is "columns")
#' - `error.ribbon` - Show the interval as a shaded band behind each line (UI: "Error Ribbon", default: FALSE; same
#'   requirements as `error.bar`)
#' - `error.type` - What the error bars and ribbon show: "sd", "sem", "ci95" or "columns" (UI: "Error Type",
#'   defaults key: `error.bar.type`, default: "sd")
#' - `error.ci.method` - How a "ci95" interval is computed: "normal" or "t" (UI: "Confidence Interval Method",
#'   defaults key: `error.bar.ci.method`, default: "normal"; only shown while the error type is "ci95")
#' - `error.lower`, `error.upper` - Numeric columns holding each point's lower and upper bound (UI: "Lower Bound" and
#'   "Upper Bound", default: ""; only shown while the error type is "columns")
#' - `error.colour` - Error bar color (UI: "Error Bar Colour", defaults key: `error.bar.colour`, default: "#000000")
#' - `error.width` - Error bar cap width (UI: "Error Bar Width", defaults key: `error.bar.width`, default: 1)
#' - `error.ribbon.opacity` - Ribbon fill opacity, 0 to 1 (UI: "Ribbon Opacity", default: 0.25)
#' - `palette.selection` - Color palette (UI: palette picker, derived from palette)
#' - `axis.showline` - Show axis border lines (UI: "Show Axis Borders", default: TRUE)
#' - `axis.mirror` - Mirror axis lines on opposite side (UI: "Mirror Axis Borders", default: TRUE)
#' - `axis.linecolor` - Color of axis lines (UI: "Axis Line Color", default: "black")
#' - `axis.linewidth` - Width of axis lines (UI: "Axis Line Width", default: 0.5)
#' - `axis.tickfont.size.x` - Size of x-axis tick labels (UI: "X Tick Label Size", default: 12)
#' - `axis.tickfont.size.y` - Size of y-axis tick labels (UI: "Y Tick Label Size", default: 12)
#' - `axis.tickfont.color.x` - Color of x-axis tick labels (UI: "X Tick Label Color", default: "black")
#' - `axis.tickfont.color.y` - Color of y-axis tick labels (UI: "Y Tick Label Color", default: "black")
#'   (`axis.tickfont.size` and `axis.tickfont.color` in `defaults` set both axes)
#' - `axis.tickfont.family` - Font family for tick labels (UI: "Tick Label Font", default: "Arial")
#' - `axis.tickangle.x` - Rotation angle for X-axis tick labels (UI: "X Tick Label Angle", default: 0)
#' - `axis.tickangle.y` - Rotation angle for Y-axis tick labels (UI: "Y Tick Label Angle", default: 0)
#' - `axis.ticks` - Position of tick marks (UI: "Tick Position", default: "outside")
#' - `axis.tickcolor` - Color of tick marks (UI: "Tick Mark Color", default: "black")
#' - `axis.ticklen` - Length of tick marks (UI: "Tick Mark Length", default: 5)
#' - `axis.tickwidth` - Width of tick marks (UI: "Tick Mark Width", default: 1)
#' - `axis.scientific` - Write numeric tick labels in scientific notation (UI: "Scientific Notation Ticks",
#'   default: FALSE; when off they never switch to it). See [apply_tick_notation()]
#' - `axis.padding.x` - Space between the data and the plot area's edges along X, as a fraction of the
#'   data's extent at each end (UI: "X Axis Padding", default: NA = the plot's own). See [apply_axis_padding()]
#' - `axis.padding.y` - Space between the data and the plot area's edges along Y, as a fraction of the
#'   data's extent at each end (UI: "Y Axis Padding", default: NA = the plot's own). See [apply_axis_padding()]
#' - `facet.title.font.size` - Facet subplot title font size (UI: "Facet Subplot Title Size", default: 18)
#' - `facet.title.font.color` - Facet subplot title font color (UI: "Facet Title Color", default: "#000000")
#' - `facet.title.font.family` - Facet subplot title font family (UI: "Facet Title Font", default: "Arial")
#' - `show.grid.x` - Show X-axis gridlines (UI: "Show X Gridlines", default: TRUE)
#' - `show.grid.y` - Show Y-axis gridlines (UI: "Show Y Gridlines", default: TRUE)
#' - `grid.color` - Gridline color (UI: "Gridline Color", default: "#CCCCCC")
#' - `x.title` - X-axis title (auto-calculated from data)
#' - `y.title` - Y-axis title (auto-calculated from data)
#' - `flip.x` - Flip X-axis (UI: "Flip X", default: FALSE)
#' - `flip.y` - Flip Y-axis (UI: "Flip Y", default: FALSE)
#'
#' @section Parameters controlling additional functionality:
#' The following parameters implementing plotly-specific features are also available:
#'
#' - `legend.show` - Show the legend and any colorbar (UI: "Show Legend", default: TRUE)
#' - `legend.font.family` - Font family of the legend title and labels (UI: "Legend Font", default: "Arial")
#' - `legend.font.color` - Font color of the legend title and labels (UI: "Legend Font Color", default: "#000000")
#' - `legend.title.size` - Legend title font size (UI: "Legend Title Size", default: 14)
#' - `legend.text.size` - Legend entry label font size (UI: "Legend Text Size", default: 12)
#' - `hline.intercepts` - Y-coordinates for horizontal reference lines (UI: "Y-intercepts", default: "")
#' - `hline.colors` - Colors for horizontal lines (UI: "Colors", default: "#000000")
#' - `hline.widths` - Widths for horizontal lines (UI: "Widths", default: "1")
#' - `hline.linetypes` - Line types for horizontal lines (UI: "Line Types", default: "dashed")
#' - `hline.opacities` - Opacities for horizontal lines (UI: "Opacities (0-1)", default: "1")
#' - `vline.intercepts` - X-coordinates for vertical reference lines (UI: "X-intercepts", default: "")
#' - `vline.colors` - Colors for vertical lines (UI: "Colors", default: "#000000")
#' - `vline.widths` - Widths for vertical lines (UI: "Widths", default: "1")
#' - `vline.linetypes` - Line types for vertical lines (UI: "Line Types", default: "dashed")
#' - `vline.opacities` - Opacities for vertical lines (UI: "Opacities (0-1)", default: "1")
#' - `abline.slopes` - Slopes for diagonal reference lines (UI: "Slopes", default: "")
#' - `abline.intercepts` - Y-intercepts for diagonal lines (UI: "Y-intercepts", default: "")
#' - `abline.colors` - Colors for diagonal lines (UI: "Colors", default: "#000000")
#' - `abline.widths` - Widths for diagonal lines (UI: "Widths", default: "1")
#' - `abline.linetypes` - Line types for diagonal lines (UI: "Line Types", default: "dashed")
#' - `abline.opacities` - Opacities for diagonal lines (UI: "Opacities (0-1)", default: "1")
#' - `palette.colours` - Named character vector mapping group levels to colors, e.g.
#'   `c(A = "#FF0000", B = "blue")` (UI: "Plot colors"). Seeds the picker; unnamed groups fall
#'   back to the default palette and user edits take precedence.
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
#' @import shiny
#' @importFrom colourpicker colourInput
#' @importFrom shinyWidgets materialSwitch
#' @importFrom shinyBS tipify
#'
#' @export
#' @author Jacob Martin, Jared Andrews
#' @seealso [VizModules::linePlot()], [VizModules::organize_inputs()],
#' [VizModules::linePlotOutputUI()], [VizModules::linePlotServer()], [VizModules::linePlotApp()]
#' @examplesIf interactive()
#' library(VizModules)
#' data(mtcars)
#' linePlotInputsUI("linePlot", mtcars)
linePlotInputsUI <- function(id, data, defaults = NULL, title = NULL, columns = 2) {
    ns <- NS(id)

    # linePlot-specific default for subplot spacing (tighter than the global 0.1)
    if (is.null(defaults) || is.null(defaults[["subplot.margin"]])) {
        defaults <- c(defaults, list("subplot.margin" = 0.05))
    }

    # Get variables of data.
    choices <- c("", names(data))
    num.choices <- c("", names(data)[vapply(data, is.numeric, logical(1))])
    cat.choices <- c("", names(data)[vapply(data, function(x) !is.numeric(x), logical(1))])
    # Group By leaves out categoricals with too many levels to draw (an ID
    # column asks for one line per row), unless the caller asked for one.
    group.choices <- c("", discrete_choices(data, keep = get_default(defaults, "group.by", NULL)))
    numeric.data <- data[, vapply(data, is.numeric, logical(1)), drop = FALSE]
    max.y <- max(numeric.data, na.rm = TRUE)
    min.y <- min(numeric.data, na.rm = TRUE)

    adj.choices <- c("", .adj_fxn_choices)

    selected <- list(
        "x", "y", "colour.group.by", "error.bar", "order.by",
        "x.adjustment", "y.adjustment", "facet.by", "facet.scales",
        "plot.mode", "line.type", "error.colour", "error.width", "error.type", "error.ci.method",
        c("error.lower", "error.upper"), "error.ribbon", "error.ribbon.opacity"
    )

    documentParameters <- get_documentation(
        package_name = "VizModules::linePlot", type = "param",
        selected = selected, cap = TRUE
    )

    inputs <- list(
        "Data" = tagList(
            tipify(viz_select_input(ns("x.value"), "X Values",
                selected = get_default(
                    defaults, "x.value", names(data)[1],
                    function(x) all(x %in% names(data))
                ),
                choices = names(data), multiple = TRUE
            ), paste(documentParameters$x, ".", "Error bars and ribbons need a single X and a single Y,",
                "and a categorical X unless the error type is From columns."), placement = "top", options = list(container = "body")),
            tipify(viz_select_input(ns("y.value"), "Y Values",
                selected = get_default(
                    defaults, "y.value", names(data)[2],
                    function(x) all(x %in% names(data))
                ),
                choices = names(data), multiple = TRUE
            ), documentParameters$y, placement = "top", options = list(container = "body")),
            tipify(viz_select_input(ns("group.by"), "Group By",
                selected = get_default(
                    defaults, "group.by", group.choices[1],
                    function(x) x %in% group.choices
                ),
                choices = group.choices
            ), documentParameters$colour.group.by, placement = "top", options = list(container = "body")),
            tipify(materialSwitch(ns("error.bar"), "Error Bars",
                value = get_default(defaults, "error.bar", TRUE, is.logical)),
                documentParameters$error.bar,
                placement = "top", options = list(container = "body")
            ),
            tipify(materialSwitch(ns("error.ribbon"), "Error Ribbon",
                value = get_default(defaults, "error.ribbon", FALSE, is.logical)),
                documentParameters$error.ribbon,
                placement = "top", options = list(container = "body")
            ),
            tipify(viz_select_input(ns("error.bar.type"), "Error Type",
                choices = .error_bar_type_choices,
                selected = get_default(
                    defaults, "error.bar.type", "sd",
                    function(x) x %in% .error_bar_type_choices
                )
            ), documentParameters$error.type, placement = "top", options = list(container = "body")),
            # Shown only while the type is a confidence interval; see the error control observer in the server.
            tipify(viz_select_input(ns("error.bar.ci.method"), "Confidence Interval Method",
                choices = .error_bar_ci_method_choices,
                selected = get_default(
                    defaults, "error.bar.ci.method", "normal",
                    function(x) x %in% .error_bar_ci_method_choices
                )
            ), documentParameters$error.ci.method, placement = "top", options = list(container = "body")),
            # Shown only while the type is "columns".
            tipify(viz_select_input(ns("error.lower"), "Lower Bound",
                choices = num.choices,
                selected = get_default(defaults, "error.lower", "", function(x) x %in% num.choices)
            ), documentParameters$error.lower, placement = "top", options = list(container = "body")),
            tipify(viz_select_input(ns("error.upper"), "Upper Bound",
                choices = num.choices,
                selected = get_default(defaults, "error.upper", "", function(x) x %in% num.choices)
            ), documentParameters$error.upper, placement = "top", options = list(container = "body")),
            tipify(materialSwitch(ns("order.by"), "Order by Y",
                value = get_default(defaults, "order.by", FALSE, is.logical),
                status = "success"
            ), documentParameters$order.by, placement = "top", options = list(container = "body")),
            tipify(viz_select_input(ns("x.adjustment"), "X Adjustment",
                choices = adj.choices,
                selected = get_default(
                    defaults, "x.adjustment", "",
                    function(x) x %in% adj.choices
                )
            ), documentParameters$x.adjustment, placement = "top", options = list(container = "body")),
            tipify(viz_select_input(ns("y.adjustment"), "Y Adjustment",
                choices = adj.choices,
                selected = get_default(
                    defaults, "y.adjustment", "",
                    function(x) x %in% adj.choices
                )
            ), documentParameters$y.adjustment, placement = "top", options = list(container = "body"))
        ),
        "Facet" = tagList(
            tipify(viz_select_input(ns("facet.by"), "Facet By",
                selected = get_default(
                    defaults, "facet.by", "",
                    function(x) x == "" || x %in% cat.choices
                ),
                choices = c("", facet_check(data))
            ), documentParameters$facet.by, placement = "top", options = list(container = "body")),
            tipify(viz_select_input(ns("facet.scales"), "Facet Scales",
                choices = c("fixed", "free", "free_x", "free_y"),
                selected = get_default(
                    defaults, "facet.scales", "fixed",
                    function(x) x %in% c("fixed", "free", "free_x", "free_y")
                )
            ), documentParameters$facet.scales, placement = "top", options = list(container = "body")),
            tipify(numericInput(ns("facet.nrow"), "Rows",
                value = get_default(defaults, "facet.nrow", NULL, is.numeric), min = 1),
                paste("Number of rows in the facet grid.",
                    "Leave blank to auto-compute; only one of rows/columns needs to be set."),
                placement = "top", options = list(container = "body")
            ),
            tipify(numericInput(ns("facet.ncol"), "Columns",
                value = get_default(defaults, "facet.ncol", NULL, is.numeric), min = 1),
                paste("Number of columns in the facet grid.",
                    "Leave blank to auto-compute; only one of rows/columns needs to be set."),
                placement = "top", options = list(container = "body")
            ),
            uniform_subplot_spacing_inputs_ui(ns, defaults)
        ),
        "Aesthetics" = tagList(
            tipify(viz_select_input(ns("plot.mode"), "Plot Type",
                selected = get_default(
                    defaults, "plot.mode", "lines",
                    function(x) x %in% c("lines", "markers", "lines+markers")
                ),
                choices  = c("lines", "markers", "lines+markers")
            ), documentParameters$plot.mode, placement = "top", options = list(container = "body")),
            tipify(viz_select_input(ns("line.type"), "Line Type",
                selected = get_default(
                    defaults, "line.type", "solid",
                    function(x) x %in% c("solid", "dot", "dash", "longdash", "dashdot", "longdashdot")
                ),
                choices  = c("solid", "dot", "dash", "longdash", "dashdot", "longdashdot")
            ), documentParameters$line.type, placement = "top", options = list(container = "body")),
            uiOutput(ns("palette.selection")),
            tipify(colourpicker::colourInput(ns("error.bar.colour"), "Error Bar Colour",
                value = get_default(defaults, "error.bar.colour", "#000000")),
                documentParameters$error.colour,
                placement = "top", options = list(container = "body")
            ),
            tipify(numericInput(ns("error.bar.width"), "Error Bar Width",
                value = get_default(defaults, "error.bar.width", 1, is.numeric), min = 0.1),
                documentParameters$error.width,
                placement = "top", options = list(container = "body")
            ),
            tipify(numericInput(ns("error.ribbon.opacity"), "Ribbon Opacity",
                value = get_default(defaults, "error.ribbon.opacity", 0.25, is.numeric),
                min = 0, max = 1, step = 0.05),
                documentParameters$error.ribbon.opacity,
                placement = "top", options = list(container = "body")
            )
        ),

        "Legend" = uniform_legend_inputs_ui(ns, defaults),

        "Plotly" = uniform_plotly_inputs_ui(ns, defaults),
        "Axes" = uniform_axes_inputs_ui(ns, defaults, include.rotate = FALSE, include.flip = TRUE),
        "Lines" = uniform_lines_inputs_ui(ns, defaults)
    )


    organize_inputs(
        inputs,
        id = ns("linePlotTabsetPanel"),
        title = title,
        tack = module_tack_ui(ns, defaults = defaults),
        columns = columns
    )
}


#' Output UI components for the linePlot module
#'
#' This should be placed in the UI where the plot should be shown.
#'
#' @param id The ID for the Shiny module.
#' @param resizable Logical; when `TRUE` (the default) the plot output
#'   is wrapped in [shinyjqui::jqui_resizable()] so it can be resized
#'   by dragging. Set to `FALSE` when embedding the output in a container
#'   that already provides resizing.
#'
#' @return A Shiny plotlyOutput for the linePlot
#'
#' @import shiny
#' @import plotly
#' @importFrom shinyjqui jqui_resizable
#'
#' @export
#' @author Jacob Martin
linePlotOutputUI <- function(id, resizable = TRUE) {
    ns <- NS(id)
    plot_output <- plotlyOutput(ns("linePlot"))
    if (isTRUE(resizable)) {
        plot_output <- jqui_resizable(plot_output)
    }
    plot_output
}
