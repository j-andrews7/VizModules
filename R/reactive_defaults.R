#' Resolve reactive `defaults` entries into a server-side parameter store
#'
#' Plot module parameters normally travel through client-side inputs: the value
#' is seeded into a control by `*InputsUI()` and read back at render time as
#' `input$<key>`. That makes it impossible for a parent app to drive a parameter
#' from app state without a visible double render. `update*Input()` is an
#' asynchronous client round-trip, so the plot renders once with the stale value
#' and again when the new value arrives from the browser.
#'
#' `setup_reactive_defaults()` fixes that by giving the module a *server-side*
#' channel. Any `defaults` entry that is a [shiny::reactive()] or
#' [shiny::reactiveVal()] is mirrored into an internal store that updates in the
#' same reactive flush as the parent's data, so the plot renders once. The store
#' is the render's source of truth (see [setup_auto_update_logic()]); the
#' on-screen control is kept in sync separately and remains user-editable.
#'
#' @details
#' Semantics:
#' \itemize{
#'   \item **Precedence.** An external change always wins, overwriting a value
#'     the user had typed into the control.
#'   \item **User edits.** Editing the control writes back to the store, so
#'     manual overrides work exactly as they do for static defaults.
#'   \item **Reset.** The module's Reset button restores the reactive's
#'     *current* value, not the value it held at startup, because
#'     [get_default()] resolves the reactive when the reset observer runs.
#'   \item **Recognised forms.** Only `reactive()` and `reactiveVal` are treated
#'     as reactive defaults (via [shiny::is.reactive()]). A plain function is
#'     kept as a literal default value.
#' }
#'
#' Control sync is cosmetic and uses a generic `sendInputMessage()`, which covers
#' the standard text, numeric, checkbox, select, colour and switch inputs, plus
#' [multiColorPicker()] when the value is a named vector of colors. A composite
#' widget that ignores that message will simply not re-display the new value; the
#' plot is still correct, because the render reads the store.
#'
#' @param defaults A named list of default values, or `NULL`. Individual entries
#'   may be a `reactive()`/`reactiveVal`.
#' @param input The Shiny `input` object from inside `moduleServer()`.
#' @param session The Shiny `session` object from inside `moduleServer()`.
#'
#' @return `NULL` when `defaults` holds no reactive entries, in which case
#'   modules behave exactly as they did before. Otherwise a list with two
#'   functions, `has(key)` and `get(key)`, for [setup_auto_update_logic()] to
#'   read, and `keys`, the input ids the store backs.
#'
#' @seealso [setup_auto_update_logic()], [get_default()]
#'
#' @importFrom shiny reactiveValues observeEvent isolate is.reactive
#'
#' @author Jared Andrews
#' @export
#' @examples
#' if (interactive()) {
#'     library(shiny)
#'
#'     ui <- fluidPage(
#'         viz_select_input("colour_col", "Colour by", c("cyl", "gear", "carb")),
#'         uiOutput("controls"),
#'         dittoViz_scatterPlotOutputUI("p")
#'     )
#'
#'     server <- function(input, output, session) {
#'         # Color By follows the app's selector, but stays editable in the module.
#'         plot_defaults <- list(x.by = "wt", y.by = "mpg", color.by = reactive(input$colour_col))
#'
#'         # Built in renderUI() so the controls can read the reactive; its seed is
#'         # isolated, so they are not rebuilt when it changes.
#'         output$controls <- renderUI({
#'             dittoViz_scatterPlotInputsUI("p", mtcars, defaults = plot_defaults)
#'         })
#'         dittoViz_scatterPlotServer("p", data = reactive(mtcars), defaults = plot_defaults)
#'     }
#'
#'     shinyApp(ui, server)
#' }
setup_reactive_defaults <- function(defaults, input, session) {
    keys <- .reactive_default_keys(defaults)
    if (length(keys) == 0) {
        return(NULL)
    }

    store <- reactiveValues()
    for (key in keys) {
        store[[key]] <- isolate(defaults[[key]]())
    }

    lapply(keys, function(key) {
        source_reactive <- defaults[[key]]

        # Priority puts the store ahead of outputs, so the render sees the new value in this flush.
        observeEvent(source_reactive(),
            {
                value <- source_reactive()
                if (!identical(store[[key]], value)) {
                    store[[key]] <- value
                }
                session$sendInputMessage(key, .input_sync_message(value))
            },
            priority = 1000, ignoreNULL = FALSE
        )

        observeEvent(input[[key]],
            {
                value <- input[[key]]
                if (!identical(store[[key]], value)) {
                    store[[key]] <- value
                }
            },
            ignoreInit = TRUE, ignoreNULL = FALSE
        )
    })

    list(
        has = function(key) key %in% keys,
        get = function(key) store[[key]],
        keys = keys
    )
}


