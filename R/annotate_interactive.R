#' @include utils.R
NULL

#' @title Create interactive annotations
#'
#' @description
#' The layer is based on [ggplot2::annotate()].
#' See the documentation for that function for more details.
#'
#' @param ... arguments passed to base function,
#' plus any of the [interactive_parameters].
#' @inheritSection interactive_parameters Details for annotate_*_interactive functions
#' @examples
#' # add interactive annotation to a ggplot -------
#' @example examples/annotate_interactive.R
#' @seealso [girafe()], [interactive_parameters], [annotation_raster_interactive()]
#' @export
annotate_interactive <- function(...) {
  layer_interactive(annotate, ...)
}
