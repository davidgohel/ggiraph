#' @include utils.R
NULL

#' @title Create interactive sf objects
#'
#' @description
#' These geometries are based on [ggplot2::geom_sf()], [ggplot2::geom_sf_label()]
#' and [ggplot2::geom_sf_text()]. See the documentation for those functions for
#' more details.
#'
#' @param ... arguments passed to base function,
#' plus any of the [interactive_parameters].
#' @inheritSection interactive_parameters Details for interactive geom functions
#' @examples
#' # add interactive sf objects to a ggplot -------
#' @example examples/geom_sf_interactive.R
#' @seealso [girafe()]
#' @export
geom_sf_interactive <- function(...) {
  layer_interactive(geom_sf, ...)
}

#' @rdname ggiraph-ggproto
#' @format NULL
#' @usage NULL
#' @export
GeomInteractiveSf <- ggproto(
  "GeomInteractiveSf",
  GeomSf,
  default_aes = add_default_interactive_aes(GeomSf),
  parameters = interactive_geom_parameters,
  draw_key = interactive_geom_draw_key,
  draw_panel = function(
    data,
    panel_params,
    coord,
    legend = NULL,
    lineend = "butt",
    linejoin = "round",
    linemitre = 10,
    arrow = NULL,
    arrow.fill = NULL,
    na.rm = TRUE,
    .ipar = IPAR_NAMES
  ) {
    # 'sf' draws the arrows only when all the geometries of the layer are
    # lines: on a layer mixing other types, it draws each geometry alone
    # and ignores them. The rows are drawn one by one below, so the
    # arrows are dropped here, to draw what 'ggplot2' draws.
    types <- as.character(sf::st_geometry_type(data$geometry))
    if (!all(types %in% c("LINESTRING", "MULTILINESTRING"))) {
      arrow <- NULL
    }
    # call original draw_panel for each data row/geometry
    # this way multi geometries are handled too
    grobs <- lapply(seq_len(nrow(data)), function(i) {
      row <- data[i, , drop = FALSE]
      gr <- GeomSf$draw_panel(
        row,
        panel_params,
        coord,
        legend = legend,
        lineend = lineend,
        linejoin = linejoin,
        linemitre = linemitre,
        arrow = arrow,
        arrow.fill = arrow.fill,
        na.rm = na.rm
      )
      if (inherits(gr, "gList")) {
        # a geometry collection is drawn as a gList
        for (j in seq_along(gr)) {
          gr[[j]] <- add_interactive_attrs(gr[[j]], row, ipar = .ipar)
        }
        gr
      } else {
        add_interactive_attrs(gr, row, ipar = .ipar)
      }
    })
    # gList() flattens the gLists of the geometry collections, as in ggplot2
    inject(gList(!!!grobs))
  }
)

#' @export
#' @rdname geom_sf_interactive
geom_sf_label_interactive <- function(...) {
  layer_interactive(geom_sf_label, ..., interactive_geom = GeomInteractiveLabel)
}

#' @export
#' @rdname geom_sf_interactive
geom_sf_text_interactive <- function(...) {
  layer_interactive(geom_sf_text, ..., interactive_geom = GeomInteractiveText)
}
