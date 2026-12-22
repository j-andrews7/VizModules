#' Launch the VizModules module gallery
#'
#' Builds the **VizModules Gallery**: every plot module on its own tab, each
#' opening on a bundled example dataset with the module's main features already
#' switched on (significance brackets, highlighted and labelled points, fit
#' lines, reference lines, annotation tracks and splits, and so on), plus a
#' **Figure Builder** tab for composing several modules into one multi-panel
#' figure and exporting it as an editable SVG.
#'
#' The **Overview** lists every module as a card that opens its tab, and the
#' tabs sit in navbar menus under the same headings: Distributions,
#' Comparisons, Relationships, and Composition. Every tab carries the module's
#' full set of controls, a link to its reference page, and a filterable data
#' table beneath the plot. A module starts the first time its tab is opened, so
#' the gallery launches quickly.
#'
#' The example settings each tab opens on are the same ones the module's own
#' `*App()` function (e.g. [plotthis_BoxPlotApp()]) and the Figure Builder start
#' from, so any of them can be reproduced by passing the same `defaults` to the
#' module in your own app.
#'
#' The **Heatmap** tab needs the Bioconductor packages \pkg{ComplexHeatmap},
#' \pkg{InteractiveComplexHeatmap} and \pkg{circlize}, and is left out when
#' they are not installed.
#'
#' The Figure Builder tab embeds [figureBuilderUI()] / [figureBuilderServer()]
#' on the bundled example datasets. To run a standalone Figure Builder, or one
#' on your own datasets or modules, use [figureBuilderApp()].
#'
#' @param title A character string used as the navbar title and page title.
#' @param return_components Logical. When `FALSE` (the default) a
#'   [shiny::shinyApp()] object is returned. When `TRUE` a named list with `ui`
#'   and `server` elements is returned instead, which is convenient for
#'   deployment scripts that need an explicit `shinyApp(ui, server)` call.
#'
#' @return Either a [shiny::shinyApp()] object, or (when
#'   `return_components = TRUE`) a list with elements `ui` and `server`.
#'
#' @import shiny
#'
#' @export
#' @author Jared Andrews
#' @seealso [figureBuilderApp()], [createModuleApp()]
#' @examples
#' library(VizModules)
#' # Interactive only, as building the Heatmap tab loads its Bioconductor packages.
#' if (interactive()) {
#'     runApp(moduleGalleryApp())
#'
#'     # The UI and server separately, e.g. for a deployment app.R:
#'     parts <- moduleGalleryApp(return_components = TRUE)
#'     shinyApp(parts$ui, parts$server)
#' }
moduleGalleryApp <- function(title = "VizModules Gallery", return_components = FALSE) {
    showcase <- .module_showcase()
    datasets <- .example_datasets()
    info <- .gallery_package_info()

    menus <- lapply(.gallery_groups, function(group) {
        entries <- Filter(function(mod) mod$group == group, showcase)
        do.call(navbarMenu, c(
            list(group),
            unname(Map(function(id, mod) .gallery_module_tab(id, mod, info), names(entries), entries))
        ))
    })

    # navbarPage() returns a tag list, so the class the stylesheet is anchored
    # on goes on a wrapper.
    ui <- tags$div(class = "vizmodules-gallery", do.call(navbarPage, c(
        list(
            title = title,
            id = "active_tab",
            position = "static-top",
            collapsible = TRUE,
            windowTitle = title,
            header = .gallery_header(info)
        ),
        list(.gallery_overview_tab(showcase, info)),
        menus,
        list(tabPanel("Figure Builder", value = "figure_builder", figureBuilderUI("figure_builder")))
    )))

    server <- function(input, output, session) {
        start_module <- function(id) {
            mod <- showcase[[id]]
            entry <- datasets[[mod$dataset]]

            # A multi-table entry (the heatmap's matrix plus its per-sample
            # metadata) has only its primary table filtered and shown; the rest
            # rides along to the module untouched.
            parts <- .app_entry_parts(entry, mod$primary.table)
            filtered_data <- dataFilterServer(paste0(id, "_filter"), reactive(parts$primary))
            server_data <- if (is.data.frame(entry)) {
                filtered_data
            } else {
                reactive(parts$rebuild(filtered_data()))
            }

            # Built once, on the full dataset, with the tab's showcase defaults.
            output[[paste0(id, "_inputs_ui")]] <- renderUI({
                mod$inputs_ui(
                    id, entry,
                    defaults = mod$defaults,
                    title = h3(paste(mod$tab_label, "Settings"))
                )
            })

            # The same defaults the inputs were built with, so Reset returns to them.
            mod$server_fn(id, data = server_data, defaults = mod$defaults)
        }

        # Each module starts the first time its tab is opened.
        started <- character(0)
        observeEvent(input$active_tab, {
            id <- input$active_tab
            if (id %in% started) {
                return()
            }
            started <<- c(started, id)
            if (id %in% names(showcase)) {
                start_module(id)
            } else if (identical(id, "figure_builder")) {
                figureBuilderServer("figure_builder")
            }
        })
    }

    if (isTRUE(return_components)) {
        return(list(ui = ui, server = server))
    }

    shinyApp(ui, server)
}


