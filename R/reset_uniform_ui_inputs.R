#' Reset uniform axes inputs to defaults
#'
#' Resets all inputs created by [uniform_axes_inputs_ui()] to their default
#' values. Call inside an `observeEvent(input$reset, ...)` block to avoid
#' duplicating 20 `updateXxxInput` calls in every module server.
#'
#' @param session The Shiny session object (from `moduleServer`).
#' @param defaults A named list of default values to reset to, or NULL to use
#'   hardcoded fallbacks. Typically the same list passed to the UI function.
#'
#' @return Called for side effects; returns `invisible(NULL)`.
#'
#' @importFrom shiny updateNumericInput updateCheckboxInput
#' @importFrom colourpicker updateColourInput
#' @importFrom shinyWidgets updateMaterialSwitch
#'
#' @author Jared Andrews
#' @export
#' @examples
#' \dontrun{
#' # Call inside a module server's observeEvent(input$reset, ...) block:
#' reset_axes_inputs(session, defaults)
#' }
reset_axes_inputs <- function(session, defaults = NULL) {
    # Optional conditional inputs (harmless if absent)
    updateMaterialSwitch(session, "rotate", value = get_default(defaults, "rotate", FALSE, is.logical))
    updateMaterialSwitch(session, "flip.x", value = get_default(defaults, "flip.x", FALSE, is.logical))
    updateMaterialSwitch(session, "flip.y", value = get_default(defaults, "flip.y", FALSE, is.logical))
    updateNumericInput(session, "facet.title.font.size", value = get_default(defaults, "facet.title.font.size", 18, is.numeric))
    updateColourInput(session, "facet.title.font.color", value = get_default(defaults, "facet.title.font.color", "#000000"))
    update_viz_select(session, "facet.title.font.family", selected = get_default(defaults, "facet.title.font.family", "Arial"))
    update_viz_select(session, "title.font.family", selected = get_default(defaults, "title.font.family", "Arial"))
    updateColourInput(session, "title.font.color", value = get_default(defaults, "title.font.color", "#000000"))
    updateNumericInput(session, "title.font.size", value = get_default(defaults, "title.font.size", 26, is.numeric))
    updateNumericInput(session, "axis.title.horizontal.position", value = get_default(defaults, "axis.title.horizontal.position", 0.5, is.numeric))
    updateNumericInput(session, "axis.title.font.size", value = get_default(defaults, "axis.title.font.size", 18, is.numeric))
    updateColourInput(session, "axis.title.font.color", value = get_default(defaults, "axis.title.font.color", "#000000"))
    update_viz_select(session, "axis.title.font.family", selected = get_default(defaults, "axis.title.font.family", "Arial"))
    updateCheckboxInput(session, "axis.showline", value = get_default(defaults, "axis.showline", TRUE, is.logical))
    updateCheckboxInput(session, "axis.mirror", value = get_default(defaults, "axis.mirror", TRUE, is.logical))
    updateCheckboxInput(session, "show.grid.x", value = get_default(defaults, "show.grid.x", TRUE, is.logical))
    updateCheckboxInput(session, "show.grid.y", value = get_default(defaults, "show.grid.y", TRUE, is.logical))
    updateColourInput(session, "grid.color", value = get_default(defaults, "grid.color", "#CCCCCC"))
    updateColourInput(session, "axis.linecolor", value = get_default(defaults, "axis.linecolor", "black"))
    updateNumericInput(session, "axis.linewidth", value = get_default(defaults, "axis.linewidth", 0.5, is.numeric))
    for (side in c("x", "y")) {
        updateNumericInput(session, paste0("axis.tickfont.size.", side), value = .tick_default(defaults, "size", side))
        updateColourInput(session, paste0("axis.tickfont.color.", side), value = .tick_default(defaults, "color", side))
    }
    update_viz_select(session, "axis.tickfont.family", selected = get_default(defaults, "axis.tickfont.family", "Arial"))
    updateNumericInput(session, "axis.tickangle.x", value = get_default(defaults, "axis.tickangle.x", 0, is.numeric))
    updateNumericInput(session, "axis.tickangle.y", value = get_default(defaults, "axis.tickangle.y", 0, is.numeric))
    update_viz_select(session, "axis.ticks", selected = get_default(defaults, "axis.ticks", "outside"))
    updateColourInput(session, "axis.tickcolor", value = get_default(defaults, "axis.tickcolor", "black"))
    updateNumericInput(session, "axis.ticklen", value = get_default(defaults, "axis.ticklen", 5, is.numeric))
    updateNumericInput(session, "axis.tickwidth", value = get_default(defaults, "axis.tickwidth", 1, is.numeric))
    updateCheckboxInput(session, "axis.scientific", value = get_default(defaults, "axis.scientific", FALSE, is.logical))
    updateNumericInput(session, "axis.padding.x", value = get_default(defaults, "axis.padding.x", NA, is.numeric))
    updateNumericInput(session, "axis.padding.y", value = get_default(defaults, "axis.padding.y", NA, is.numeric))
    invisible(NULL)
}


