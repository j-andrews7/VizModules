library(shiny)
library(plotly)
library(DT)
library(colourpicker)
library(sortable)

dat <- as.data.frame(readRDS("example_rnaseq.rds"))
conditions <- levels(dat$condition)
group_cols <- c("cell_type", "gene", "condition", "replicate")
value_cols <- c("log2_cpm", "avg_expression", "neg_log10_pval")

# ---- Control definitions ----------------------------------------------------

ctl <- function(id, label, type, start, ...) list(id = id, label = label, type = type, start = start, ...)
sel <- function(id, label, choices, start = choices[[1]]) ctl(id, label, "select", start, choices = choices)
multi <- function(id, label, choices, start) ctl(id, label, "multi", start, choices = choices)
chk <- function(id, label, start) ctl(id, label, "check", start)
num <- function(id, label, start = NA_real_) ctl(id, label, "number", start)
txt <- function(id, label, start = "") ctl(id, label, "text", start)
clr <- function(id, label, start = "#000000") ctl(id, label, "colour", start)

fonts <- c("Arial", "Balto", "Courier New", "Droid Sans", "Droid Serif", "Droid Sans Mono",
           "Gravitas One", "Old Standard TT", "Open Sans", "Overpass", "PT Sans Narrow",
           "Raleway", "Times New Roman", "Verdana", "sans-serif", "serif", "monospace")
none <- c("(none)" = "")
adjustments <- c(none, "log2", "log", "log10", "neg_log10", "log1p", "as.factor", "abs", "sqrt")
scale_choices <- c("fixed", "free", "free_x", "free_y")

palette_controls <- function() {
  list(clr("palette.colours.Healthy", "Healthy Color", "#0072B2"),
       clr("palette.colours.Disease", "Disease Color", "#D55E00"))
}

legend_controls <- function() {
  list(chk("legend.show", "Show Legend", TRUE),
       sel("legend.font.family", "Legend Font", fonts),
       clr("legend.font.color", "Legend Font Color"),
       num("legend.title.size", "Legend Title Size", 14),
       num("legend.text.size", "Legend Text Size", 12))
}

axis_controls <- function(angle_x) {
  list(num("axis.title.font.size", "Axis Title Size", 18),
       clr("axis.title.font.color", "Axis Title Color"),
       sel("axis.title.font.family", "Axis Title Font", fonts),
       chk("axis.showline", "Show Axis Borders", TRUE),
       chk("axis.mirror", "Mirror Axis Borders", TRUE),
       chk("show.grid.x", "Show X Gridlines", TRUE),
       chk("show.grid.y", "Show Y Gridlines", TRUE),
       clr("grid.color", "Gridline Color", "#CCCCCC"),
       clr("axis.linecolor", "Axis Line Color"),
       num("axis.linewidth", "Axis Line Width", 0.5),
       num("axis.tickfont.size.x", "X Tick Label Size", 12),
       num("axis.tickfont.size.y", "Y Tick Label Size", 12),
       clr("axis.tickfont.color.x", "X Tick Label Color"),
       clr("axis.tickfont.color.y", "Y Tick Label Color"),
       sel("axis.tickfont.family", "Tick Label Font", fonts),
       num("axis.tickangle.x", "X Tick Label Angle", angle_x),
       num("axis.tickangle.y", "Y Tick Label Angle", 0),
       sel("axis.ticks", "Tick Position", c("outside", "inside", none)),
       clr("axis.tickcolor", "Tick Mark Color"),
       num("axis.ticklen", "Tick Mark Length", 5),
       num("axis.tickwidth", "Tick Mark Width", 1),
       chk("axis.scientific", "Scientific Notation Ticks", FALSE),
       num("axis.padding.x", "X Axis Padding"))
}

facet_title_controls <- function() {
  list(num("facet.title.font.size", "Facet Subplot Title Size", 18),
       clr("facet.title.font.color", "Facet Title Color"),
       sel("facet.title.font.family", "Facet Title Font", fonts))
}

refline_controls <- function() {
  style <- function(prefix, axis) {
    list(txt(paste0(prefix, ".colors"), paste(axis, "Colors"), "#000000"),
         txt(paste0(prefix, ".widths"), paste(axis, "Widths"), "1"),
         txt(paste0(prefix, ".linetypes"), paste(axis, "Line Types"), "dashed"),
         txt(paste0(prefix, ".opacities"), paste(axis, "Opacities (0-1)"), "1"))
  }
  c(list(txt("hline.intercepts", "Y-intercepts")), style("hline", "Y"),
    list(txt("vline.intercepts", "X-intercepts")), style("vline", "X"),
    list(txt("abline.slopes", "Ab Slopes"), txt("abline.intercepts", "Ab Y-intercepts")),
    style("abline", "Ab"))
}

box_spec <- list(
  Data = c(list(
    sel("x.data", "X Data", group_cols),
    sel("y.data", "Y Data", value_cols),
    chk("show.outliers", "Show Outliers", TRUE)),
    palette_controls(),
    list(ctl("x.order", "X Order", "order", NULL))),
  Adjustments = list(
    num("boxplot.width", "Boxplot Width", 0.8),
    txt("sort_x", "Sort X By"),
    num("y.max", "Max Value of Y Axis"),  # start value is fitted below
    num("y.min", "Y Axis Min", 0),
    chk("add.points", "Add Jitter Points", FALSE),
    num("pt.size", "Point Size", 1),
    num("pt.alpha", "Point Alpha", 1),
    chk("webgl", "Plot with WebGL", TRUE),
    num("jitter.width", "Jitter Width", 0.3),
    clr("pt.color", "Point Outline Colour")),
  Highlight = list(
    txt("highlight", "Highlight"),
    clr("highlight.colour", "Highlight Colour"),
    num("highlight.size", "Highlight Size", 1),
    num("highlight.alpha", "Highlight Alpha", 1)),
  Facet = list(
    sel("facet.scale", "Facet Scale", scale_choices),
    num("facet.ncol", "Columns"),
    num("facet.nrow", "Rows"),
    chk("facet.by.row", "Facet by Row", TRUE),
    num("subplot.margin.x", "Subplot Spacing (Horizontal)", 0.03),
    num("subplot.margin.y", "Subplot Spacing (Vertical)", 0.1)),
  Stats = list(
    chk("stats.enabled", "Enable Stats", TRUE),
    sel("stat.test", "Test", c("wilcox.test", "t.test", "kruskal.test", "anova")),
    sel("stat.p.adjust", "P-value Adjustment",
        c("holm", "hochberg", "hommel", "bonferroni", "BH", "BY", "fdr", "none"), "BH"),
    sel("stat.display", "Display", c("p.adj", "p.value", "symbol")),
    num("stat.sig.threshold", "Significance Threshold", 0.05),
    chk("stat.hide.ns", "Hide Non-Significant", FALSE),
    chk("stat.paired", "Paired Test", FALSE),
    multi("stat.pairs", "Comparisons",
          apply(combn(conditions, 2), 2, paste, collapse = " vs "), character(0)),
    clr("stat.line.color", "Line Color"),
    num("stat.line.width", "Line Width", 1),
    sel("stat.bracket.style", "Bracket Style", c("capped", "flat")),
    num("stat.step.increase", "Bracket Spacing", 0.06),
    num("stat.text.bump", "Text Offset", 0.04),
    num("stat.bracket.inset", "Bracket Inset", 0.025),
    chk("stat.per.facet", "Per Facet Panel", TRUE)),
  Legend = legend_controls(),
  Axes = c(list(chk("rotate", "Rotate (swap X/Y)", FALSE)), axis_controls(-45), facet_title_controls()),
  Lines = refline_controls()
)

