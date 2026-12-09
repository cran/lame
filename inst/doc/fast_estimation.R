## ----setup, include = FALSE---------------------------------------------------
# the models run when the tarball is built; R CMD check re-knits only the text
run_vignette <- !nzchar(Sys.getenv("_R_CHECK_PACKAGE_NAME_"))
if (!run_vignette) knitr::knit_hooks$set(evaluate.inline = function(code, envir) "")
knitr::opts_chunk$set(
	fig.retina = 1,
	dpi = 72,
	fig.width = 6,
	fig.height = 4,
	collapse = TRUE,
	comment = "#>",
	eval = run_vignette
)
library(lame)

## ----data---------------------------------------------------------------------
data(IR90s)
top <- order(-IR90s$nodevars[, "gdp"])[1:30]
Y <- log(IR90s$dyadvars[top, top, "exports"] + 1)
diag(Y) <- NA
node <- IR90s$nodevars[top, ]
X_node <- cbind(
	`Log population` = log(node[, "pop"]),
	`Log GDP` = log(node[, "gdp"]),
	Polity = node[, "polity"]
)
dyad <- IR90s$dyadvars[top, top, ]
X_dyad <- array(
	NA,
	c(30, 30, 4),
	dimnames = list(
		rownames(Y),
		colnames(Y),
		c("Conflicts", "Log distance", "Shared IGOs", "Polity interaction (per 100)")
	)
)
X_dyad[, , 1] <- dyad[, , "conflicts"]
X_dyad[, , 2] <- log(dyad[, , "distance"])
X_dyad[, , 3] <- dyad[, , "shared_igos"]
X_dyad[, , 4] <- dyad[, , "polity_int"] / 100

## ----fast-fit-----------------------------------------------------------------
t_fast <- system.time(
	fit <- ame_als(
		Y,
		Xdyad = X_dyad,
		Xrow = X_node,
		Xcol = X_node,
		R = 2,
		family = "normal",
		verbose = FALSE,
		seed = 1
	)
)[["elapsed"]]
summary(fit)

## ----rank---------------------------------------------------------------------
ranks <- 0:3
score <- sapply(ranks, function(R) {
	mean(sapply(1:5, function(s) {
		set.seed(s)
		obs <- which(!is.na(Y))
		mask <- matrix(FALSE, nrow(Y), ncol(Y))
		mask[sample(obs, round(0.1 * length(obs)))] <- TRUE
		Y_hide <- Y
		Y_hide[mask] <- NA
		f <- ame_als(
			Y_hide,
			Xdyad = X_dyad,
			Xrow = X_node,
			Xcol = X_node,
			R = R,
			family = "normal",
			verbose = FALSE,
			seed = 1
		)
		evaluate_heldout(Y, f$YPM, mask, family = "normal", fit = f)$mean_logdens
	}))
})
knitr::kable(
	data.frame(Rank = ranks, `Held-out score` = score, check.names = FALSE),
	digits = 3,
	align = "lc"
)

## ----bootstrap----------------------------------------------------------------
boot <- ame_als(
	Y,
	Xdyad = X_dyad,
	Xrow = X_node,
	Xcol = X_node,
	R = 2,
	family = "normal",
	verbose = FALSE,
	seed = 1,
	bootstrap = 200,
	bootstrap_type = "parametric",
	bootstrap_seed = 1
)
se <- sqrt(diag(vcov(fit)))
boot_sd <- apply(boot$bootstrap$coefs, 2, sd)
labels <- c(
	"Intercept",
	dimnames(X_dyad)[[3]],
	paste(colnames(X_node), "(exporter)"),
	paste(colnames(X_node), "(importer)")
)
knitr::kable(
	data.frame(
		Coefficient = labels,
		`Default SE` = se,
		`Bootstrap SD` = boot_sd,
		check.names = FALSE
	),
	digits = 3,
	row.names = FALSE,
	align = c("l", "c", "c")
)