#' Reset uniform lines inputs to defaults
#'
#' Resets all inputs created by [uniform_lines_inputs_ui()] to their default
#' values. Call inside an `observeEvent(input$reset, ...)` block to avoid
#' duplicating line-reset boilerplate in every module server.
#'
#' @param session The Shiny session object (from `moduleServer`).
#' @param include.fit.lines Logical; if TRUE, also resets the fit-line
#'   inputs (best.fit, line.best.smoothness, line.best.colour, linear.model,
#'   model.legend.show, custom.model.enable, custom.models).
#'   Default is FALSE.
#' @param defaults A named list of default values to reset to, or NULL to use
#'   hardcoded fallbacks. Typically the same list passed to the UI function.
#'
#' @return Called for side effects; returns `invisible(NULL)`.
#'
#' @importFrom shiny updateTextInput updateNumericInput
#' @importFrom shinyWidgets updateMaterialSwitch
#' @importFrom colourpicker updateColourInput
#'
#' @author Jared Andrews
#' @export
#' @examples
#' \dontrun{
#' # Call inside a module server's observeEvent(input$reset, ...) block:
#' reset_lines_inputs(session, defaults = defaults)
#' }
reset_lines_inputs <- function(session, include.fit.lines = FALSE, defaults = NULL) {
    updateTextInput(session, "hline.intercepts", value = get_default(defaults, "hline.intercepts", ""))
    updateTextInput(session, "hline.colors", value = get_default(defaults, "hline.colors", "#000000"))
    updateTextInput(session, "hline.widths", value = get_default(defaults, "hline.widths", "1"))
    updateTextInput(session, "hline.linetypes", value = get_default(defaults, "hline.linetypes", "dashed"))
    updateTextInput(session, "hline.opacities", value = get_default(defaults, "hline.opacities", "1"))
    updateTextInput(session, "vline.intercepts", value = get_default(defaults, "vline.intercepts", ""))
    updateTextInput(session, "vline.colors", value = get_default(defaults, "vline.colors", "#000000"))
    updateTextInput(session, "vline.widths", value = get_default(defaults, "vline.widths", "1"))
    updateTextInput(session, "vline.linetypes", value = get_default(defaults, "vline.linetypes", "dashed"))
    updateTextInput(session, "vline.opacities", value = get_default(defaults, "vline.opacities", "1"))
    updateTextInput(session, "abline.slopes", value = get_default(defaults, "abline.slopes", ""))
    updateTextInput(session, "abline.intercepts", value = get_default(defaults, "abline.intercepts", ""))
    updateTextInput(session, "abline.colors", value = get_default(defaults, "abline.colors", "#000000"))
    updateTextInput(session, "abline.widths", value = get_default(defaults, "abline.widths", "1"))
    updateTextInput(session, "abline.linetypes", value = get_default(defaults, "abline.linetypes", "dashed"))
    updateTextInput(session, "abline.opacities", value = get_default(defaults, "abline.opacities", "1"))

    if (include.fit.lines) {
        updateMaterialSwitch(session, "best.fit", value = get_default(defaults, "best.fit", FALSE, is.logical))
        updateNumericInput(session, "line.best.smoothness", value = get_default(defaults, "line.best.smoothness", 1, is.numeric))
        updateColourInput(session, "line.best.colour", value = get_default(defaults, "line.best.colour", "#000000"))
        updateMaterialSwitch(session, "linear.model", value = get_default(defaults, "linear.model", FALSE, is.logical))
        updateMaterialSwitch(session, "model.legend.show",
            value = get_default(defaults, "model.legend.show", FALSE, is.logical)
        )
        updateMaterialSwitch(session, "custom.model.enable", value = get_default(defaults, "custom.model.enable", FALSE, is.logical))
        models <- get_default(defaults, "custom.models", NULL, is.list)
        updateMultiDynamicInput(session, "custom.models", elements = models, clear = length(models) == 0)
    }
    invisible(NULL)
}


