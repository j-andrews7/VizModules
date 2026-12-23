# Volcano plot module built on the VizModules dittoViz_scatterPlot module.
#
# `data` needs the columns gene (character), log2FC (numeric), and padj (numeric).
# Two columns are added for plotting: "-log10(padj)" and class (Up, Down, NS).
# A padj of 0 is drawn at the smallest positive padj in the data.
# The app's UI must call shinyjs::useShinyjs() for hide.inputs to work.

library(shiny)
library(VizModules)

volcano_base_defaults <- list(
    x.by = "log2FC",
    y.by = "-log10(padj)",
    color.by = "class",
    annotate.by = "gene",
    color.panel = c(Up = "#D55E00", Down = "#0072B2", NS = "#999999"),
    fc_cutoff = 1,
    p_cutoff = 0.05,
    row_filter = ""
)

volcano_defaults <- function(defaults) {
    merged <- utils::modifyList(volcano_base_defaults, as.list(defaults))
    if (is.character(merged$color.panel)) {
        colors <- volcano_base_defaults$color.panel
        colors[names(merged$color.panel)] <- merged$color.panel
        merged$color.panel <- colors
    }
    merged
}

volcano_prepare <- function(data, fc_cutoff, p_cutoff) {
    data <- as.data.frame(data)
    positive <- data$padj[which(data$padj > 0)]
    smallest <- if (length(positive)) min(positive) else .Machine$double.xmin
    data[["-log10(padj)"]] <- -log10(pmax(data$padj, smallest))

    significant <- !is.na(data$padj) & data$padj < p_cutoff
    class <- rep("NS", nrow(data))
    class[which(significant & data$log2FC > fc_cutoff)] <- "Up"
    class[which(significant & data$log2FC < -fc_cutoff)] <- "Down"
    # All three levels are kept so that each class keeps its color when another is empty.
    data$class <- factor(class, levels = c("Up", "Down", "NS"))
    data
}

# Returns the rows to keep, or NULL to keep all of them. Warns if the text is refused.
volcano_filter <- function(query, data) {
    if (!is.character(query) || length(query) != 1 || !nzchar(trimws(query))) {
        return(NULL)
    }
    if (nchar(query) > 500) {
        warning("Filter expressions are limited to 500 characters.")
        return(NULL)
    }
    # safe_eval_filter() allows `:`, which can exhaust memory, as in 1:1e10 > 0.
    parsed <- tryCatch(parse(text = query, keep.source = FALSE), error = function(e) NULL)
    if (":" %in% all.names(parsed)) {
        warning("The `:` operator is not allowed in filters.")
        return(NULL)
    }
    safe_eval_filter(query, data)
}

volcanoInputsUI <- function(id, data, defaults = NULL) {
    ns <- NS(id)
    defaults <- volcano_defaults(defaults)
    # The cell class lets hide.inputs hide these three as well.
    cell <- function(input) div(class = "vizmodules-input-cell", input)

    tagList(
        cell(numericInput(ns("fc_cutoff"), "|log2FC| cutoff", defaults$fc_cutoff, min = 0, step = 0.1)),
        cell(numericInput(ns("p_cutoff"), "padj cutoff", defaults$p_cutoff, min = 0, max = 1, step = 0.01)),
        cell(textInput(ns("row_filter"), "Row filter", defaults$row_filter,
            placeholder = "e.g. abs(log2FC) > 0.5")),
        dittoViz_scatterPlotInputsUI(id,
            volcano_prepare(data, defaults$fc_cutoff, defaults$p_cutoff),
            defaults = defaults)
    )
}

volcanoOutputUI <- function(id) dittoViz_scatterPlotOutputUI(id)

volcanoServer <- function(id, data, defaults = NULL, hide.inputs = NULL, hide.tabs = NULL) {
    stopifnot(is.reactive(data))
    defaults <- volcano_defaults(defaults)

    wrapper <- moduleServer(id, function(input, output, session) {
        fc_cutoff <- reactive({
            x <- input$fc_cutoff
            if (isTRUE(is.finite(x) && x >= 0)) x else defaults$fc_cutoff
        })
        p_cutoff <- reactive({
            x <- input$p_cutoff
            if (isTRUE(is.finite(x) && x > 0 && x <= 1)) x else defaults$p_cutoff
        })
        query <- debounce(reactive(input$row_filter), 700)

        plotted <- reactive({
            df <- req(data())
            validate(need(
                all(c("gene", "log2FC", "padj") %in% names(df)) &&
                    is.numeric(df$log2FC) && is.numeric(df$padj),
                "Data need the columns gene, log2FC (numeric), and padj (numeric)."
            ))
            df <- volcano_prepare(df, fc_cutoff(), p_cutoff())

            warning_id <- session$ns("filter_warning")
            removeNotification(warning_id)
            keep <- withCallingHandlers(
                volcano_filter(query(), df),
                warning = function(w) {
                    showNotification(conditionMessage(w), id = warning_id, type = "warning")
                    invokeRestart("muffleWarning")
                }
            )
            if (is.null(keep)) df else df[which(keep), , drop = FALSE]
        })

        observeEvent(input$reset, {
            updateNumericInput(session, "fc_cutoff", value = defaults$fc_cutoff)
            updateNumericInput(session, "p_cutoff", value = defaults$p_cutoff)
            updateTextInput(session, "row_filter", value = defaults$row_filter)
        })

        list(data = plotted, p_cutoff = p_cutoff)
    })

    label_cutoff <- function(fig, input, isolate_fn) {
        cutoff <- isolate_fn(wrapper$p_cutoff())
        # The cutoff has no position if the user has changed what the y axis shows.
        if (!identical(isolate_fn(input$y.by), "-log10(padj)") ||
            nz_value(isolate_fn(input$y.adjustment)) || nz_value(isolate_fn(input$y.adj.fxn))) {
            return(fig)
        }
        y <- -log10(cutoff)

        # Widen the y axis if the cutoff lies outside the plotted points.
        limits <- unlist(fig$x$layout$yaxis$range)
        if (length(limits) == 2) {
            fig$x$layout$yaxis$range <- range(limits, y, y + 0.06 * diff(limits))
            # ggplotly's fixed ticks stop at the data, so let plotly place them on a widened axis.
            if (y > limits[2]) fig$x$layout$yaxis$tickmode <- "auto"
        }

        fig$x$layout$annotations <- c(fig$x$layout$annotations, list(list(
            text = paste("padj =", format(cutoff)),
            x = 1, xref = "x domain", xanchor = "right",
            y = y, yref = "y", yanchor = "bottom",
            showarrow = FALSE
        )))
        fig
    }

    dittoViz_scatterPlotServer(id, wrapper$data, defaults = defaults,
        hide.inputs = hide.inputs, hide.tabs = hide.tabs, fig.fn = label_cutoff)
}