line_spec <- list(
  Data = list(
    multi("x.value", "X Values", c(group_cols, value_cols), "cell_type"),
    multi("y.value", "Y Values", c(group_cols, value_cols), "log2_cpm"),
    chk("error.bar", "Error Bars", TRUE),
    chk("error.ribbon", "Error Ribbon", FALSE),
    sel("error.bar.type", "Error Type", c("sd", "sem", "ci95", "columns"), "sem"),
    sel("error.bar.ci.method", "Confidence Interval Method", c("normal", "t")),
    sel("error.lower", "Lower Bound", c(none, value_cols)),
    sel("error.upper", "Upper Bound", c(none, value_cols)),
    chk("order.by", "Order by Y", FALSE),
    sel("x.adjustment", "X Adjustment", adjustments),
    sel("y.adjustment", "Y Adjustment", adjustments)),
  Facet = list(
    sel("facet.by", "Facet By", c(none, group_cols)),
    sel("facet.scales", "Facet Scales", scale_choices),
    num("facet.nrow", "Rows"),
    num("facet.ncol", "Columns"),
    num("subplot.margin.x", "Subplot Spacing (Horizontal)", 0.05),
    num("subplot.margin.y", "Subplot Spacing (Vertical)", 0.05)),
  Aesthetics = c(list(
    sel("plot.mode", "Plot Type", c("lines", "markers", "lines+markers")),
    sel("line.type", "Line Type", c("solid", "dot", "dash", "longdash", "dashdot", "longdashdot"))),
    palette_controls(),
    list(clr("error.bar.colour", "Error Bar Colour"),
         num("error.bar.width", "Error Bar Width", 1),
         num("error.ribbon.opacity", "Ribbon Opacity", 0.25))),
  Legend = legend_controls(),
  Axes = c(list(
    chk("flip.x", "Flip X Axis", FALSE),
    chk("flip.y", "Flip Y Axis", FALSE),
    sel("title.font.family", "Title Font", fonts),
    clr("title.font.color", "Title Color"),
    num("title.font.size", "Title Size", 26),
    num("axis.title.horizontal.position", "Title position", 0.5)),
    axis_controls(0),
    list(num("axis.padding.y", "Y Axis Padding")),
    facet_title_controls()),
  Lines = refline_controls()
)

flatten_spec <- function(spec) unlist(unname(spec), recursive = FALSE)
defaults_of <- function(spec) {
  controls <- flatten_spec(spec)
  setNames(lapply(controls, `[[`, "start"), vapply(controls, `[[`, "", "id"))
}

# ---- Helpers ----------------------------------------------------------------

`%or%` <- function(x, y) if (length(x) != 1 || is.na(x)) y else x

# Evaluates user-typed expressions with a fixed set of functions and the data columns only.
allowed_functions <- c(
  "+", "-", "*", "/", "^", "%%", "%/%", "(", ":", "==", "!=", "<", ">", "<=", ">=",
  "&", "|", "!", "&&", "||", "%in%", "c", "is.na", "mean", "median", "sum", "min", "max",
  "sd", "var", "IQR", "mad", "quantile", "length", "unique", "abs", "log", "log2", "log10",
  "log1p", "sqrt", "exp", "round", "rank", "which", "which.max", "which.min", "range",
  "any", "all", "grepl", "nchar", "as.numeric", "as.character")

safe_eval <- function(text, data) {
  expr <- parse(text = text, keep.source = FALSE)
  if (length(expr) != 1) stop("enter a single expression")
  check <- function(e) {
    if (is.call(e)) {
      f <- e[[1]]
      if (!is.name(f) || !as.character(f) %in% allowed_functions) {
        stop("function not allowed: ", deparse(f)[1])
      }
      lapply(as.list(e)[-1], check)
    } else if (is.name(e)) {
      if (!as.character(e) %in% c(names(data), "T", "F", "")) stop("unknown name: ", as.character(e))
    }
    invisible()
  }
  check(expr[[1]])
  functions <- list2env(mget(allowed_functions, envir = baseenv(), mode = "function",
                             ifnotfound = list(NULL)), parent = emptyenv())
  for (f in c("sd", "var", "IQR", "mad", "quantile", "median")) assign(f, get(f, asNamespace("stats")), functions)
  assign("T", TRUE, functions)
  assign("F", FALSE, functions)
  eval(expr[[1]], list2env(as.list(data), parent = functions))
}

split_list <- function(x) {
  parts <- trimws(strsplit(x %||% "", ",")[[1]])
  parts[nzchar(parts)]
}
split_numbers <- function(x) {
  v <- suppressWarnings(as.numeric(split_list(x)))
  v[is.finite(v)]
}

hex_colour <- function(x, fallback = "#000000") {
  tryCatch({
    m <- grDevices::col2rgb(x)
    sprintf("#%02X%02X%02X", m[1], m[2], m[3])
  }, error = function(e) fallback)
}
rgba <- function(x, alpha) {
  m <- grDevices::col2rgb(x)
  sprintf("rgba(%d,%d,%d,%g)", m[1], m[2], m[3], alpha)
}
condition_colours <- function(s) {
  setNames(vapply(conditions, function(g) s[[paste0("palette.colours.", g)]], ""), conditions)
}

present_levels <- function(v) {
  if (is.factor(v)) levels(droplevels(v)) else as.character(sort(unique(v[!is.na(v)])))
}

facet_grid_layout <- function(n, nrow, ncol, byrow, mx, my) {
  valid <- function(v) length(v) == 1 && is.finite(v) && v >= 1
  has_r <- valid(nrow)
  has_c <- valid(ncol)
  nc <- if (has_c) floor(ncol) else if (has_r) ceiling(n / floor(nrow)) else if (n <= 3) n else ceiling(sqrt(n))
  nr <- if (has_r) floor(nrow) else ceiling(n / nc)
  if (nr * nc < n) {
    if (has_c) nr <- ceiling(n / nc) else nc <- ceiling(n / nr)
  }
  i <- seq_len(n) - 1
  row <- if (byrow) i %/% nc else i %% nr
  col <- if (byrow) i %% nc else i %/% nr
  nr <- max(row) + 1
  nc <- max(col) + 1
  mx <- if (nc > 1) min(max(mx %or% 0, 0), 0.9 / (nc - 1)) else 0
  my <- if (nr > 1) min(max(my %or% 0, 0), 0.9 / (nr - 1)) else 0
  w <- (1 - (nc - 1) * mx) / nc
  h <- (1 - (nr - 1) * my) / nr
  g <- data.frame(row = row, col = col, x0 = col * (w + mx), y1 = 1 - row * (h + my))
  g$x1 <- pmin(g$x0 + w, 1)
  g$y0 <- pmax(g$y1 - h, 0)
  g$bottom <- g$row == ave(g$row, g$col, FUN = max)
  g$left <- g$col == ave(g$col, g$row, FUN = min)
  g
}