#' Reset uniform stats inputs to defaults
#'
#' Resets all inputs created by [uniform_stats_inputs_ui()] to their default
#' values. Call inside an `observeEvent(input$reset, ...)` block.
#'
#' @param session The Shiny session object (from `moduleServer`).
#' @param defaults A named list of default values to reset to, or NULL to use
#'   hardcoded fallbacks. Typically the same list passed to the UI function.
#' @param pair_strings Character vector of the comparisons currently on offer
#'   in the Comparisons selector. Those named by `defaults$stat.pairs` are
#'   reselected (see [default_stat_pairs()]); `NULL` clears the selection.
#'
#' @return Called for side effects; returns `invisible(NULL)`.
#'
#' @importFrom shiny updateNumericInput
#' @importFrom shinyWidgets updateMaterialSwitch
#' @importFrom colourpicker updateColourInput
#'
#' @export
#' @author Jared Andrews
#' @examples
#' \dontrun{
#' # Inside a module server:
#' observeEvent(input$reset, {
#'     reset_stats_inputs(session, defaults, pair_strings = pair_choices())
#' })
#' }
reset_stats_inputs <- function(session, defaults = NULL, pair_strings = NULL) {
    updateMaterialSwitch(session, "stats.enabled", value = get_default(defaults, "stats.enabled", FALSE, is.logical))
    update_viz_select(session, "stat.test", selected = get_default(defaults, "stat.test", "wilcox.test"))
    update_viz_select(session, "stat.p.adjust", selected = get_default(defaults, "stat.p.adjust", "holm"))
    update_viz_select(session, "stat.display", selected = get_default(defaults, "stat.display", "p.adj"))
    updateNumericInput(session, "stat.sig.threshold", value = get_default(defaults, "stat.sig.threshold", 0.05, is.numeric))
    updateMaterialSwitch(session, "stat.hide.ns", value = get_default(defaults, "stat.hide.ns", TRUE, is.logical))
    updateMaterialSwitch(session, "stat.paired", value = get_default(defaults, "stat.paired", FALSE, is.logical))
    update_viz_select(session, "stat.pairs", selected = default_stat_pairs(defaults, pair_strings))
    updateColourInput(session, "stat.line.color", value = get_default(defaults, "stat.line.color", "#000000"))
    updateNumericInput(session, "stat.line.width", value = get_default(defaults, "stat.line.width", 1, is.numeric))
    update_viz_select(session, "stat.bracket.style", selected = get_default(defaults, "stat.bracket.style", "capped"))
    updateNumericInput(session, "stat.step.increase", value = get_default(defaults, "stat.step.increase", 0.06, is.numeric))
    updateNumericInput(session, "stat.text.bump", value = get_default(defaults, "stat.text.bump", 0.04, is.numeric))
    updateNumericInput(session, "stat.bracket.inset", value = get_default(defaults, "stat.bracket.inset", 0.025, is.numeric))
    updateMaterialSwitch(session, "stat.per.facet", value = get_default(defaults, "stat.per.facet", TRUE, is.logical))
    invisible(NULL)
}


