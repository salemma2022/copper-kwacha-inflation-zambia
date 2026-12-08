# ==============================================================================
# Dynamic Linkages Between Copper Prices, the Zambian Kwacha and Inflation
# (Zambia, monthly, 2000-2024)
#
# Author : Tapiwanashe Dzimba
# Course : MAT4044 Research Project, BSc Statistics, University of Zambia
#
# Run from the repository root:   Rscript R/analysis.R
# Expects: data/zambia_copper_fx_cpi_monthly_2000_2024.csv  (see data/README.md)
# Writes : results/*.csv
# ==============================================================================

library(urca)
library(tseries)
library(vars)
library(strucchange)
library(sandwich)

data_file <- file.path("data", "zambia_copper_fx_cpi_monthly_2000_2024.csv")
if (!file.exists(data_file)) {
  stop("Data file not found: ", data_file, " - see data/README.md")
}
dir.create("results", showWarnings = FALSE)

d <- read.csv(data_file)

ln_copper <- ts(d$ln_copper, start = c(2000, 1), frequency = 12)
ln_fx     <- ts(d$ln_fx,     start = c(2000, 1), frequency = 12)
ln_cpi    <- ts(d$ln_cpi,    start = c(2000, 1), frequency = 12)

# ----- Stage 1: Unit Root & Structural Break Tests ----------------------------
adf_levels <- function(x) {
  r <- ur.df(x, type = "trend", lags = 12, selectlags = "AIC")
  round(c(stat = r@teststat[1, "tau3"], cv5 = r@cval["tau3", "5pct"]), 3)
}
adf_diffs <- function(x) {
  r <- ur.df(diff(x), type = "drift", lags = 12, selectlags = "AIC")
  round(c(stat = r@teststat[1, "tau2"], cv5 = r@cval["tau2", "5pct"]), 3)
}
kpss_levels <- function(x) {
  r <- ur.kpss(x, type = "tau", lags = "short")
  round(c(stat = r@teststat, cv5 = r@cval[1, "5pct"]), 3)
}
kpss_diffs <- function(x) {
  r <- ur.kpss(diff(x), type = "mu", lags = "short")
  round(c(stat = r@teststat, cv5 = r@cval[1, "5pct"]), 3)
}
za_test <- function(x) {
  r <- ur.za(x, model = "both", lag = 8)
  c(stat = round(r@teststat, 3), cv5 = r@cval[2], break_month = d$month[r@bpoint])
}

series_list <- list(ln_copper = ln_copper, ln_fx = ln_fx, ln_cpi = ln_cpi)
get_stat <- function(f, what) unname(sapply(series_list, function(x) as.numeric(f(x)[what])))

stage1 <- data.frame(
  series         = names(series_list),
  ADF_level      = get_stat(adf_levels, "stat"),  ADF_level_cv5  = get_stat(adf_levels, "cv5"),
  ADF_diff       = get_stat(adf_diffs, "stat"),   ADF_diff_cv5   = get_stat(adf_diffs, "cv5"),
  KPSS_level     = get_stat(kpss_levels, "stat"), KPSS_level_cv5 = get_stat(kpss_levels, "cv5"),
  KPSS_diff      = get_stat(kpss_diffs, "stat"),  KPSS_diff_cv5  = get_stat(kpss_diffs, "cv5"),
  ZA_stat        = get_stat(za_test, "stat"),     ZA_cv5         = get_stat(za_test, "cv5")
)
print("--- STAGE 1: UNIT ROOT & BREAK TESTS ---")
print(stage1)
write.csv(stage1, file.path("results", "stage1_results.csv"), row.names = FALSE)

# ----- Stage 2: Descriptive Analysis ------------------------------------------
dln_copper <- diff(ln_copper) * 100
dln_fx     <- diff(ln_fx) * 100
infl       <- diff(ln_cpi) * 100

desc <- function(x) {
  m <- mean(x); m2 <- mean((x - m)^2)
  c(mean = mean(x), sd = sd(x), min = min(x), max = max(x),
    skewness = mean((x - m)^3) / m2^1.5,
    kurtosis = mean((x - m)^4) / m2^2,
    JB_p = jarque.bera.test(x)$p.value)
}