#' Shape a store value into a `sendInputMessage()` payload
#'
#' Most bindings accept a bare `list(value = ...)`. [multiColorPicker()]'s
#' binding instead expects one `{name, value}` object per group, with the color
#' as hex, so a named vector of colors is reshaped to match and R color names
#' are converted.
#'
#' @param value The value mirrored from a reactive `defaults` entry.
#'
#' @return A list suitable for `session$sendInputMessage()`.
#'
#' @author Jared Andrews
#' @noRd
.input_sync_message <- function(value) {
    is_color_map <- is.character(value) && length(value) > 0 &&
        !is.null(names(value)) && all(nzchar(names(value)))

    if (!is_color_map) {
        return(list(value = value))
    }

    hex <- .normalize_hex(value)
    colors <- unname(ifelse(nzchar(hex), hex, value))
    list(value = Map(function(nm, color) list(name = nm, value = color), names(value), colors, USE.NAMES = FALSE))
}


#' Names of `defaults` entries that are reactive
#'
#' @param defaults A named list of default values, or `NULL`.
#'
#' @return A character vector of names, possibly empty.
#'
#' @importFrom shiny is.reactive
#'
#' @author Jared Andrews
#' @noRd
.reactive_default_keys <- function(defaults) {
    if (!is.list(defaults) || length(defaults) == 0 || is.null(names(defaults))) {
        return(character(0))
    }
    is_reactive <- vapply(defaults, is.reactive, logical(1))
    names(defaults)[is_reactive & nzchar(names(defaults))]
}


#' The value of an input, or of the reactive default that drives it
#'
#' For a reactive that reads an input outside `isolate_fn()`, such as the groups a
#' color picker offers. An input driven by a reactive default holds its previous value
#' until the browser reports back, so reading it directly pairs new data with the old
#' column for one draw.
#'
#' @param input The module's `input`.
#' @param key The input's ID.
#' @param params The store from [setup_reactive_defaults()], or `NULL`.
#' @return The input's value.
#'
#' @author Jared Andrews
#' @rdname INTERNAL_input_value
#' @keywords internal
.input_value <- function(input, key, params = NULL) {
    if (!is.null(params) && params$has(key)) params$get(key) else input[[key]]
}

#' Extract the input name from an `input$key` expression
#'
#' Used by [setup_auto_update_logic()] to recognise which parameter a call such
#' as `isolate_fn(input$color.by)` is reading, so the value can be sourced from the
#' reactive-defaults store instead. Anything that is not a direct `input$key` or
#' `input[["key"]]` access yields `NULL` and is read normally.
#'
#' @param expr A language object, typically from `substitute()`.
#'
#' @return A single character string, or `NULL`.
#'
#' @author Jared Andrews
#' @noRd
.input_key <- function(expr) {
    if (!is.call(expr) || length(expr) != 3L || !identical(expr[[2L]], quote(input))) {
        return(NULL)
    }

    if (identical(expr[[1L]], quote(`$`))) {
        return(as.character(expr[[3L]]))
    }

    if (identical(expr[[1L]], quote(`[[`)) && is.character(expr[[3L]]) && length(expr[[3L]]) == 1L) {
        return(expr[[3L]])
    }

    NULL
}