#' Reset uniform Plotly inputs to defaults
#'
#' Resets all inputs created by [uniform_plotly_inputs_ui()] to their default
#' values. Call inside an `observeEvent(input$reset, ...)` block to avoid
#' duplicating Plotly-reset boilerplate in every module server.
#'
#' @param session The Shiny session object (from `moduleServer`).
#' @param defaults A named list of default values to reset to, or NULL to use
#'   hardcoded fallbacks. Typically the same list passed to the UI function.
#'
#' @return Called for side effects; returns `invisible(NULL)`.
#'
#' @importFrom shiny updateNumericInput
#' @importFrom colourpicker updateColourInput
#'
#' @author Jared Andrews
#' @export
#' @examples
#' \dontrun{
#' # Call inside a module server's observeEvent(input$reset, ...) block:
#' reset_plotly_inputs(session, defaults)
#' }
reset_plotly_inputs <- function(session, defaults = NULL) {
    update_viz_select(session, "download.format", selected = get_default(defaults, "download.format", "svg"))
    # Fallbacks match uniform_plotly_inputs_ui(), so Reset returns to where the
    # controls started.
    updateNumericInput(session, "margin.t", value = get_default(defaults, "margin.t", 40, is.numeric))
    updateNumericInput(session, "margin.b", value = get_default(defaults, "margin.b", 30, is.numeric))
    updateNumericInput(session, "margin.l", value = get_default(defaults, "margin.l", 30, is.numeric))
    updateNumericInput(session, "margin.r", value = get_default(defaults, "margin.r", 30, is.numeric))
    spacing <- subplot_spacing_defaults(defaults)
    updateNumericInput(session, "subplot.margin.x", value = spacing$x)
    updateNumericInput(session, "subplot.margin.y", value = spacing$y)
    updateColourInput(session, "shape.fill", value = get_default(defaults, "shape.fill", "rgba(0, 0, 0, 0)"))
    updateColourInput(session, "shape.line.color", value = get_default(defaults, "shape.line.color", "black"))
    updateNumericInput(session, "shape.line.width", value = get_default(defaults, "shape.line.width", 4, is.numeric))
    update_viz_select(session, "shape.linetype", selected = get_default(defaults, "shape.linetype", "solid"))
    updateNumericInput(session, "shape.opacity", value = get_default(defaults, "shape.opacity", 1, is.numeric))
    invisible(NULL)
}


#' Reset uniform Legend inputs to defaults
#'
#' Resets the legend inputs (visibility, font family and color, and the legend
#' title and entry label font sizes) created by [uniform_legend_inputs_ui()]
#' back to their default values.
#'
#' @param session The Shiny session object.
#' @param defaults A named list of default values. When provided, inputs reset
#'   to these values rather than hardcoded fallbacks. Typically the same list
#'   passed to the UI function.
#'
#' @return Called for side effects; returns `invisible(NULL)`.
#'
#' @importFrom shiny updateNumericInput
#' @importFrom shinyWidgets updateMaterialSwitch
#' @importFrom colourpicker updateColourInput
#'
#' @author Jared Andrews
#' @export
#' @examples
#' \dontrun{
#' # Call inside a module server's observeEvent(input$reset, ...) block:
#' reset_legend_inputs(session, defaults)
#' }
reset_legend_inputs <- function(session, defaults = NULL) {
    updateMaterialSwitch(session, "legend.show",
        value = get_default(defaults, "legend.show", TRUE, is.logical))
    update_viz_select(session, "legend.font.family",
        selected = get_default(defaults, "legend.font.family", "Arial"))
    updateColourInput(session, "legend.font.color",
        value = get_default(defaults, "legend.font.color", "#000000"))
    updateNumericInput(session, "legend.title.size",
        value = get_default(defaults, "legend.title.size", 14, is.numeric))
    updateNumericInput(session, "legend.text.size",
        value = get_default(defaults, "legend.text.size", 12, is.numeric))
    invisible(NULL)
}


