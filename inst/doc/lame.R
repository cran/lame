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
data(lazegalaw)
lawyers <- sprintf("L%02d", 1:71)
Y <- lazegalaw$Y[, , "advice"]
X <- lazegalaw$X
dimnames(Y) <- list(lawyers, lawyers)
rownames(X) <- lawyers

xdyad <- array(
	NA,
	c(71, 71, 2),
	dimnames = list(
		lawyers,
		lawyers,
		c("same_office", "same_practice")
	)
)
xdyad[, , 1] <- outer(X[, "office"], X[, "office"], "==")
xdyad[, , 2] <- outer(X[, "practice"], X[, "practice"], "==")

## ----fit----------------------------------------------------------------------
fit <- ame(
	Y,
	Xdyad = xdyad,
	family = "binary",
	R = 2,
	gof = TRUE,
	burn = 1000,
	nscan = 40000,
	odens = 40,
	seed = 6886,
	chains = 2,
	verbose = FALSE
)

## ----summary------------------------------------------------------------------
summary(fit)

## ----gof, fig.height = 5.5, fig.alt = "Observed network statistics against simulated ranges for the rank 2 fit."----
gof_plot(fit)

## ----gof0, fig.height = 5.5, fig.alt = "Observed network statistics against simulated ranges for the rank 0 fit."----
fit0 <- update(fit, R = 0, chains = 1, nscan = 10000, odens = 10)
gof_plot(fit0)

## ----positions, fig.height = 4.5, fig.alt = "Sender positions of the 71 lawyers in the two latent dimensions, with partners as filled circles and associates as open circles."----
pos <- data.frame(
	d1 = fit$U[, 1],
	d2 = fit$U[, 2],
	status = ifelse(X[rownames(fit$U), "status"] == 1, "Partner", "Associate")
)
ggplot(pos, aes(d1, d2, shape = status)) +
	geom_point(size = 2.5) +
	scale_shape_manual(values = c(Associate = 1, Partner = 16)) +
	labs(x = "Dimension 1", y = "Dimension 2", shape = NULL) +
	theme_bw() +
	theme(
		panel.border = element_blank(),
		axis.line = element_blank(),
		axis.ticks = element_blank(),
		legend.position = "top"
	)