axis_name <- function(letter, i) paste0(letter, if (i == 1) "" else i)

# `a` describes one screen axis: range, optional category labels and whether to show tick labels.
make_axis <- function(s, letter, a, domain, anchor, show_labels) {
  out <- list(
    domain = c(domain[1], domain[2]), anchor = anchor, range = a$range, autorange = FALSE,
    zeroline = FALSE,
    showline = s$axis.showline, mirror = s$axis.showline && s$axis.mirror,
    linecolor = s$axis.linecolor, linewidth = s$axis.linewidth %or% 0.5,
    showgrid = s[[paste0("show.grid.", letter)]], gridcolor = s$grid.color,
    ticks = s$axis.ticks, tickcolor = s$axis.tickcolor,
    ticklen = s$axis.ticklen %or% 5, tickwidth = s$axis.tickwidth %or% 1,
    tickangle = s[[paste0("axis.tickangle.", letter)]] %or% 0,
    tickfont = list(size = s[[paste0("axis.tickfont.size.", letter)]] %or% 12,
                    color = s[[paste0("axis.tickfont.color.", letter)]],
                    family = s$axis.tickfont.family),
    showticklabels = show_labels)
  if (!is.null(a$labels)) {
    out$tickmode <- "array"
    out$tickvals <- I(seq_along(a$labels))
    out$ticktext <- I(a$labels)
  } else if (s$axis.scientific) {
    out$tickformat <- ".1e"
  } else {
    out$exponentformat <- "none"
  }
  out
}

# Approximate pixel depth of the tick labels, used to place the shared axis titles.
label_depth <- function(s, letter, a) {
  size <- s[[paste0("axis.tickfont.size.", letter)]] %or% 12
  angle <- (s[[paste0("axis.tickangle.", letter)]] %or% 0) * pi / 180
  chars <- if (is.null(a$labels)) 4 else max(nchar(a$labels), 1)
  long <- chars * size * 0.6
  if (letter == "x") long * abs(sin(angle)) + size * abs(cos(angle)) else long * abs(cos(angle)) + size * abs(sin(angle))
}

reference_lines <- function(s, i, xrange, yrange) {
  xref <- axis_name("x", i)
  yref <- axis_name("y", i)
  dashes <- c(solid = "solid", dashed = "dash", dotted = "dot", dotdash = "dashdot",
              longdash = "longdash", twodash = "10px,3px,4px,3px")
  styled <- function(kind, k, shape) {
    pick <- function(field, default) {
      v <- split_list(s[[paste0(kind, ".", field)]])
      if (length(v)) v[(k - 1) %% length(v) + 1] else default
    }
    width <- suppressWarnings(as.numeric(pick("widths", "1")))
    opacity <- suppressWarnings(as.numeric(pick("opacities", "1")))
    dash <- unname(dashes[pick("linetypes", "dashed")])
    c(shape, list(type = "line", opacity = min(max(opacity %or% 1, 0), 1),
                  line = list(color = hex_colour(pick("colors", "#000000")),
                              width = width %or% 1, dash = dash %or% "dash")))
  }
  h <- split_numbers(s$hline.intercepts)
  v <- split_numbers(s$vline.intercepts)
  slopes <- split_numbers(s$abline.slopes)
  ints <- split_numbers(s$abline.intercepts)
  if (!length(ints)) ints <- 0
  xr <- sort(xrange)
  c(lapply(seq_along(h), function(k) {
    styled("hline", k, list(xref = paste(xref, "domain"), x0 = 0, x1 = 1, yref = yref, y0 = h[k], y1 = h[k]))
  }), lapply(seq_along(v), function(k) {
    styled("vline", k, list(xref = xref, x0 = v[k], x1 = v[k], yref = paste(yref, "domain"), y0 = 0, y1 = 1))
  }), lapply(seq_along(slopes), function(k) {
    a <- ints[(k - 1) %% length(ints) + 1]
    styled("abline", k, list(xref = xref, x0 = xr[1], x1 = xr[2], yref = yref,
                             y0 = a + slopes[k] * xr[1], y1 = a + slopes[k] * xr[2]))
  }))
}

# Lays out the panels, axes, facet titles, shared axis titles, legend and reference lines.
assemble_figure <- function(s, traces, grid, panel_titles, xaxes, yaxes, scales,
                            xtitle, ytitle, shapes = list(), annotations = list(), main_title = NULL) {
  free_x <- scales %in% c("free", "free_x")
  free_y <- scales %in% c("free", "free_y")
  layout <- list()
  for (i in seq_len(nrow(grid))) {
    g <- grid[i, ]
    layout[[axis_name("xaxis", i)]] <- make_axis(s, "x", xaxes[[i]], c(g$x0, g$x1),
                                                 axis_name("y", i), free_x || g$bottom)
    layout[[axis_name("yaxis", i)]] <- make_axis(s, "y", yaxes[[i]], c(g$y0, g$y1),
                                                 axis_name("x", i), free_y || g$left)
    shapes <- c(shapes, reference_lines(s, i, xaxes[[i]]$range, yaxes[[i]]$range))
    if (!is.null(panel_titles)) {
      annotations <- c(annotations, list(list(
        text = panel_titles[i], showarrow = FALSE, xref = "paper", yref = "paper",
        x = (g$x0 + g$x1) / 2, y = g$y1, xanchor = "center", yanchor = "bottom",
        font = list(size = s$facet.title.font.size %or% 18, color = s$facet.title.font.color,
                    family = s$facet.title.font.family))))
    }
  }

  title_font <- list(size = s$axis.title.font.size %or% 18, color = s$axis.title.font.color,
                     family = s$axis.title.font.family)
  ticklen <- s$axis.ticklen %or% 5
  xshift <- max(vapply(xaxes, function(a) label_depth(s, "x", a), 0)) + ticklen + 8
  yshift <- max(vapply(yaxes, function(a) label_depth(s, "y", a), 0)) + ticklen + 8
  annotations <- c(annotations, list(
    list(text = xtitle, showarrow = FALSE, xref = "paper", yref = "paper", x = 0.5, y = 0,
         xanchor = "center", yanchor = "top", yshift = -xshift, font = title_font),
    list(text = ytitle, showarrow = FALSE, xref = "paper", yref = "paper", x = 0, y = 0.5,
         xanchor = "right", yanchor = "middle", xshift = -yshift, textangle = -90, font = title_font)))

  margin <- list(l = yshift + title_font$size * 1.6 + 10, b = xshift + title_font$size * 1.6 + 10, r = 30,
                 t = if (is.null(panel_titles)) 30 else (s$facet.title.font.size %or% 18) * 1.6 + 15)
  if (!is.null(main_title)) {
    pos <- min(max(s$axis.title.horizontal.position %or% 0.5, 0), 1)
    size <- s$title.font.size %or% 26
    margin$t <- margin$t + size * 1.5
    layout$title <- list(
      text = main_title, x = pos, xref = "paper", y = 1, yref = "container", yanchor = "top",
      pad = list(t = 10), xanchor = if (pos < 1 / 3) "left" else if (pos > 2 / 3) "right" else "center",
      font = list(size = size, color = s$title.font.color, family = s$title.font.family))
  }

  legend_font <- function(size) {
    list(size = size, color = s$legend.font.color, family = s$legend.font.family)
  }
  layout <- c(layout, list(
    shapes = shapes, annotations = annotations, margin = margin,
    showlegend = s$legend.show, hovermode = "closest", boxmode = "overlay",
    legend = list(title = list(text = "condition", font = legend_font(s$legend.title.size %or% 14)),
                  font = legend_font(s$legend.text.size %or% 12))))

  fig <- plotly_build(plot_ly(type = "scatter", mode = "markers"))
  fig$x$data <- traces
  fig$x$layout <- layout
  fig$x$config <- list(displaylogo = FALSE, responsive = TRUE,
                       toImageButtonOptions = list(format = "svg"))
  fig
}

