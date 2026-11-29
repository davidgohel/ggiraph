# Builds man/figures/shiny_selection.svg, the README diagram of the
# selection mechanism with Shiny. The graphic is a real girafe() output;
# the selection, drawn by the browser in an app, is applied here to the
# svg attributes. Run from the package root with the development version
# of ggiraph installed.
library(ggplot2)
library(ggiraph)
library(xml2)

out_file <- "man/figures/shiny_selection.svg"

# data -----
peng <- subset(datasets::penguins, !is.na(bill_len) & !is.na(bill_dep))
peng$id <- paste(peng$species, rownames(peng))

# the points around which the user draws the lasso
lasso_seed <- subset(peng, species == "Chinstrap" & bill_len >= 53 & bill_dep >= 19.8)

# graphic -----
species_colors <- c(Adelie = "#FF8C00", Chinstrap = "#A034F0", Gentoo = "#159090")

gg <- ggplot(peng, aes(x = bill_len, y = bill_dep, colour = species)) +
  geom_point_interactive(aes(data_id = id, tooltip = id), size = 2) +
  scale_colour_manual(values = species_colors) +
  labs(x = "Bill length (mm)", y = "Bill depth (mm)", colour = NULL) +
  theme_minimal(base_size = 12) +
  theme(legend.position = "bottom")

plot_w <- 410
plot_h <- 390
girafe_obj <- girafe(
  ggobj = gg,
  width_svg = plot_w / 72,
  height_svg = plot_h / 72
)
plot_doc <- read_xml(girafe_obj$x$html)
ns <- xml_ns(plot_doc)
circles <- xml_find_all(plot_doc, ".//d1:circle[@data-id]", ns)
circle_ids <- xml_attr(circles, "data-id")
is_seed <- circle_ids %in% lasso_seed$id

# the lasso: a smooth loop around the selected points, in svg coordinates
cx <- as.numeric(xml_attr(circles, "cx"))
cy <- as.numeric(xml_attr(circles, "cy"))
sx <- cx[is_seed]
sy <- cy[is_seed]
# a hand-drawn ellipse: slightly irregular, starting at the upper left
center <- c(mean(sx), mean(sy))
rx <- max(abs(sx - center[1])) + 16
ry <- max(abs(sy - center[2])) + 14
theta <- seq(-2.4, -2.4 + 2 * pi, length.out = 72)
wobble <- 1 + 0.05 * sin(2 * theta + 1) + 0.03 * cos(3 * theta)
loop <- data.frame(
  x = center[1] + rx * cos(theta) * wobble,
  y = center[2] + ry * sin(theta) * wobble
)

point_in_polygon <- function(px, py, poly) {
  inside <- logical(length(px))
  j <- nrow(poly)
  for (i in seq_len(nrow(poly))) {
    xi <- poly$x[i]; yi <- poly$y[i]; xj <- poly$x[j]; yj <- poly$y[j]
    crosses <- ((yi > py) != (yj > py)) &
      (px < (xj - xi) * (py - yi) / (yj - yi) + xi)
    inside <- xor(inside, crosses)
    j <- i
  }
  inside
}
is_selected <- point_in_polygon(cx, cy, loop)
selected <- peng[match(circle_ids[is_selected], peng$id), ]

# selection style: selected points outlined, the others faded
set_attrs <- function(nodes, values) {
  for (name in names(values)) xml_attr(nodes, name) <- values[[name]]
}
set_attrs(circles[is_selected], c(stroke = "#111111", `stroke-width` = "1.6", r = "4.2"))
set_attrs(circles[!is_selected], c(`fill-opacity` = "0.25", `stroke-opacity` = "0.25"))


# as drawn by ggiraph: the path of the mouse, then a dashed segment that
# closes the loop back to its origin
drawn <- loop[1:(nrow(loop) - 7), ]
path_d <- function(d) paste0("M", paste(sprintf("%.1f,%.1f", d$x, d$y), collapse = " L"))
lasso_svg <- paste0(
  "<g class='lasso'>",
  "<path d='", path_d(drawn), "' fill='#505050' fill-opacity='0.08' stroke='#505050' stroke-width='1.2'/>",
  sprintf("<path d='M%.1f,%.1f L%.1f,%.1f' fill='none' stroke='#505050' stroke-width='1.2' stroke-dasharray='4,4'/>",
    drawn$x[nrow(drawn)], drawn$y[nrow(drawn)], loop$x[1], loop$y[1]),
  sprintf("<circle cx='%.1f' cy='%.1f' r='4' fill='#333333' fill-opacity='0.5'/>", loop$x[1], loop$y[1]),
  "</g>"
)

