# ==============================================================================
# Automated Test Suite for Shift-Share in R (ssaggregate_r)
# Validating BHJ (2022) Propositions 1 & 2, Incomplete Shares, Collinear Controls,
# Shock Clusters, and Rotemberg Weights Decomposition
# ==============================================================================

source("03_Toolbox_e_Codigos/codigo/shift-share/shift_share_estimation.R")

test_pass_count <- 0
test_total <- 0

run_test <- function(desc, test_fn) {
  test_total <<- test_total + 1
  cat(sprintf("[Test %d] %s ... ", test_total, desc))
  res <- tryCatch({
    test_fn()
    cat("PASSED\n")
    test_pass_count <<- test_pass_count + 1
    TRUE
  }, error = function(e) {
    cat("FAILED:\n  ", conditionMessage(e), "\n")
    FALSE
  })
  return(res)
}

# 1. Test complete shares equivalence
run_test("Equivalência exata do 2SLS sob shares completos", function() {
  set.seed(42)
  L <- 50
  N <- 20
  raw <- matrix(runif(L * N, 0.1, 1), nrow = L, ncol = N)
  shares <- raw / rowSums(raw)
  g <- rnorm(N, mean = 2, sd = 1)
  z <- shares %*% g
  x <- 0.8 * z + rnorm(L)
  y <- 2.5 * x + rnorm(L)
  ctrl <- matrix(rnorm(L * 2), nrow = L)
  
  res <- ssaggregate_r(y, x, g, shares, controls = ctrl)
  stopifnot(abs(res$beta - res$beta_regional) < 1e-10)
  stopifnot(!res$is_incomplete)
  stopifnot(res$se > 0)
  stopifnot(res$first_stage_F > 0)
})

# 2. Test incomplete shares and automatic control
run_test("Shares incompletos (< 1) com adição automática de S_l", function() {
  set.seed(123)
  L <- 40
  N <- 15
  raw <- matrix(runif(L * N, 0.01, 0.1), nrow = L, ncol = N)
  sum_target <- runif(L, 0.3, 0.8)
  shares <- (raw / rowSums(raw)) * sum_target
  g <- rnorm(N, mean = 1, sd = 1.5)
  z <- shares %*% g
  x <- 1.2 * z + rnorm(L)
  y <- -0.5 * x + rnorm(L)
  
  res <- ssaggregate_r(y, x, g, shares, add_sum_shares = TRUE)
  stopifnot(res$is_incomplete)
  stopifnot(abs(res$beta - res$beta_regional) < 1e-10)
})

# 3. Test collinear controls robustness
run_test("Robustez contra controles colineares (não deve retornar NA)", function() {
  set.seed(999)
  L <- 50
  N <- 10
  raw <- matrix(runif(L * N, 0.1, 1), nrow = L, ncol = N)
  shares <- raw / rowSums(raw)
  g <- rnorm(N)
  z <- shares %*% g
  x <- 0.5 * z + rnorm(L)
  y <- 1.0 * x + rnorm(L)
  c1 <- rnorm(L)
  c2 <- c1 * 3
  ctrl <- cbind(c1, c2)
  
  res <- ssaggregate_r(y, x, g, shares, controls = ctrl)
  stopifnot(!is.na(res$beta))
  stopifnot(!is.na(res$se))
  stopifnot(abs(res$beta - res$beta_regional) < 1e-10)
})

# 4. Test shock clusters inference
run_test("Inferência com agrupamento por clusters de choques c(n)", function() {
  set.seed(777)
  L <- 60
  N <- 30
  raw <- matrix(rexp(L * N), nrow = L, ncol = N)
  shares <- raw / rowSums(raw)
  clusters <- rep(1:5, each = 6)
  g <- rnorm(N, mean = 0, sd = 2)
  z <- shares %*% g
  x <- 0.5 * z + rnorm(L)
  y <- 1.5 * x + rnorm(L)
  
  res_cl <- ssaggregate_r(y, x, g, shares, shock_clusters = clusters)
  res_hc <- ssaggregate_r(y, x, g, shares, shock_clusters = NULL)
  
  stopifnot(abs(res_cl$beta - res_hc$beta) < 1e-10)
  stopifnot(res_cl$se > 0)
  stopifnot(res_hc$se > 0)
})

# 5. Test Rotemberg weights decomposition
run_test("Decomposição exata de pesos de Rotemberg (sum alpha_n * beta_n == beta_SSIV)", function() {
  set.seed(321)
  L <- 50
  N <- 12
  raw <- matrix(runif(L * N, 0.1, 1), nrow = L, ncol = N)
  shares <- raw / rowSums(raw)
  g <- rnorm(N)
  z <- shares %*% g
  x <- 1.1 * z + rnorm(L)
  y <- 2.2 * x + rnorm(L)
  
  res <- ssaggregate_r(y, x, g, shares)
  rot <- res$rotemberg_weights
  stopifnot(abs(sum(rot$alpha_rotemberg) - 1.0) < 1e-10)
  decomp_sum <- sum(rot$alpha_rotemberg * rot$beta_n, na.rm = TRUE)
  stopifnot(abs(decomp_sum - res$beta) < 1e-10)
})

cat(sprintf("\n=== Resumo dos Testes em R: %d / %d passaram ===\n", test_pass_count, test_total))
if (test_pass_count != test_total) {
  quit(status = 1)
}