# ---- Box plot ---------------------------------------------------------------

box_x_order <- function(data, x_col, order) {
  lv <- levels(data[[x_col]])
  c(intersect(order, lv), setdiff(lv, order))
}

highlighted_rows <- function(text, data) {
  text <- trimws(text)
  if (!nzchar(text)) return(list(rows = character(0)))
  value <- tryCatch(safe_eval(text, data), error = function(e) e)
  if (inherits(value, "error")) {
    # A bare comma-separated list of row numbers or row names.
    items <- gsub("^[\"']|[\"']$", "", split_list(text))
    if (length(items) && all(items %in% rownames(dat))) return(list(rows = items))
    return(list(rows = character(0), warning = paste("Highlight:", conditionMessage(value))))
  }
  rows <- if (is.logical(value)) {
    rownames(data)[which(rep_len(value, nrow(data)))]
  } else if (is.numeric(value)) {
    rownames(dat)[value[value %in% seq_len(nrow(dat))]]
  } else {
    as.character(value)
  }
  list(rows = intersect(rows, rownames(data)))
}

# A "family" is the set of boxes compared with each other: the conditions within one
# x group, or the x groups themselves when x is condition.
box_tests <- function(d, x_col, x_levels, s) {
  split <- x_col != "condition"
  families <- if (split) x_levels else "all"
  omnibus <- s$stat.test %in% c("kruskal.test", "anova")
  wanted <- s$stat.pairs
  out <- list()
  unequal <- FALSE
  for (family in families) {
    sub <- if (split) d[d[[x_col]] == family, , drop = FALSE] else d
    members <- if (split) conditions else x_levels
    values <- lapply(setNames(members, members), function(m) {
      v <- sub[[s$y.data]][sub[[if (split) "condition" else x_col]] == m]
      v[is.finite(v)]
    })
    values <- values[lengths(values) > 0]
    if (length(values) < 2) next
    add <- function(a, b, p) {
      out[[length(out) + 1]] <<- data.frame(family = family, a = a, b = b, p = p)
    }
    if (omnibus) {
      p <- tryCatch(suppressWarnings(
        if (s$stat.test == "kruskal.test") {
          kruskal.test(values)$p.value
        } else {
          long <- stack(values)
          summary(aov(values ~ ind, long))[[1]][1, "Pr(>F)"]
        }), error = function(e) NA_real_)
      add(names(values)[1], names(values)[length(values)], p %||% NA_real_)
    } else {
      for (pair in combn(names(values), 2, simplify = FALSE)) {
        if (length(wanted) && !paste(pair, collapse = " vs ") %in% wanted) next
        a <- values[[pair[1]]]
        b <- values[[pair[2]]]
        p <- NA_real_
        if (s$stat.paired && length(a) != length(b)) {
          unequal <- TRUE
        } else {
          test <- match.fun(s$stat.test)
          p <- tryCatch(suppressWarnings(test(a, b, paired = s$stat.paired)$p.value),
                        error = function(e) NA_real_)
        }
        add(pair[1], pair[2], p)
      }
    }
  }
  list(tests = do.call(rbind, out), unequal = unequal)
}

stat_label <- function(p, p_adj, s) {
  if (is.na(p_adj)) return("n/a")
  threshold <- s$stat.sig.threshold %or% 0.05
  if (p_adj > threshold) return("ns")
  if (s$stat.display == "symbol") {
    return(if (p_adj <= 1e-4) "****" else if (p_adj <= 1e-3) "***" else if (p_adj <= 0.01) "**" else "*")
  }
  formatC(if (s$stat.display == "p.value") p else p_adj, digits = 2, format = "g")
}