# The gallery's navbar menus and Overview headings, in order.
.gallery_groups <- c("Distributions", "Comparisons", "Relationships", "Composition")

#' One module's gallery tab: its controls beside the plot and data table
#'
#' @param id The module id, used as the module's namespace.
#' @param mod The module's [.module_showcase()] entry.
#' @param info The list from [.gallery_package_info()].
#'
#' @return A [shiny::tabPanel()].
#'
#' @author Jared Andrews
#' @rdname INTERNAL_gallery_module_tab
#' @keywords internal
.gallery_module_tab <- function(id, mod, info) {
    tabPanel(
        mod$tab_label,
        value = id,
        sidebarLayout(
            sidebarPanel(
                width = 4,
                uiOutput(paste0(id, "_inputs_ui"))
            ),
            mainPanel(
                width = 8,
                tags$div(
                    class = "vizmodules-gallery-tab-header",
                    tags$span(mod$description),
                    .gallery_docs_link(mod, info)
                ),
                # Not a uiOutput(): the heatmap widget's scripts only work on
                # elements that are in the page when it loads.
                mod$output_ui(id),
                hr(),
                h4("Data Table"),
                p(class = "vizmodules-gallery-note", "Filtering the data table will update the plot."),
                dataFilterUI(paste0(id, "_filter"))
            )
        )
    )
}


#' A link to a module's reference page, which lists its controls
#'
#' @inheritParams .gallery_module_tab
#'
#' @return An `<a>` tag.
#'
#' @author Jared Andrews
#' @rdname INTERNAL_gallery_docs_link
#' @keywords internal
.gallery_docs_link <- function(mod, info) {
    tags$a(
        class = "vizmodules-gallery-docs",
        href = paste0(info$docs_url, "reference/", mod$module, "InputsUI.html"),
        target = "_blank", rel = "noopener noreferrer",
        `aria-label` = paste(mod$label, "documentation"),
        "Docs"
    )
}


#' Package details shown on the gallery's Overview tab and navbar
#'
#' @return A list with `authors`, `version`, `repo_url`, `docs_url` (ending in
#'   `/`), and `cran_url`.
#'
#' @author Jared Andrews
#' @rdname INTERNAL_gallery_package_info
#' @keywords internal
.gallery_package_info <- function() {
    desc <- utils::packageDescription("VizModules")
    field <- function(name) {
        value <- desc[[name]]
        if (is.null(value) || is.na(value) || !nzchar(trimws(value))) NA_character_ else value
    }

    authors <- tryCatch({
        people <- eval(str2expression(field("Authors@R")))
        paste(
            vapply(seq_along(people), function(i) {
                trimws(paste(c(people[[i]]$given, people[[i]]$family), collapse = " "))
            }, character(1)),
            collapse = ", "
        )
    }, error = function(e) NA_character_)
    if (is.na(authors) || !nzchar(trimws(authors))) {
        authors <- field("Author")
    }
    if (is.na(authors)) {
        authors <- "Unavailable"
    }

    urls <- trimws(strsplit(if (is.na(field("URL"))) "" else field("URL"), ",")[[1]])
    docs_url <- urls[grepl("github\\.io|pkgdown", urls)][1]
    repo_url <- urls[grepl("github\\.com", urls)][1]

    list(
        authors = gsub("[[:space:]]+", " ", trimws(authors)),
        version = .pkg_version("VizModules"),
        docs_url = if (is.na(docs_url)) "https://j-andrews7.github.io/VizModules/" else sub("/*$", "/", docs_url),
        repo_url = if (is.na(repo_url)) "https://github.com/j-andrews7/VizModules" else repo_url,
        cran_url = "https://cran.r-project.org/package=VizModules"
    )
}


