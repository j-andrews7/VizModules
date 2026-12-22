# Adding CSS

A stylesheet applies to the whole page of any app that uses the module. Start every selector with a class
this package created: `.multi-color-picker`, `.mc-`, `.mdi-`, `.vizmodules-`, `.viz-`, or `.pb-`.

```css
.well .btn { padding: 4px 10px; }            /* wrong: every sidebarPanel() on the page */
.pb-app .well .btn { padding: 4px 10px; }    /* right */
```

- Look at the leftmost class. `.selectize-dropdown`, `.option`, `.well`, `.nav-tabs`, `.form-group`,
  `.control-label`, and `.btn` belong to other libraries.
- A dropdown attached to `<body>` is outside your element, so give it its own class, such as selectize's
  `dropdownClass: "selectize-dropdown mc-palette-dropdown"`.
- Check in the browser that the class you target is on the element.
- Put layout in the stylesheet, not in `style` attributes. Pass values that vary as CSS custom properties:
  `style = "--viz-input-columns: 2;"`.
- Use `gap`, not negative margins. Set `min-width: 0` on flex children, and let rows wrap.
- Save the file in `inst/src/`, and attach it to the element with an `htmlDependency()` and
  `htmltools::attachDependencies(ui, dep, append = TRUE)`.

`tests/testthat/test-ui_utils.R` checks every selector, including those in `tags$style()`. Add a new prefix to
its list.
