# Hide the grid cells wrapping module inputs

Toggles the visibility of the `.vizmodules-input-cell` that wraps a
given input (as laid out by
[`organize_inputs()`](https://j-andrews7.github.io/VizModules/dev/reference/organize_inputs.md)).
Hiding the cell rather than just the input itself lets the surrounding
inputs reflow so the panel stays compact instead of leaving an empty
gap, as a plain
[`shinyjs::hide()`](https://rdrr.io/pkg/shinyjs/man/visibilityFuncs.html)
on the input would.

## Usage

``` r
hide_input(session, ids)
```

## Arguments

- session:

  The module `session` object (provides `session$ns`).

- ids:

  Character vector of un-namespaced input IDs to toggle. The ids of
  inputs since split in two toggle both (`axis.tickfont.size` and
  `axis.tickfont.color`, now one per axis).

## Value

Invisibly `NULL`, called for the side effect of running client-side JS.

## See also

[`show_input()`](https://j-andrews7.github.io/VizModules/dev/reference/show_input.md),
[`toggle_input_cell()`](https://j-andrews7.github.io/VizModules/dev/reference/toggle_input_cell.md),
[`organize_inputs()`](https://j-andrews7.github.io/VizModules/dev/reference/organize_inputs.md)

## Author

Jared Andrews

## Examples

``` r
if (FALSE) { # \dontrun{
# Call inside a module server:
hide_input(session, c("size", "opacity"))
} # }
```