stage2 <- round(rbind(dln_copper = desc(dln_copper),
                      dln_fx     = desc(dln_fx),
                      inflation  = desc(infl)), 3)
print("--- STAGE 2: DESCRIPTIVE STATISTICS ---")
print(stage2)
write.csv(stage2, file.path("results", "stage2_descriptives.csv"))

# ----- Stage 3: VAR Modelling & Johansen Cointegration ------------------------
Y <- cbind(copper = ln_copper, fx = ln_fx, cpi = ln_cpi)

sel <- VARselect(Y, lag.max = 12, type = "const")
print("--- VAR LAG SELECTION ---")
print(sel$selection)

var3 <- VAR(Y, p = 3, type = "const")
print(serial.test(var3, lags.pt = 24, type = "PT.asymptotic"))
print(normality.test(var3))

jo2  <- ca.jo(Y, type = "trace", ecdet = "const", K = 3, spec = "transitory")
print(summary(jo2))
vecm <- cajorls(jo2, r = 1)
print("--- VECM LONG-RUN RELATIONSHIP (BETA) ---")
print(vecm$beta)

# ----- Stage 4: Toda-Yamamoto Granger Causality (HC3 robust) ------------------
# VAR(p + d_max) = VAR(3 + 1) in levels; Wald test on the first p lags only.
var4 <- VAR(Y, p = 4, type = "const")

# Wald test that the first p_test lags of `cause` are jointly zero in the
# `effect` equation of the augmented VAR. The extra (d_max) lag is left
# unrestricted, which is what makes the test valid for I(1) series.
# robust = TRUE uses an HC3 heteroskedasticity-consistent covariance matrix.
wald <- function(cause, effect, robust = TRUE, p_test = 3, model = var4) {
  eq  <- model$varresult[[effect]]
  idx <- paste0(cause, ".l", seq_len(p_test))
  b   <- coef(eq)[idx]
  V   <- if (robust) sandwich::vcovHC(eq, type = "HC3") else vcov(eq)
  V   <- V[idx, idx]
  W   <- as.numeric(t(b) %*% solve(V, b))
  c(W = W, df = p_test, p = pchisq(W, df = p_test, lower.tail = FALSE))
}

pairs <- list(c("copper", "fx"), c("fx", "cpi"), c("copper", "cpi"),
              c("fx", "copper"), c("cpi", "copper"), c("cpi", "fx"))
out <- data.frame(
  test      = sapply(pairs, function(q) paste(q[1], "->", q[2])),
  W_robust  = sapply(pairs, function(q) unname(wald(q[1], q[2], robust = TRUE)["W"])),
  p_robust  = sapply(pairs, function(q) unname(wald(q[1], q[2], robust = TRUE)["p"])),
  W_classic = sapply(pairs, function(q) unname(wald(q[1], q[2], robust = FALSE)["W"])),
  p_classic = sapply(pairs, function(q) unname(wald(q[1], q[2], robust = FALSE)["p"]))
)
print("--- STAGE 4: TODA-YAMAMOTO GRANGER CAUSALITY ---")
print(out)
write.csv(out, file.path("results", "granger_results.csv"), row.names = FALSE)

# ----- Stage 5: Structural Stability & Crisis Subsample Analysis --------------
crisis_period <- ifelse((d$month >= "2008-08" & d$month <= "2009-06") |
                        (d$month >= "2014-10" & d$month <= "2016-12") |
                        (d$month >= "2020-03" & d$month <= "2020-12"),
                        "Crisis", "Non-Crisis")
crisis_data     <- subset(d, crisis_period == "Crisis")
non_crisis_data <- subset(d, crisis_period == "Non-Crisis")

vars5 <- c("dln_copper", "dln_fx", "infl_m")
print("--- STAGE 5: NON-CRISIS CORRELATIONS ---")
print(round(cor(non_crisis_data[, vars5], use = "complete.obs"), 3))
print("--- STAGE 5: CRISIS CORRELATIONS ---")
print(round(cor(crisis_data[, vars5], use = "complete.obs"), 3))