build_box <- function(data, s, facet_col) {
  x_col <- s$x.data
  y_col <- s$y.data
  data <- data[is.finite(data[[y_col]]), , drop = FALSE]
  validate(need(nrow(data) > 0, "No rows match the table filters."))
  warnings <- character(0)
  colours <- condition_colours(s)
  rotate <- s$rotate
  split <- x_col != "condition"

  x_all <- box_x_order(data, x_col, s$x.order)
  x_all <- x_all[x_all %in% as.character(data[[x_col]])]
  if (nzchar(trimws(s$sort_x))) {
    keys <- tryCatch(
      sapply(x_all, function(l) safe_eval(s$sort_x, data[data[[x_col]] == l, , drop = FALSE])[1]),
      error = function(e) e)
    if (inherits(keys, "error")) {
      warnings <- c(warnings, paste("Sort X By:", conditionMessage(keys)))
    } else {
      x_all <- x_all[order(keys)]
    }
  }

  panels <- present_levels(data[[facet_col]])
  grid <- facet_grid_layout(length(panels), s$facet.nrow, s$facet.ncol, s$facet.by.row,
                            s$subplot.margin.x, s$subplot.margin.y)
  free_x <- s$facet.scale %in% c("free", "free_x")
  free_y <- s$facet.scale %in% c("free", "free_y")
  panel_data <- lapply(panels, function(p) data[data[[facet_col]] == p, , drop = FALSE])
  panel_x <- lapply(panel_data, function(d) if (free_x) x_all[x_all %in% as.character(d[[x_col]])] else x_all)

  width <- max(s$boxplot.width %or% 0.8, 0.01)
  slot <- if (split) width / length(conditions) else width
  offset <- function(g) if (split) (match(g, conditions) - (length(conditions) + 1) / 2) * slot else 0

  # Statistics, adjusted across every test shown in the figure.
  tests <- vector("list", length(panels))
  if (s$stats.enabled) {
    results <- if (s$stat.per.facet) {
      Map(function(d, x) box_tests(d, x_col, x, s), panel_data, panel_x)
    } else {
      list(box_tests(data, x_col, x_all, s))
    }
    if (any(vapply(results, `[[`, TRUE, "unequal"))) {
      warnings <- c(warnings, "Paired tests need equal group sizes; unequal comparisons are marked n/a.")
    }
    all_tests <- do.call(rbind, lapply(seq_along(results), function(i) {
      if (!is.null(results[[i]]$tests)) cbind(results[[i]]$tests, panel = i)
    }))
    if (!is.null(all_tests)) {
      all_tests$p.adj <- p.adjust(all_tests$p, method = s$stat.p.adjust)
      tests <- lapply(seq_along(panels), function(i) {
        all_tests[all_tests$panel == if (s$stat.per.facet) i else 1, , drop = FALSE]
      })
    }
  }

  # Vertical extent of each panel, then bracket positions.
  extent <- function(d) {
    top <- max(d[[y_col]])
    low <- s$y.min %or% (min(d[[y_col]]) - 0.05 * diff(range(d[[y_col]])))
    span <- top - min(low, d[[y_col]])
    list(low = low, top = top, span = if (span > 0) span else 1)
  }
  shared <- extent(data)
  brackets <- vector("list", length(panels))
  highs <- numeric(length(panels))
  for (i in seq_along(panels)) {
    d <- panel_data[[i]]
    e <- if (free_y) extent(d) else shared
    highs[i] <- max(d[[y_col]]) + 0.05 * e$span
    tt <- tests[[i]]
    if (is.null(tt) || !nrow(tt)) next
    if (s$stat.hide.ns) tt <- tt[!is.na(tt$p.adj) & tt$p.adj <= (s$stat.sig.threshold %or% 0.05), ]
    level <- list()
    for (k in seq_len(nrow(tt))) {
      r <- tt[k, ]
      family <- r$family
      level[[family]] <- (level[[family]] %||% 0) + 1
      values <- if (split) d[[y_col]][d[[x_col]] == family] else d[[y_col]]
      ends <- if (split) {
        match(family, panel_x[[i]]) + c(offset(r$a), offset(r$b))
      } else {
        match(c(r$a, r$b), panel_x[[i]])
      }
      if (!length(values) || anyNA(ends)) next
      y <- max(values) + level[[family]] * (s$stat.step.increase %or% 0.06) * e$span
      text_y <- y + (s$stat.text.bump %or% 0.04) * e$span
      inset <- s$stat.bracket.inset %or% 0
      brackets[[i]] <- c(brackets[[i]], list(list(
        x0 = min(ends) + inset, x1 = max(ends) - inset, y = y, text_y = text_y,
        cap = 0.015 * e$span, label = stat_label(r$p, r$p.adj, s))))
      highs[i] <- max(highs[i], max(y, text_y) + 0.06 * e$span)
    }
  }
  fitted_high <- if (free_y) highs else rep(max(highs), length(panels))
  fitted_low <- if (free_y) vapply(panel_data, function(d) extent(d)$low, 0) else rep(shared$low, length(panels))
  y_high <- fitted_high
  if (is.finite(s$y.max %or% NA)) y_high[] <- s$y.max
  if (any(y_high <= fitted_low)) {
    warnings <- c(warnings, "The y-axis maximum must exceed the minimum; the fitted maximum is used.")
    y_high <- fitted_high
  }

  highlight <- highlighted_rows(s$highlight, data)
  warnings <- c(warnings, highlight$warning)

  # Screen coordinates: `pos` runs along the categories, `val` along the measurements.
  xy <- function(pos, val) if (rotate) list(x = val, y = pos) else list(x = pos, y = val)
  point_type <- if (s$webgl && nrow(data) >= 5000) "scattergl" else "scatter"
  set.seed(1)
  jitter <- setNames(runif(nrow(data), -0.5, 0.5), rownames(data))

  traces <- list()
  shapes <- list()
  annotations <- list()
  in_legend <- character(0)
  xaxes <- yaxes <- vector("list", length(panels))
  for (i in seq_along(panels)) {
    d <- panel_data[[i]]
    xl <- panel_x[[i]]
    xref <- axis_name("x", i)
    yref <- axis_name("y", i)
    position <- match(as.character(d[[x_col]]), xl) +
      if (split) offset(as.character(d$condition)) else 0

    for (g in conditions) {
      in_g <- d$condition == g
      if (!any(in_g)) next
      values <- split(d[[y_col]][in_g], factor(position[in_g]))
      pos <- as.numeric(names(values))
      stats <- vapply(values, function(v) {
        q <- unname(quantile(v, c(0.25, 0.5, 0.75)))
        fence <- 1.5 * (q[3] - q[1])
        inside <- v[v >= q[1] - fence & v <= q[3] + fence]
        c(q, min(inside), max(inside))
      }, numeric(5))
      traces <- c(traces, list(c(
        list(type = "box", name = g, legendgroup = g, showlegend = !g %in% in_legend,
             q1 = I(stats[1, ]), median = I(stats[2, ]), q3 = I(stats[3, ]),
             lowerfence = I(stats[4, ]), upperfence = I(stats[5, ]),
             width = slot * 0.95, fillcolor = colours[[g]],
             line = list(color = "#333333", width = 1),
             orientation = if (rotate) "h" else "v",
             hoverinfo = if (rotate) "x+name" else "y+name",
             xaxis = xref, yaxis = yref),
        if (rotate) list(y = I(pos)) else list(x = I(pos)))))
      in_legend <- union(in_legend, g)
    }

    hover <- sprintf("%s<br>%s<br>%s, %s<br>%s: %g", d$cell_type, d$gene, d$condition,
                     d$replicate, y_col, d[[y_col]])
    points <- function(keep, pos, colour, outline, size, alpha, legend_group) {
      c(list(type = point_type, mode = "markers", showlegend = FALSE, legendgroup = legend_group,
             name = legend_group, text = I(hover[keep]), hoverinfo = "text",
             marker = list(color = colour, size = max(size, 0) * 6, opacity = min(max(alpha, 0), 1),
                           line = list(color = outline, width = 1)),
             xaxis = xref, yaxis = yref),
        lapply(xy(pos[keep], d[[y_col]][keep]), I))
    }
    jittered <- position + jitter[rownames(d)] * (s$jitter.width %or% 0) * slot
    outlier <- ave(d[[y_col]], position, d$condition, FUN = function(v) {
      q <- quantile(v, c(0.25, 0.75))
      as.numeric(v < q[1] - 1.5 * diff(q) | v > q[2] + 1.5 * diff(q))
    }) == 1
    shown <- if (s$add.points) rep(TRUE, nrow(d)) else s$show.outliers & outlier
    at <- if (s$add.points) jittered else position
    for (g in conditions) {
      keep <- shown & d$condition == g
      if (any(keep)) {
        traces <- c(traces, list(points(keep, at, colours[[g]], s$pt.color,
                                        s$pt.size %or% 1, s$pt.alpha %or% 1, g)))
      }
      keep <- rownames(d) %in% highlight$rows & d$condition == g
      if (any(keep)) {
        traces <- c(traces, list(points(keep, at, s$highlight.colour, s$highlight.colour,
                                        s$highlight.size %or% 1, s$highlight.alpha %or% 1, g)))
      }
    }

    line <- list(color = s$stat.line.color, width = s$stat.line.width %or% 1)
    segment <- function(p0, v0, p1, v1) {
      a <- xy(p0, v0)
      b <- xy(p1, v1)
      list(type = "line", xref = xref, yref = yref, x0 = a$x, y0 = a$y, x1 = b$x, y1 = b$y, line = line)
    }
    for (b in brackets[[i]]) {
      shapes <- c(shapes, list(segment(b$x0, b$y, b$x1, b$y)))
      if (s$stat.bracket.style == "capped") {
        shapes <- c(shapes, list(segment(b$x0, b$y - b$cap, b$x0, b$y),
                                 segment(b$x1, b$y - b$cap, b$x1, b$y)))
      }
      at_text <- xy((b$x0 + b$x1) / 2, b$text_y)
      annotations <- c(annotations, list(list(
        text = b$label, x = at_text$x, y = at_text$y, xref = xref, yref = yref, showarrow = FALSE,
        textangle = if (rotate) 90 else 0, font = list(size = 11, color = s$stat.line.color))))
    }

    pad <- s$axis.padding.x %or% NA
    cat_range <- if (is.na(pad)) c(0.5, length(xl) + 0.5) else c(1 - width / 2 - pad, length(xl) + width / 2 + pad)
    category <- list(range = cat_range, labels = xl)
    measure <- list(range = c(fitted_low[i], y_high[i]))
    xaxes[[i]] <- if (rotate) measure else category
    yaxes[[i]] <- if (rotate) category else measure
  }

  titles <- c(x_col, y_col)
  if (rotate) titles <- rev(titles)
  list(
    figure = assemble_figure(s, traces, grid, panels, xaxes, yaxes, s$facet.scale,
                             titles[1], titles[2], shapes, annotations),
    fitted_ymax = ceiling(max(fitted_high) * 100) / 100,
    warnings = warnings)
}

