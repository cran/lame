## ----include = FALSE----------------------------------------------------------
# the models run when the tarball is built; R CMD check re-knits only the text
run_vignette <- !nzchar(Sys.getenv("_R_CHECK_PACKAGE_NAME_"))
knitr::opts_chunk$set(
	fig.retina = 1,
	collapse = TRUE,
	comment = "#>",
	fig.width = 6,
	fig.height = 4,
	dpi = 72,
	out.width = "100%",
	fig.align = "center",
	eval = run_vignette
)

## ----data---------------------------------------------------------------------
library(lame)
library(ggplot2)
data(cosponsorship)
Y <- cosponsorship$Y
active <- Reduce(`+`, lapply(Y, colSums))
keep <- names(sort(active, decreasing = TRUE))[1:50]
Y <- lapply(Y, function(y) y[, keep])
sapply(Y, dim)

## ----fit, message = FALSE-----------------------------------------------------
fit <- lame(
	Y,
	family = "binary",
	mode = "bipartite",
	R_row = 2,
	R_col = 2,
	dynamic_uv = TRUE,
	burn = 500,
	nscan = 4000,
	odens = 10,
	seed = 6886,
	verbose = FALSE
)

## ----summary------------------------------------------------------------------
summary(fit)

## ----positions----------------------------------------------------------------
pos <- do.call(rbind, lapply(names(Y), function(t) {
	seated <- rownames(Y[[t]])
	data.frame(
		name = seated,
		congress = paste0(sub("congress_", "", t), "th Congress"),
		d1 = fit$U[seated, 1, t],
		d2 = fit$U[seated, 2, t]
	)
}))
pos <- merge(pos, cosponsorship$senators)
jeffords <- pos[pos$name == "Jeffords, James M. [VT]", ]

## ----positions-plot, fig.width = 7, fig.height = 6.5, fig.alt = "Positions of senators in the two latent dimensions, one panel per Congress, with Democrats as open circles and Republicans as filled circles. Jeffords is labelled in each panel."----
ggplot(pos, aes(d1, d2)) +
	geom_point(aes(shape = party), colour = "grey55", size = 2) +
	geom_point(data = jeffords, size = 3) +
	geom_text(data = jeffords, label = "Jeffords", vjust = -0.9, hjust = "inward", fontface = "bold") +
	scale_shape_manual(values = c(Democrat = 1, Republican = 16)) +
	facet_wrap(~congress) +
	labs(x = "Dimension 1", y = "Dimension 2", shape = NULL) +
	theme_bw() +
	theme(
		panel.border = element_blank(),
		axis.line = element_blank(),
		axis.ticks = element_blank(),
		legend.position = "top",
		strip.background = element_rect(fill = "black", colour = "black"),
		strip.text = element_text(colour = "white", hjust = 0)
	)

## ----heldout, message = FALSE-------------------------------------------------
set.seed(1)
hide <- lapply(Y, function(y) array(runif(length(y)) < 0.1, dim(y)))
Y_train <- Map(function(y, h) replace(y, h, NA), Y, hide)
fit_shared <- update(fit, Y = Y_train, dynamic_uv = FALSE)
fit_moving <- update(fit, Y = Y_train)
log_score <- function(f) {
	sapply(names(Y), function(t) {
		y <- Y[[t]]
		p <- fitted(f)[[t]][rownames(y), colnames(y)]
		mean(dbinom(y[hide[[t]]], 1, p[hide[[t]]], log = TRUE))
	})
}
scores <- rbind(
	`Shared positions` = log_score(fit_shared),
	`Moving positions` = log_score(fit_moving)
)
knitr::kable(
	format(round(scores, 3), nsmall = 3),
	col.names = paste0(105:108, "th"),
	align = "c"
)

