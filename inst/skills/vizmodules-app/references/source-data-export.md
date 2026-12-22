# Downloading plot data

Every module has a **Source Download** button that saves the plot as HTML, SVG, and PNG, with CSVs of the
plotted data, the statistics, and the inputs. Add your own button only to rename the file, move the
button, or combine plots.

## From a module

Each module's server returns what the download needs:

```r
# UI. The class and attribute are needed for the images. The attribute is the module's id and a dash.
downloadButton("dl", "Download", class = "viz-source-download", `data-viz-source-ns` = "b-")

# Server
src <- plotthis_BoxPlotServer("b", data = reactive(example_rnaseq))
output$dl <- create_source_download_handler(src, filename_base = "box", output_id = "dl")
```

Without the class and attribute, the file has everything but the images.

For several plots in one file, pass a reactive that returns a named list:

```r
output$dl <- create_source_download_handler(reactive(list(box = src_box(), bar = src_bar())), "figure")
```

## From your own plotly figure

```r
output$dl <- create_source_download_handler(
    reactive(collect_source_data(
        plot_reactive   = plot_reactive,                          # the reactive, not its value
        stats_reactive  = stats_reactive,                         # optional
        inputs_reactive = reactive(reactiveValuesToList(input))   # optional
    )),
    filename_base = "my_plot"
)
```

The data is read from the plotly object, so it matches what is drawn. There are no images unless the plot
is in a module whose button has the markup above.

## Notes

- The HTML file needs pandoc. Without it, that file is skipped with a warning.
- For output that is not plotly, add `vector_svg` and `raster_png` functions of `(width, height, res)` to the
  list. `draw_to_svg()` and `draw_to_png()` create them.