# ---- Line plot --------------------------------------------------------------

adjust_values <- function(v, how) {
  if (!nzchar(how)) return(v)
  if (how == "as.factor") return(as.factor(v))
  if (!is.numeric(v)) return(v)
  suppressWarnings(switch(how, neg_log10 = -log10(v), match.fun(how)(v)))
}

build_line <- function(data, s) {
  x_cols <- s$x.value
  y_cols <- s$y.value
  validate(need(nrow(data) > 0, "No rows match the table filters."),
           need(length(x_cols) > 0 && length(y_cols) > 0, "Choose at least one X and one Y column."))
  warnings <- character(0)
  colours <- condition_colours(s)

  # One shared column type per axis: numeric only if every chosen column is numeric.
  prepare <- function(cols, how) {
    values <- lapply(setNames(cols, cols), function(col) adjust_values(data[[col]], how))
    numeric <- all(vapply(values, is.numeric, TRUE))
    levels <- NULL
    if (!numeric) {
      levels <- unique(unlist(lapply(values, function(v) {
        if (is.factor(v)) levels(droplevels(v)) else as.character(sort(unique(v)))
      })))
      values <- lapply(values, as.character)
    }
    list(values = values, numeric = numeric, levels = levels)
  }
  x <- prepare(x_cols, s$x.adjustment)
  y <- prepare(y_cols, s$y.adjustment)
  aggregate_y <- !x$numeric && y$numeric

  type <- s$error.bar.type
  single <- length(x_cols) == 1 && length(y_cols) == 1
  want_error <- s$error.bar || s$error.ribbon
  can_error <- single && y$numeric && (!x$numeric || type == "columns")
  bounds <- NULL
  if (want_error && can_error && type == "columns") {
    if (nzchar(s$error.lower) && nzchar(s$error.upper)) {
      bounds <- list(adjust_values(data[[s$error.lower]], s$y.adjustment),
                     adjust_values(data[[s$error.upper]], s$y.adjustment))
    } else {
      warnings <- c(warnings, "Choose both a lower and an upper bound column.")
      can_error <- FALSE
    }
  }
  if (want_error && !single) {
    warnings <- c(warnings, "Error bars and ribbons need a single X and a single Y.")
  } else if (want_error && !y$numeric) {
    warnings <- c(warnings, "Error bars and ribbons need a numeric Y.")
  } else if (want_error && x$numeric && type != "columns") {
    warnings <- c(warnings, "This error type needs a categorical X.")
  }
  show_error <- want_error && can_error

  if (s$order.by && !x$numeric && y$numeric) {
    all_x <- unlist(x$values[rep(seq_along(x_cols), each = length(y_cols))], use.names = FALSE)
    all_y <- unlist(rep(y$values, length(x_cols)), use.names = FALSE)
    means <- tapply(all_y[is.finite(all_y)], all_x[is.finite(all_y)], mean)
    x$levels <- x$levels[order(means[x$levels])]
  }

  facet <- s$facet.by
  panels <- if (nzchar(facet)) present_levels(data[[facet]]) else ""
  grid <- facet_grid_layout(length(panels), s$facet.nrow, s$facet.ncol, TRUE,
                            s$subplot.margin.x, s$subplot.margin.y)

  # Summarise each series before drawing so that axis ranges can include the intervals.
  series <- list()
  dropped <- FALSE
  pairs <- expand.grid(y = y_cols, x = x_cols, stringsAsFactors = FALSE)
  for (i in seq_along(panels)) {
    in_panel <- if (nzchar(facet)) data[[facet]] == panels[i] else rep(TRUE, nrow(data))
    for (j in seq_len(nrow(pairs))) {
      for (g in conditions) {
        rows <- which(in_panel & data$condition == g)
        xv <- x$values[[pairs$x[j]]][rows]
        yv <- y$values[[pairs$y[j]]][rows]
        ok <- (if (x$numeric) is.finite(xv) else !is.na(xv)) & (if (y$numeric) is.finite(yv) else !is.na(yv))
        dropped <- dropped || any(!ok)
        rows <- rows[ok]
        xv <- xv[ok]
        yv <- yv[ok]
        if (!length(rows)) next
        if (aggregate_y) {
          keys <- x$levels[x$levels %in% xv]
          groups <- factor(xv, levels = keys)
          by_group <- function(v, f) unname(vapply(split(v, groups), f, 0))
          mean_y <- by_group(yv, mean)
          n <- by_group(yv, length)
          out <- data.frame(x = keys, y = mean_y, n = n)
          if (show_error) {
            if (type == "columns") {
              finite_mean <- function(v) mean(v[is.finite(v)])
              b1 <- by_group(bounds[[1]][rows], finite_mean)
              b2 <- by_group(bounds[[2]][rows], finite_mean)
            } else {
              spread <- by_group(yv, sd)
              if (type != "sd") spread <- spread / sqrt(n)
              if (type == "ci95") {
                spread <- spread * if (s$error.bar.ci.method == "t") {
                  suppressWarnings(qt(0.975, n - 1))
                } else {
                  qnorm(0.975)
                }
              }
              b1 <- mean_y - spread
              b2 <- mean_y + spread
            }
          }
        } else {
          out <- data.frame(x = xv, y = yv, n = 1)
          if (show_error) {
            b1 <- bounds[[1]][rows]
            b2 <- bounds[[2]][rows]
          }
        }
        if (show_error) {
          b1[!is.finite(b1)] <- NA
          b2[!is.finite(b2)] <- NA
          out$lower <- pmin(b1, b2)
          out$upper <- pmax(b1, b2)
        } else {
          out$lower <- out$upper <- rep(NA_real_, nrow(out))
        }
        ordering <- if (s$order.by && x$numeric) {
          order(out$y)
        } else {
          order(if (x$numeric) out$x else match(out$x, x$levels))
        }
        series <- c(series, list(list(panel = i, pair = j, group = g, data = out[ordering, ])))
      }
    }
  }
  validate(need(length(series) > 0, "No finite values to plot with these settings."))
  if (dropped) warnings <- c(warnings, "Non-finite values (for example the log of zero) were omitted.")

  free_x <- s$facet.scales %in% c("free", "free_x")
  free_y <- s$facet.scales %in% c("free", "free_y")
  axis_info <- function(i, info, fields, free, padding, cat_pad, flip) {
    used <- Filter(function(z) !free || z$panel == i, series)
    pad <- padding %or% NA
    if (info$numeric) {
      values <- unlist(lapply(used, function(z) unlist(z$data[fields])))
      values <- values[is.finite(values)]
      lim <- range(values)
      if (is.na(pad)) pad <- if (diff(lim) > 0) 0.05 * diff(lim) else 0.5
      out <- list(range = lim + c(-pad, pad))
    } else {
      seen <- unlist(lapply(used, function(z) as.character(z$data[[fields[1]]])))
      labels <- if (free) info$levels[info$levels %in% seen] else info$levels
      if (is.na(pad)) pad <- cat_pad
      out <- list(range = c(1 - pad, length(labels) + pad), labels = labels)
    }
    if (flip) out$range <- rev(out$range)
    out
  }
  xaxes <- lapply(seq_along(panels), axis_info, info = x, fields = "x", free = free_x,
                  padding = s$axis.padding.x, cat_pad = 0.4, flip = s$flip.x)
  yaxes <- lapply(seq_along(panels), axis_info, info = y, fields = c("y", "lower", "upper"),
                  free = free_y, padding = s$axis.padding.y, cat_pad = 0.4, flip = s$flip.y)

  dash_types <- c("solid", "dot", "dash", "longdash", "dashdot", "longdashdot")
  symbols <- c("circle", "square", "diamond", "triangle-up", "cross", "x")
  traces <- list()
  in_legend <- character(0)
  for (z in series) {
    d <- z$data
    i <- z$panel
    colour <- colours[[z$group]]
    name <- if (nrow(pairs) > 1) sprintf("%s: %s by %s", z$group, pairs$y[z$pair], pairs$x[z$pair]) else z$group
    px <- if (x$numeric) d$x else match(d$x, xaxes[[i]]$labels)
    py <- if (y$numeric) d$y else match(d$y, yaxes[[i]]$labels)
    where <- list(xaxis = axis_name("x", i), yaxis = axis_name("y", i), legendgroup = name, name = name)

    if (show_error && s$error.ribbon) {
      complete <- !is.na(d$lower) & !is.na(d$upper)
      run <- cumsum(!complete)
      for (part in split(which(complete), run[complete])) {
        if (length(part) < 2) next
        edge <- function(value, extra) {
          c(list(type = "scatter", mode = "lines", x = I(px[part]), y = I(value[part]),
                 line = list(width = 0, color = colour), showlegend = FALSE, hoverinfo = "x+y+name"),
            extra, where)
        }
        traces <- c(traces, list(
          edge(d$lower, list()),
          edge(d$upper, list(fill = "tonexty",
                             fillcolor = rgba(colour, min(max(s$error.ribbon.opacity %or% 0.25, 0), 1))))))
      }
    }

    mode <- if (nrow(d) == 1 && s$plot.mode == "lines") "lines+markers" else s$plot.mode
    dash <- if (z$pair == 1) s$line.type else dash_types[(match(s$line.type, dash_types) + z$pair - 2) %% 6 + 1]
    hover <- paste0(pairs$x[z$pair], ": ", d$x, "<br>", if (aggregate_y) "mean " else "",
                    pairs$y[z$pair], ": ", if (y$numeric) signif(d$y, 4) else d$y,
                    if (aggregate_y) paste0("<br>n = ", d$n) else "")
    if (show_error && s$error.bar) {
      hover <- paste0(hover, ifelse(is.na(d$lower), "",
                                    sprintf("<br>interval: %.4g to %.4g", d$lower, d$upper)))
    }
    trace <- c(list(type = "scatter", mode = mode, x = I(px), y = I(py),
                    showlegend = !name %in% in_legend, text = I(hover), hoverinfo = "text+name",
                    line = list(color = colour, width = 2, dash = dash),
                    marker = list(color = colour, size = 8, symbol = symbols[(z$pair - 1) %% 6 + 1])),
               where)
    if (show_error && s$error.bar) {
      side <- function(v) ifelse(!is.na(v) & v > 0, v, NA_real_)
      trace$error_y <- list(type = "data", symmetric = FALSE,
                            array = I(side(d$upper - d$y)), arrayminus = I(side(d$y - d$lower)),
                            color = s$error.bar.colour, thickness = s$error.bar.width %or% 1, width = 4)
    }
    traces <- c(traces, list(trace))
    in_legend <- union(in_legend, name)
  }

  label <- function(cols, how) {
    text <- paste(cols, collapse = ", ")
    if (nzchar(how) && how != "as.factor") sprintf("%s(%s)", how, text) else text
  }
  xtitle <- label(x_cols, s$x.adjustment)
  ytitle <- paste0(if (aggregate_y) "mean " else "", label(y_cols, s$y.adjustment))
  main <- sprintf("%s by %s", if (aggregate_y) paste("Mean", label(y_cols, s$y.adjustment)) else ytitle, xtitle)
  list(
    figure = assemble_figure(s, traces, grid, if (nzchar(facet)) panels, xaxes, yaxes,
                             s$facet.scales, xtitle, ytitle, main_title = main),
    warnings = warnings)
}

