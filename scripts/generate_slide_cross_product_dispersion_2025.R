# From the paper repo, pass the CSV produced by build_ea_hicp_product_variance.R.
arguments <- commandArgs(trailingOnly = TRUE)
stopifnot(length(arguments) == 1L)
data <- read.csv(arguments[1L])
data$month <- as.Date(data$month)
last_month <- as.Date("2025-12-01")
data <- data[data$month <= last_month, ]
data <- data[order(data$month), ]
stopifnot(
  identical(data$month, seq(as.Date("2020-01-01"), last_month, by = "month")),
  all(is.finite(data$standard_deviation_pp)),
  all(data$n_products == 48L)
)

pdf("fig/slide_cross_product_inflation_dispersion_through_2025.pdf",
    width = 8.5, height = 4.5, useDingbats = FALSE)
par(mar = c(2.4, 3.6, 0.35, 0.55), mgp = c(2.35, 0.35, 0),
    xaxs = "i", yaxs = "i", bty = "n", col.axis = "#484848")
month <- as.numeric(data$month)
dispersion <- data$standard_deviation_pp
ticks <- seq(as.Date("2020-01-01"), as.Date("2025-01-01"), by = "year")
plot(month, dispersion, type = "n", axes = FALSE, xlab = "", ylab = "",
     xlim = c(min(month) - 25, max(month) + 25), ylim = c(0, 9.55))
abline(h = c(0, 2.5, 5, 7.5), col = "#E8E8E8", lwd = 1.2)
polygon(c(month[1L], month, tail(month, 1L)), c(0, dispersion, 0),
        col = "#DBEAF3", border = NA)
lines(month, dispersion, col = "#155478", lwd = 2)
axis(1, at = as.numeric(ticks), labels = format(ticks, "%Y"), tick = FALSE)
axis(2, at = c(0, 2.5, 5, 7.5), labels = c("0.0", "2.5", "5.0", "7.5"),
     tick = FALSE, las = 1)
mtext("Cross-product standard deviation (pp)", side = 2, line = 2.35)
invisible(dev.off())
