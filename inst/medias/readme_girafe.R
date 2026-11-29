# Builds man/figures/image_girafe.svg, the first image of the README: a
# real girafe() output frozen while the mouse is over a Gentoo penguin.
# The hover styles given to girafe() below are applied to the svg
# attributes, the tooltip and the toolbar are drawn as the browser shows
# them. Run from the package root with the development version of
# ggiraph installed.
library(ggplot2)
library(ggiraph)
library(patchwork)
library(xml2)

out_file <- "man/figures/image_girafe.svg"

# data -----
peng <- subset(datasets::penguins, !is.na(bill_len) & !is.na(bill_dep))
species_tooltip <- vapply(levels(peng$species), function(sp) {
  d <- peng[peng$species == sp, ]
  sprintf(
    "%s\n%d penguins\nmean body mass: %s g",
    sp, nrow(d), format(round(mean(d$body_mass, na.rm = TRUE)), big.mark = ",")
  )
}, "")
peng$tooltip <- species_tooltip[as.character(peng$species)]

# graphic -----
species_colors <- c(Adelie = "#FF8C00", Chinstrap = "#A034F0", Gentoo = "#159090")

gg_points <- ggplot(peng, aes(x = bill_len, y = bill_dep, fill = species)) +
  geom_point_interactive(
    aes(data_id = species, tooltip = tooltip),
    shape = 21, colour = "white", size = 2.6, stroke = 0.3,
    show.legend = FALSE
  ) +
  labs(x = "Bill length (mm)", y = "Bill depth (mm)")

gg_bars <- ggplot(peng, aes(x = island, fill = species)) +
  geom_bar_interactive(
    aes(data_id = species, tooltip = tooltip),
    colour = "white", linewidth = 0.3, width = 0.7
  ) +
  labs(x = NULL, y = "Number of penguins")

gg <- (gg_points + gg_bars) +
  plot_layout(guides = "collect", widths = c(1.35, 1)) &
  scale_fill_manual(values = species_colors, name = NULL) &
  theme_minimal(base_size = 12) &
  theme(legend.position = "bottom")

hover_css <- c(stroke = "#222222", `stroke-width` = "1.2")
hover_inv_opacity <- "0.2"

width <- 860
height <- 400
girafe_obj <- girafe(
  ggobj = gg,
  width_svg = width / 72,
  height_svg = height / 72,
  options = list(
    opts_hover(css = "stroke:#222222;stroke-width:1.2px;"),
    opts_hover_inv(css = paste0("opacity:", hover_inv_opacity, ";"))
  )
)
doc <- read_xml(girafe_obj$x$html)
ns <- xml_ns(doc)

# hover state -----
hovered_id <- "Gentoo"
elements <- xml_find_all(doc, ".//*[@data-id]", ns)
is_hovered <- xml_attr(elements, "data-id") == hovered_id
for (name in names(hover_css)) {
  xml_attr(elements[is_hovered], name) <- hover_css[[name]]
}
xml_attr(elements[!is_hovered], "opacity") <- hover_inv_opacity

# the point under the mouse
circles <- xml_find_all(doc, ".//d1:circle[@data-id]", ns)
gentoo <- circles[xml_attr(circles, "data-id") == hovered_id]
gx <- as.numeric(xml_attr(gentoo, "cx"))
gy <- as.numeric(xml_attr(gentoo, "cy"))
target <- which.min((gx - stats::median(gx))^2 + (gy - stats::median(gy))^2)
mouse_x <- gx[target]
mouse_y <- gy[target]

# tooltip, ggiraph defaults: black, white text, 5px padding, opacity 0.9,
# offset of 10px from the mouse
sans <- "Liberation Sans, Arial, Helvetica, sans-serif"
tooltip_lines <- strsplit(species_tooltip[[hovered_id]], "\n", fixed = TRUE)[[1]]
font_size <- 13
line_height <- 17
tooltip_w <- max(gdtools::strings_sizes(
  tooltip_lines,
  fontsize = font_size, fontname = "Liberation Sans"
)$width) * 72 + 10
tooltip_h <- length(tooltip_lines) * line_height + 8
tooltip_x <- mouse_x + 10
tooltip_y <- mouse_y + 14
tooltip_svg <- paste0(
  "<g>",
  sprintf(
    "<rect x='%.1f' y='%.1f' width='%.1f' height='%.1f' rx='2' fill='#000000' fill-opacity='0.9'/>",
    tooltip_x, tooltip_y, tooltip_w, tooltip_h
  ),
  paste(sprintf(
    "<text x='%.1f' y='%.1f' font-family='%s' font-size='%s' fill='#FFFFFF'>%s</text>",
    tooltip_x + 5, tooltip_y + 4 + seq_along(tooltip_lines) * line_height - 4,
    sans, font_size, tooltip_lines
  ), collapse = ""),
  "</g>"
)

# mouse pointer, its tip on the hovered point
cursor_svg <- sprintf(
  paste0(
    "<path transform='translate(%.1f,%.1f)' ",
    "d='M0,0 L0,17 L4.2,13 L7.2,19.8 L10,18.6 L7,12 L12.6,12 Z' ",
    "fill='#FFFFFF' stroke='#000000' stroke-width='1.1' stroke-linejoin='round'/>"
  ),
  mouse_x, mouse_y
)

# toolbar shown while the mouse is over the graphic: png download and
# full screen, icons read from the JavaScript sources
read_icon <- function(file) {
  src <- paste(readLines(file.path("srcjs/modules", file), warn = FALSE), collapse = "\n")
  svg <- regmatches(src, regexpr("<svg[^\"]*</svg>", src))
  sub("<svg ", "<svg width='20' height='20' ", svg)
}
icons <- c(read_icon("png.js"), read_icon("fullscreen.js"))
toolbar_svg <- paste0(
  sprintf("<g fill='#006699' stroke='#006699' transform='translate(%d,4)'>", width - 52),
  sprintf("<g>%s</g>", icons[1]),
  sprintf("<g transform='translate(24,0)'>%s</g>", icons[2]),
  "</g>"
)

# assemble -----
svg <- as.character(xml_root(doc))
svg <- sub("^<\\?xml[^>]*>\\s*", "", svg)
svg <- gsub(
  "font-family='Liberation Sans'",
  sprintf("font-family='%s'", sans),
  svg, fixed = TRUE
)
svg <- sub(
  "<svg ",
  sprintf("<svg width='%d' height='%d' ", width, height),
  svg
)
svg <- sub(
  "(<svg[^>]*>)",
  paste0(
    "\\1<title>A scatter plot and a bar chart of penguins made interactive ",
    "with ggiraph: the mouse is over a Gentoo penguin, the Gentoo points ",
    "and bars of both plots are highlighted, the others fade, and a ",
    "tooltip summarises the species.</title>"
  ),
  svg
)
svg <- sub(
  "</svg>\\s*$",
  paste0(tooltip_svg, cursor_svg, toolbar_svg, "</svg>"),
  svg
)
writeLines(svg, out_file)