plot_svg <- as.character(xml_root(plot_doc))
plot_svg <- sub("^<\\?xml[^>]*>\\s*", "", plot_svg)
plot_svg <- gsub(
  "font-family='Liberation Sans'",
  "font-family='Liberation Sans, Arial, Helvetica, sans-serif'",
  plot_svg, fixed = TRUE
)
# nest the graphic and draw the lasso over it, as ggiraph does
plot_svg <- sub(
  "<svg ",
  sprintf("<svg x='%d' y='%d' width='%d' height='%d' ", 34, 108, plot_w, plot_h),
  plot_svg
)
plot_svg <- sub(
  "</svg>\\s*$",
  paste0(lasso_svg, "</svg>"),
  plot_svg
)

# diagram -----
esc <- function(x) {
  x <- gsub("&", "&amp;", x, fixed = TRUE)
  x <- gsub("<", "&lt;", x, fixed = TRUE)
  gsub(">", "&gt;", x, fixed = TRUE)
}
sans <- "Liberation Sans, Arial, Helvetica, sans-serif"
mono <- "Liberation Mono, Menlo, Consolas, monospace"
ink <- "#1F2933"
muted <- "#5B6672"
to_server <- "#0B6E99"
to_browser <- "#B45309"

text <- function(x, y, label, size = 13, weight = "normal", color = ink,
                 family = sans, anchor = "start") {
  sprintf(
    "<text x='%s' y='%s' font-family='%s' font-size='%s' font-weight='%s' fill='%s' text-anchor='%s'>%s</text>",
    x, y, family, size, weight, color, anchor, label
  )
}
code_lines <- function(x, y, lines, size = 12.5, lh = 18, color = ink) {
  paste(vapply(seq_along(lines), function(i) {
    sprintf(
      "<text x='%s' y='%s' font-family='%s' font-size='%s' fill='%s' xml:space='preserve'>%s</text>",
      x, y + (i - 1) * lh, mono, size, color, lines[[i]]
    )
  }, ""), collapse = "\n")
}
step <- function(x, y, n, color) {
  paste0(
    sprintf("<circle cx='%s' cy='%s' r='11' fill='%s'/>", x, y, color),
    text(x, y + 4.5, n, size = 13, weight = "bold", color = "#FFFFFF", anchor = "middle")
  )
}
panel <- function(x, y, w, h, title, subtitle) {
  paste0(
    sprintf("<rect x='%s' y='%s' width='%s' height='%s' rx='10' fill='#FFFFFF' stroke='#D5DAE1'/>", x, y, w, h),
    sprintf("<path d='M%s,%s h%s' stroke='#E4E7EC'/>", x, y + 40, w),
    text(x + 16, y + 26, title, size = 15, weight = "bold"),
    text(x + w - 16, y + 26, subtitle, size = 12.5, color = muted, family = mono, anchor = "end")
  )
}

# toolbar icons, from srcjs/modules/selection.js and png.js
lasso_icon <- "<ellipse ry='65.5' rx='86.5' cy='94' cx='115.5' stroke-width='20' fill='transparent'/><ellipse ry='11.5' rx='10.5' cy='153' cx='91.5' stroke-width='20' fill='transparent'/><line y2='210.5' x2='105' y1='164.5' x1='96' stroke-width='20'/>"
icon <- function(x, y, color) {
  sprintf(
    "<svg x='%s' y='%s' width='18' height='18' viewBox='0 0 230 230'><g stroke='%s' fill='%s'>%s</g></svg>",
    x, y, color, color, lasso_icon
  )
}

width <- 1100
height <- 580
browser_x <- 24; panel_y <- 24; panel_h <- 500
browser_w <- 430
server_x <- 666; server_w <- 410
mid_l <- browser_x + browser_w + 8
mid_r <- server_x - 8

ids_shown <- sprintf('"%s"', selected$id)
value_lines <- c(
  paste0("c(", ids_shown[1], ","),
  paste0("  ", ids_shown[2:3], ","),
  "  ...)"
)

server_code <- c(
  "output$plot &lt;- renderGirafe({",
  "  girafe(ggobj = gg)",
  "})",
  "",
  "output$tab &lt;- renderTable({",
  "  subset(penguins,",
  sprintf("    id %%in%% <tspan fill='%s' font-weight='bold'>input$plot_selected</tspan>)", to_server),
  "})"
)

tab <- selected[, c("id", "island", "bill_len", "body_mass")]
tab_x <- server_x + 16
tab_y <- 336
col_x <- tab_x + c(0, 128, 210, 300)
table_rows <- paste(c(
  paste(mapply(function(x, h) text(x, tab_y, h, size = 12, weight = "bold", color = muted),
    col_x, names(tab)), collapse = ""),
  sprintf("<path d='M%s,%s h%s' stroke='#D5DAE1'/>", tab_x, tab_y + 7, server_w - 32),
  vapply(seq_len(nrow(tab)), function(i) {
    y <- tab_y + 8 + i * 22
    paste0(
      if (i %% 2 == 0) sprintf("<rect x='%s' y='%s' width='%s' height='22' fill='#F4F6F8'/>", tab_x, y - 15.5, server_w - 32) else "",
      text(col_x[1], y, tab$id[i], size = 12.5, family = mono),
      text(col_x[2], y, as.character(tab$island[i]), size = 12.5),
      text(col_x[3] + 50, y, format(tab$bill_len[i], nsmall = 1), size = 12.5, family = mono, anchor = "end"),
      text(col_x[4] + 66, y, tab$body_mass[i], size = 12.5, family = mono, anchor = "end")
    )
  }, "")
), collapse = "\n")