#' The gallery's Overview tab
#'
#' Every module as a card under its menu's heading, then the Figure Builder.
#' Each card shows a mini-plot from `inst/src/moduleGalleryGlyphs.svg`, whose
#' symbols are named after the [.module_showcase()] ids, and opens its tab.
#'
#' @param showcase The [.module_showcase()] registry.
#' @param info The list from [.gallery_package_info()].
#'
#' @return A [shiny::tabPanel()].
#'
#' @author Jared Andrews
#' @rdname INTERNAL_gallery_overview_tab
#' @keywords internal
.gallery_overview_tab <- function(showcase, info) {
    link <- function(url, label) tags$a(href = url, target = "_blank", rel = "noopener noreferrer", label)

    card <- function(id, label, description, docs = NULL) {
        tags$div(
            class = "vizmodules-gallery-card",
            HTML(sprintf(
                '<svg class="vizmodules-gallery-glyph" aria-hidden="true"><use href="#vizmodules-glyph-%s"/></svg>', id
            )),
            tags$h3(tags$button(
                type = "button", class = "vizmodules-gallery-open", `data-gallery-tab` = id, label
            )),
            tags$p(description),
            docs
        )
    }

    groups <- lapply(.gallery_groups, function(group) {
        entries <- Filter(function(mod) mod$group == group, showcase)
        tagList(
            tags$h2(group),
            tags$div(
                class = "vizmodules-gallery-cards",
                unname(Map(function(id, mod) {
                    card(id, mod$label, mod$description, .gallery_docs_link(mod, info))
                }, names(entries), entries))
            )
        )
    })

    glyphs <- system.file("src", "moduleGalleryGlyphs.svg", package = "VizModules")

    tabPanel(
        "Overview",
        value = "overview",
        HTML(readLines(glyphs, encoding = "UTF-8")),
        tags$div(
            class = "vizmodules-gallery-overview",
            tags$h1("VizModules"),
            tags$p(
                class = "vizmodules-gallery-lede",
                "Interactive plot modules for Shiny apps. Each one opens here on example data with its",
                "main features switched on, and every control can be changed from its sidebar."
            ),
            tags$div(
                class = "vizmodules-gallery-links",
                link(info$docs_url, "Documentation"),
                link(info$repo_url, "GitHub"),
                link(info$cran_url, "CRAN")
            ),
            groups,
            if (is.null(showcase$heatmap)) {
                tags$p(
                    class = "vizmodules-gallery-note", style = "margin-top: 16px;",
                    "To add the Heatmap module, install ComplexHeatmap, InteractiveComplexHeatmap, and",
                    "circlize with", tags$code("BiocManager::install()"), "and restart the gallery."
                )
            },
            tags$h2("Multi-panel figures"),
            tags$div(
                class = "vizmodules-gallery-cards",
                card(
                    "figure_builder", "Figure Builder",
                    "Arrange several modules on one page and export it as an editable SVG."
                )
            ),
            tags$p(
                class = "vizmodules-gallery-note vizmodules-gallery-footer",
                paste0("VizModules ", info$version, " by ", info$authors)
            )
        )
    )
}


#' The gallery's header: its stylesheet and script, and the navbar's links
#'
#' @param info The list from [.gallery_package_info()].
#'
#' @return A [shiny::tagList()].
#'
#' @importFrom htmltools htmlDependency
#'
#' @author Jared Andrews
#' @rdname INTERNAL_gallery_header
#' @keywords internal
.gallery_header <- function(info) {
    external <- function(url, ...) tags$a(href = url, target = "_blank", rel = "noopener noreferrer", ...)

    tagList(
        shinyjs::useShinyjs(),
        htmlDependency(
            name = "vizmodules-gallery",
            version = .pkg_version("VizModules"),
            src = "src",
            package = "VizModules",
            script = "moduleGallery.js",
            stylesheet = "moduleGallery.css",
            all_files = FALSE
        ),
        # Moved into the navbar by moduleGallery.js.
        tags$div(
            class = "vizmodules-gallery-extras",
            tags$ul(
                class = "nav navbar-nav navbar-right",
                tags$li(external(info$repo_url, icon("github"), "Repo")),
                tags$li(external(info$docs_url, "Docs")),
                tags$li(tags$span(class = "vizmodules-gallery-version", paste0("v", info$version)))
            )
        )
    )
}
