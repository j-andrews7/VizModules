# Final check

## Files
- [ ] UI, server, app, and test files, with all placeholders and `[T]` comments removed
- [ ] Entry in `.module_showcase()`, and a glyph in `inst/src/moduleGalleryGlyphs.svg`
- [ ] Functions in `_pkgdown.yml`, and the module in `NEWS.md`

## UI
- [ ] Every argument of the plotting function has a control or a documented reason for not having one
- [ ] Three sections on the `*InputsUI()` help page
- [ ] Group selectors use `discrete_choices()`, and facet selectors use `facet_check()`
- [ ] A categorical x-axis has an `x.order` input
- [ ] Tooltips on anything unclear

## Server
- [ ] Every input in the drawing function is read as `isolate_fn(input$key)`, and other reactives are in `extra`
- [ ] No notifications or `reactiveVal()` updates in the drawing function
- [ ] Updates to the module's own inputs do not draw the plot twice
- [ ] Text inputs are debounced
- [ ] No `eval(parse())` or `eval(str2expression())`
- [ ] Reset restores every input
- [ ] The server returns its source data reactive

## Output that is not plotly
- [ ] `vector_svg` and `raster_png` functions of `(width, height, res)` on the returned list, and `vector_svg` as
  an attribute of the reactive. See `ComplexHeatmap_HeatmapServer()`

## Tests
- [ ] The plotting function, if new, including invalid input
- [ ] The server, through `generate_<OUTPUTID>()`
- [ ] Anything drawn over the plot, with the checks in `tests/testthat/helper-overlays.R`
- [ ] Two copies in one app are independent
- [ ] `devtools::document()`, `devtools::test()`, and `devtools::check()` pass