#' Reset uniform Color Scale inputs to defaults
#'
#' Resets the colour scale inputs created by [uniform_colorscale_inputs_ui()] back
#' to their default values. The picker goes back to the colours and preset it was
#' built with, so the same `defaults` must reach both.
#'
#' @param session The Shiny session object.
#' @param defaults A named list of default values. When provided, inputs reset
#'   to these values rather than hardcoded fallbacks. Typically the same list
#'   passed to the UI function.
#'
#' @return Called for side effects; returns `invisible(NULL)`.
#'
#' @importFrom shiny updateNumericInput updateTextInput
#' @importFrom shinyWidgets updateMaterialSwitch
#'
#' @author Jared Andrews
#' @export
#' @examples
#' \dontrun{
#' # Call inside a module server's observeEvent(input$reset, ...) block:
#' reset_colorscale_inputs(session, defaults)
#' }
reset_colorscale_inputs <- function(session, defaults = NULL) {
    updateMultiColorPicker(session, "colorscale.colors", reset = TRUE)
    updateMaterialSwitch(session, "colorscale.reverse",
        value = get_default(defaults, "colorscale.reverse", FALSE, is.logical))
    for (id in c("colorscale.min", "colorscale.mid", "colorscale.max")) {
        updateNumericInput(session, id, value = get_default(defaults, id, NA, is.numeric))
    }
    updateTextInput(session, "colorbar.title",
        value = get_default(defaults, "colorbar.title", "Value", is.character))
    invisible(NULL)
}


#' Reset uniform Annotation inputs to defaults
#'
#' Resets the point highlighting and annotation inputs created by
#' [uniform_annotation_inputs_ui()] back to their default values.
#'
#' @param session The Shiny session object.
#' @param defaults A named list of default values. When provided, inputs reset
#'   to these values rather than hardcoded fallbacks. Typically the same list
#'   passed to the UI function.
#' @param choices Character vector of valid "Annotate By" column names, used to
#'   validate the supplied default.
#'
#' @return Called for side effects; returns `invisible(NULL)`.
#'
#' @importFrom shiny updateNumericInput updateCheckboxInput updateTextAreaInput
#' @importFrom colourpicker updateColourInput
#'
#' @author Jared Andrews
#' @export
#' @examples
#' \dontrun{
#' # Call inside a module server's observeEvent(input$reset, ...) block:
#' reset_annotation_inputs(session, defaults, choices = c("", names(data())))
#' }
reset_annotation_inputs <- function(session, defaults = NULL, choices = "") {
    update_viz_select(session, "annotate.by",
        selected = get_default(defaults, "annotate.by", "", function(x) x == "" || x %in% choices))
    updateTextAreaInput(session, "highlight.points",
        value = get_default(defaults, "highlight.points", ""))
    updateColourInput(session, "highlight.color",
        value = get_default(defaults, "highlight.color", "#00FFF7"))
    updateNumericInput(session, "highlight.size",
        value = get_default(defaults, "highlight.size", 7, is.numeric))
    updateColourInput(session, "highlight.border.color",
        value = get_default(defaults, "highlight.border.color", "#000000"))
    updateNumericInput(session, "highlight.border.width",
        value = get_default(defaults, "highlight.border.width", 1, is.numeric))
    updateCheckboxInput(session, "highlight.auto.annotate",
        value = get_default(defaults, "highlight.auto.annotate", TRUE, is.logical))
    updateColourInput(session, "annotation.color",
        value = get_default(defaults, "annotation.color", "black"))
    updateNumericInput(session, "annotation.ax",
        value = get_default(defaults, "annotation.ax", 20, is.numeric))
    updateNumericInput(session, "annotation.ay",
        value = get_default(defaults, "annotation.ay", -20, is.numeric))
    updateNumericInput(session, "annotation.size",
        value = get_default(defaults, "annotation.size", 10, is.numeric))
    updateCheckboxInput(session, "annotation.showarrow",
        value = get_default(defaults, "annotation.showarrow", TRUE, is.logical))
    updateColourInput(session, "annotation.arrowcolor",
        value = get_default(defaults, "annotation.arrowcolor", "black"))
    updateNumericInput(session, "annotation.arrowhead",
        value = get_default(defaults, "annotation.arrowhead", 2, is.numeric))
    updateNumericInput(session, "annotation.arrowwidth",
        value = get_default(defaults, "annotation.arrowwidth", 1.5, is.numeric))
    invisible(NULL)
}