arrow_defs <- paste0(
  "<defs>",
  sprintf("<marker id='sel-arrow-server' viewBox='0 0 10 10' refX='9' refY='5' markerWidth='8' markerHeight='8' orient='auto'><path d='M0,0 L10,5 L0,10 z' fill='%s'/></marker>", to_server),
  sprintf("<marker id='sel-arrow-browser' viewBox='0 0 10 10' refX='9' refY='5' markerWidth='8' markerHeight='8' orient='auto'><path d='M0,0 L10,5 L0,10 z' fill='%s'/></marker>", to_browser),
  "</defs>"
)

top_y <- 170
bottom_y <- 410
svg <- paste(
  # displayed at 80%: close to the width of the first image of the README
  sprintf("<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d' viewBox='0 0 %d %d'>", round(width * 0.8), round(height * 0.8), width, height),
  "<title>Selection with Shiny: the ids of the elements selected in the browser are sent to the server as input$plot_selected; the server can also set the selection.</title>",
  arrow_defs,
  sprintf("<rect width='%d' height='%d' rx='16' fill='#F6F7F9'/>", width, height),

  # browser
  panel(browser_x, panel_y, browser_w, panel_h, "Browser", "girafeOutput(\"plot\")"),
  step(browser_x + 24, panel_y + 64, 1, ink),
  text(browser_x + 44, panel_y + 69, "Select points with the lasso of the toolbar", size = 13),
  icon(browser_x + browser_w - 64, panel_y + 56, "#006699"),
  icon(browser_x + browser_w - 38, panel_y + 56, "#cc0000"),
  plot_svg,

  # browser to server
  step((mid_l + mid_r) / 2, top_y - 62, 2, to_server),
  text((mid_l + mid_r) / 2, top_y - 32, "selected ids", size = 13, color = to_server, anchor = "middle", weight = "bold"),
  text((mid_l + mid_r) / 2, top_y - 14, "input$plot_selected", size = 12.5, color = to_server, family = mono, anchor = "middle"),
  sprintf("<path d='M%s,%s H%s' stroke='%s' stroke-width='2.5' marker-end='url(#sel-arrow-server)'/>", mid_l + 4, top_y, mid_r - 4, to_server),
  sprintf("<rect x='%s' y='%s' width='%s' height='86' rx='6' fill='#FFFFFF' stroke='%s' stroke-opacity='0.5'/>", mid_l + 8, top_y + 14, mid_r - mid_l - 16, to_server),
  code_lines(mid_l + 18, top_y + 36, esc(value_lines), size = 11.5, lh = 17),

  # server to browser
  step((mid_l + mid_r) / 2, bottom_y - 62, 4, to_browser),
  text((mid_l + mid_r) / 2, bottom_y - 32, "the server can", size = 13, color = to_browser, anchor = "middle", weight = "bold"),
  text((mid_l + mid_r) / 2, bottom_y - 14, "set the selection", size = 13, color = to_browser, anchor = "middle", weight = "bold"),
  sprintf("<path d='M%s,%s H%s' stroke='%s' stroke-width='2.5' marker-end='url(#sel-arrow-browser)'/>", mid_r - 4, bottom_y, mid_l + 4, to_browser),
  code_lines(mid_l + 10, bottom_y + 28, c("session$sendCustomMessage(", "  \"plot_set\", ids)"), size = 11.5, lh = 17, color = to_browser),

  # server
  panel(server_x, panel_y, server_w, panel_h, "R server", "server(input, output, session)"),
  step(server_x + 24, panel_y + 64, 3, ink),
  text(server_x + 44, panel_y + 69, "Use the selected ids as any other input", size = 13),
  sprintf("<rect x='%s' y='%s' width='%s' height='160' rx='6' fill='#F4F6F8'/>", server_x + 16, panel_y + 88, server_w - 32),
  code_lines(server_x + 28, panel_y + 114, server_code),
  text(tab_x, tab_y - 26, "output$tab", size = 12.5, color = muted, family = mono),
  table_rows,

  # footer
  text(width / 2, height - 22,
    paste0("Same mechanism for hovering and for legend and theme elements: ",
      "<tspan font-family='", mono, "'>input$plot_hovered</tspan>, ",
      "<tspan font-family='", mono, "'>input$plot_key_selected</tspan>, ",
      "<tspan font-family='", mono, "'>input$plot_theme_selected</tspan>"),
    size = 13, color = muted, anchor = "middle"),
  "</svg>",
  sep = "\n"
)

writeLines(svg, out_file)
message(nrow(selected), " points selected: ", paste(selected$id, collapse = ", "))
