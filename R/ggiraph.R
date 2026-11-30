# Defunct, use girafe(). Documented by the alias `ggiraph` of the
# package help page, so that ?ggiraph opens the package help.
#' @export
ggiraph <- function(...) {
  .Defunct(new = "girafe")
}


#' @title Create a ggiraph output element
#' @description Render a ggiraph within an application page.
#'
#' This function is now defunct, users should
#' now use function [girafeOutput()].
#' @param ... unused
#' @export
#' @keywords internal
ggiraphOutput <- function(...) {
  .Defunct(new = "girafeOutput")
}

#' @title Reactive version of ggiraph object
#'
#' @description Makes a reactive version of a ggiraph object for use in Shiny.
#'
#' This function is now defunct, users should
#' now use function [renderGirafe()].
#' @param ... unused
#' @export
#' @keywords internal
renderggiraph <- function(...) {
  .Defunct(new = "renderGirafe")
}