# ---- UI ---------------------------------------------------------------------

box_defaults <- defaults_of(box_spec)
box_defaults$x.order <- levels(dat[[box_defaults$x.data]])
line_defaults <- defaults_of(line_spec)
facet_default <- "gene"
ymax_default <- build_box(dat, box_defaults, facet_default)$fitted_ymax
box_spec$Adjustments <- lapply(box_spec$Adjustments, function(k) {
  if (k$id == "y.max") k$start <- ymax_default
  k
})

control_ui <- function(prefix, k) {
  id <- paste0(prefix, "-", k$id)
  switch(k$type,
    select = selectInput(id, k$label, k$choices, k$start, selectize = FALSE),
    multi = selectizeInput(id, k$label, k$choices, k$start, multiple = TRUE,
                           options = list(placeholder = "(none)", plugins = list("remove_button"))),
    check = checkboxInput(id, k$label, k$start),
    number = numericInput(id, k$label, k$start, step = "any"),
    text = textInput(id, k$label, k$start),
    colour = colourInput(id, k$label, k$start),
    order = uiOutput(paste0(prefix, "_order_ui")))
}

control_panel <- function(prefix, spec) {
  tabs <- lapply(names(spec), function(tab) {
    tabPanel(tab, div(class = "controls", lapply(spec[[tab]], control_ui, prefix = prefix)))
  })
  wellPanel(
    do.call(tabsetPanel, c(tabs, id = paste0(prefix, "_tabs"))),
    hr(),
    checkboxInput(paste0(prefix, "-auto.update"), "Auto Update", TRUE),
    actionButton(paste0(prefix, "-update"), "Update", class = "btn-primary"),
    actionButton(paste0(prefix, "-reset"), "Reset"))
}

