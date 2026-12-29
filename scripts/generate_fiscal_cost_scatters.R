# Run from the paper repository: Rscript scripts/generate_fiscal_cost_scatters.R
table_path <- file.path("tables", "tab_EA20_country_income_q1_q5_counterfactual_gap_2021_06_2023_06.tex")
country_codes <- c(
  Germany = "DE", France = "FR", Italy = "IT", Spain = "ES", Netherlands = "NL",
  Belgium = "BE", Austria = "AT", Portugal = "PT", Greece = "GR", Finland = "FI",
  Ireland = "IE", Slovakia = "SK", Croatia = "HR", Lithuania = "LT",
  Slovenia = "SI", Luxembourg = "LU", Latvia = "LV", Estonia = "EE",
  Cyprus = "CY", Malta = "MT"
)

fields <- lapply(strsplit(readLines(table_path, warn = FALSE), "&", fixed = TRUE), trimws)
country_rows <- fields[vapply(fields, function(row) row[1] %in% names(country_codes), logical(1))]
country <- vapply(country_rows, function(row) row[1], character(1))
stopifnot(setequal(country, names(country_codes)), !anyDuplicated(country))
table_column <- function(column) vapply(country_rows, function(row) row[column], character(1))
cost <- table_column(2)
data <- data.frame(
  code = unname(country_codes[country]),
  cost = as.numeric(sub("\\$.*", "", cost)),
  average = as.numeric(table_column(4)),
  dispersion = as.numeric(replace(table_column(7), table_column(7) == "--", NA))
)
stopifnot(all(is.finite(data$cost)), all(is.finite(data$average)),
          identical(data$code[is.na(data$dispersion)], "PT"))

draw_scatter <- function(effect, x_label, filename, exclude = character(), linear_fit = FALSE) {
  keep <- is.finite(data[[effect]]) & !(data$code %in% exclude)
  d <- data[keep, ]
  x <- d[[effect]]
  y <- d$cost
  navy <- "#24364B"
  teal <- "#178C8C"
  gray <- "#6B757F"

  pdf(file.path("fig", filename), width = 9.5, height = 4.65, useDingbats = FALSE)
  on.exit(dev.off())
  par(mar = c(3.2, 4.0, 0.45, 0.4), mgp = c(2.15, 0.6, 0),
      col.axis = navy, col.lab = navy, cex.axis = 1.05, cex.lab = 1.05,
      xaxs = "i", yaxs = "i", bty = "n", las = 1)
  plot(x, y, type = "n", xlim = c(-3.45, 0.32), ylim = c(0, 3.25),
       xlab = x_label, ylab = "Fiscal cost (% of 2022 GDP)", axes = FALSE)
  abline(h = seq(0, 3, 0.5), col = "#E8ECEF")
  abline(v = 0, col = gray, lty = 2)
  axis(1, at = seq(-3, 0, 0.5), col = gray)
  axis(2, at = seq(0, 3, 0.5), col = gray, tick = FALSE)

  if (linear_fit) {
    fit_x <- range(x)
    fit <- lm(y ~ x)
    lines(fit_x, predict(fit, newdata = data.frame(x = fit_x)),
          col = "#BA5D26", lwd = 2)
    legend("top", sprintf("Linear fit (%d countries)", nrow(d)),
           col = "#BA5D26", lwd = 2, bty = "n", text.col = navy, cex = 0.9)
  }

  # Reserve space around every point and each label already placed.
  boxes <- cbind(x - 0.035, x + 0.035, y - 0.055, y + 0.055)
  directions <- c(0, pi / 2, pi, -pi / 2, pi / 4, 3 * pi / 4, -pi / 4, -3 * pi / 4)
  for (i in seq_along(x)) {
    half_width <- strwidth(d$code[i], cex = 0.88) / 2 + 0.016
    half_height <- strheight(d$code[i], cex = 0.88) / 2 + 0.018
    candidates <- expand.grid(angle = directions, distance = c(1, 1.5, 2, 2.8))
    label_x <- x[i] + cos(candidates$angle) * (half_width + 0.046) * candidates$distance
    label_y <- y[i] + sin(candidates$angle) * (half_height + 0.074) * candidates$distance
    bounds <- par("usr")
    fits <- vapply(seq_along(label_x), function(k) {
      left <- label_x[k] - half_width
      right <- label_x[k] + half_width
      bottom <- label_y[k] - half_height
      top <- label_y[k] + half_height
      if (linear_fit && left < fit_x[2] && right > fit_x[1]) {
        visible_x <- c(max(left, fit_x[1]), min(right, fit_x[2]))
        line_y <- coef(fit)[1] + coef(fit)[2] * visible_x
        if (min(line_y) < top && max(line_y) > bottom) {
          return(FALSE)
        }
      }
      left > bounds[1] && right < bounds[2] && bottom > bounds[3] && top < bounds[4] &&
        !any(left < boxes[, 2] & right > boxes[, 1] & bottom < boxes[, 4] & top > boxes[, 3])
    }, logical(1))
    k <- which(fits)[1]
    if (is.na(k)) stop("Could not place label for ", d$code[i], " in ", filename)
    if (candidates$distance[k] > 1) {
      segments(x[i], y[i],
               label_x[k] - cos(candidates$angle[k]) * half_width,
               label_y[k] - sin(candidates$angle[k]) * half_height,
               col = "#A5B0B9", lwd = 0.7)
    }
    text(label_x[k], label_y[k], d$code[i], col = navy, cex = 0.88)
    boxes <- rbind(boxes, c(label_x[k] - half_width, label_x[k] + half_width,
                            label_y[k] - half_height, label_y[k] + half_height))
  }
  points(x, y, pch = 21, bg = teal, col = teal, cex = 1.12, lwd = 1.3)
}

average_label <- "Effect of price policies on average inflation in 2022 (pp)"
dispersion_label <- "Effect of price policies on the individual P80-P20 inflation range in 2022 (pp)"
excluded_countries <- c("GR", "MT", "SK")
args <- commandArgs(trailingOnly = TRUE)
if (!length(args)) {
  draw_scatter("average", average_label, "slide_fiscal_cost_average_inflation_2022.pdf")
  draw_scatter("dispersion", dispersion_label, "slide_fiscal_cost_individual_p80_p20_2022.pdf")
}
if (!length(args) || identical(args, "--filtered-only")) {
  draw_scatter("dispersion", dispersion_label,
               "slide_fiscal_cost_individual_p80_p20_2022_filtered.pdf",
               exclude = excluded_countries, linear_fit = TRUE)
}
if (!length(args) || identical(args, "--average-filtered-only")) {
  draw_scatter("average", average_label,
               "slide_fiscal_cost_average_inflation_2022_filtered.pdf",
               exclude = excluded_countries, linear_fit = TRUE)
}
