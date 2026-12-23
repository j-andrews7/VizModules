# Rscript figure.R, from this directory
# Draws results/runs.csv as man/figures/vizmodules-benchmark.png: the mean of each measure per condition, with every run
library(ggplot2)

runs <- read.csv("results/runs.csv")
runs$tokens <- runs$tokens / 1e6
measures <- c(
    cost_usd = "Cost (USD)", tokens = "Tokens (millions)",
    model_seconds = "Model time (s)", lines_of_code = "Lines of code"
)
d <- do.call(rbind, lapply(names(measures), function(m) {
    data.frame(runs[c("task", "arm")], measure = measures[[m]], value = runs[[m]])
}))
d$measure <- factor(d$measure, measures)
d$arm <- factor(
    d$arm, c("scratch", "control", "skill"),
    c("Without VizModules", "With VizModules", "With VizModules and skill")
)
# Bars side by side around each task's tick: three for the app, two for the wrapper
d$x <- ifelse(d$task == "app", 1 + (as.integer(d$arm) - 2) * 0.31, 2 + (as.integer(d$arm) - 2.5) * 0.31)
means <- aggregate(value ~ x + arm + measure, d, mean)
decimals <- ifelse(means$measure %in% measures[c("cost_usd", "tokens")], 2, 0)
means$label <- sprintf("%.*f", as.integer(decimals), means$value)

p <- ggplot(means, aes(x, value, fill = arm)) +
    geom_col(width = 0.29) +
    geom_point(
        data = d, shape = 21, size = 1.5, stroke = 0.4, fill = "#191919", colour = "white",
        position = position_jitter(width = 0.05, height = 0, seed = 1), show.legend = FALSE
    ) +
    geom_text(aes(y = 0, label = label), vjust = 1.6, size = 2.6, colour = "#191919") +
    coord_cartesian(clip = "off") + # the means sit just below the axis
    facet_wrap(~measure, nrow = 1, scales = "free_y") +
    scale_x_continuous(breaks = 1:2, labels = c("Linked-plot\napp", "Volcano\nwrapper"), limits = c(0.5, 2.36), expand = c(0, 0)) +
    scale_y_continuous(expand = expansion(c(0, 0.05)), limits = c(0, NA)) +
    scale_fill_manual(values = c("#8a8a8a", "#84b9f3", "#1757ac"), name = NULL) +
    labs(x = NULL, y = NULL) +
    theme_minimal(base_size = 10, base_family = "Arial") +
    theme(
        plot.background = element_rect(fill = "white", colour = NA),
        panel.grid.major.x = element_blank(), panel.grid.minor = element_blank(),
        panel.grid.major.y = element_line(colour = "#e6e6e6", linewidth = 0.3),
        axis.line.x = element_line(colour = "#5c5c5c", linewidth = 0.3),
        axis.text = element_text(colour = "#5c5c5c"), axis.text.x.bottom = element_text(colour = "#191919", margin = margin(t = 15)),
        strip.text = element_text(face = "bold", hjust = 0, size = 10, colour = "#191919"),
        legend.position = "top", legend.justification = "left", legend.text = element_text(size = 10, margin = margin(l = 4, r = 10)),
        legend.margin = margin(0, 0, 0, 0), legend.box.spacing = unit(6, "pt"),
        legend.key.size = unit(10, "pt"), panel.spacing.x = unit(14, "pt")
    )
ggsave("../../man/figures/vizmodules-benchmark.png", p, width = 7.5, height = 3, dpi = 300, device = ragg::agg_png)