ui <- fluidPage(
  tags$head(tags$style(HTML(
    ".controls { max-height: 520px; overflow-y: auto; overflow-x: hidden; padding: 10px 4px 0 0; }
     .nav-tabs > li > a { padding: 6px 8px; }"))),
  titlePanel("RNA-seq expression explorer"),
  selectInput("facet_col", "Facet box plot by", c("gene", "replicate"), facet_default),
  h3("Box plot"),
  fluidRow(
    column(4, control_panel("box", box_spec)),
    column(8, plotlyOutput("box-plot", height = "750px"),
           downloadButton("download_box_data", "Download box plot data (CSV)"))),
  h3("Line plot"),
  fluidRow(
    column(4, control_panel("line", line_spec)),
    column(8, plotlyOutput("line-plot", height = "600px"))),
  h3("Data"),
  p("Filters and search apply to both plots."),
  DTOutput("table")
)

# ---- Server -----------------------------------------------------------------

server <- function(input, output, session) {
  output$table <- renderDT(datatable(dat, filter = "top", rownames = FALSE,
                                     options = list(pageLength = 10)))

  rows <- reactiveVal(seq_len(nrow(dat)))
  observeEvent(input$table_rows_all, {
    ids <- sort(as.integer(input$table_rows_all))
    # The table also reports no rows while loading, so an empty result needs an active filter.
    filtering <- any(nzchar(c(input$table_search, input$table_search_columns)))
    rows(if (length(ids) || filtering) ids else seq_len(nrow(dat)))
  }, ignoreNULL = FALSE, ignoreInit = TRUE)
  filtered <- reactive(dat[rows(), , drop = FALSE])

  # The y maximum follows the data until the user types a value of their own.
  manual_ymax <- reactiveVal(NA_real_)
  fitted_ymax <- ymax_default
  pending_ymax <- numeric(0)  # fitted values sent to the browser and not yet echoed back
  show_ymax <- function(value) {
    latest <- if (length(pending_ymax)) tail(pending_ymax, 1) else isolate(input[["box-y.max"]])
    if (isTRUE(all.equal(latest, value))) return()
    pending_ymax <<- c(pending_ymax, value)
    updateNumericInput(session, "box-y.max", value = value)
  }
  observeEvent(input[["box-y.max"]], {
    value <- as.numeric(input[["box-y.max"]])
    echo <- which(vapply(pending_ymax, function(p) isTRUE(all.equal(p, value)), TRUE))
    if (length(echo)) {
      pending_ymax <<- pending_ymax[-seq_len(echo[1])]
    } else {
      manual_ymax(value)
    }
  }, ignoreInit = TRUE)

  read_controls <- function(prefix, spec) {
    controls <- flatten_spec(spec)
    values <- lapply(controls, function(k) {
      v <- input[[paste0(prefix, "-", k$id)]]
      switch(k$type,
             multi = as.character(unlist(v)),
             number = if (is.null(v)) NA_real_ else as.numeric(v),
             order = as.character(unlist(v)),
             v %||% k$start)
    })
    setNames(values, vapply(controls, `[[`, "", "id"))
  }

  read_box <- function() {
    s <- read_controls("box", box_spec)
    s$x.order <- box_x_order(dat, s$x.data, s$x.order)
    s$y.max <- manual_ymax()
    s
  }
  read_line <- function() read_controls("line", line_spec)

  # Holds the control values a plot is drawn with; it changes only when they differ.
  plot_settings <- function(prefix, read) {
    settings <- reactiveVal(NULL)
    latest <- debounce(reactive(list(auto = input[[paste0(prefix, "-auto.update")]], values = read())), 300)
    observe({
      if (isTRUE(latest()$auto)) settings(latest()$values)
    })
    observeEvent(input[[paste0(prefix, "-update")]], settings(read()))
    settings
  }
  box_settings <- plot_settings("box", read_box)
  line_settings <- plot_settings("line", read_line)

  order_reset <- reactiveVal(0)
  output$box_order_ui <- renderUI({
    order_reset()
    lv <- levels(dat[[input[["box-x.data"]]]])
    if (length(lv) <= 20) rank_list(text = "X Order", labels = lv, input_id = "box-x.order")
  })
  outputOptions(output, "box_order_ui", suspendWhenHidden = FALSE)

  reset_controls <- function(prefix, spec) {
    for (k in flatten_spec(spec)) {
      id <- paste0(prefix, "-", k$id)
      if (id == "box-y.max") next
      switch(k$type,
             select = updateSelectInput(session, id, selected = k$start),
             multi = updateSelectizeInput(session, id, selected = k$start),
             check = updateCheckboxInput(session, id, value = k$start),
             number = updateNumericInput(session, id, value = k$start),
             text = updateTextInput(session, id, value = k$start),
             colour = updateColourInput(session, id, value = k$start),
             order = order_reset(isolate(order_reset()) + 1))
    }
    updateCheckboxInput(session, paste0(prefix, "-auto.update"), value = TRUE)
  }
  observeEvent(input[["box-reset"]], {
    reset_controls("box", box_spec)
    manual_ymax(NA_real_)
    show_ymax(fitted_ymax)
  })
  observeEvent(input[["line-reset"]], reset_controls("line", line_spec))

  notify <- function(warnings, id) {
    if (length(warnings)) {
      showNotification(paste(warnings, collapse = " "), type = "warning", id = id)
    } else {
      removeNotification(id)
    }
  }

  output[["box-plot"]] <- renderPlotly({
    s <- req(box_settings())
    result <- build_box(filtered(), s, input$facet_col)
    notify(result$warnings, "box_warnings")
    fitted_ymax <<- result$fitted_ymax
    # A blank box stays blank, so that it can be cleared and retyped.
    if (is.na(isolate(manual_ymax())) && is.finite(isolate(input[["box-y.max"]]) %or% NA)) {
      show_ymax(fitted_ymax)
    }
    result$figure
  })

  output[["line-plot"]] <- renderPlotly({
    result <- build_line(filtered(), req(line_settings()))
    notify(result$warnings, "line_warnings")
    result$figure
  })

  output$download_box_data <- downloadHandler(
    filename = "box_plot_data.csv",
    content = function(file) write.csv(filtered(), file, row.names = FALSE))
}

shinyApp(ui, server)
