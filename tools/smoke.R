# Smoke test, run by tools/install.sh right after installing the module into
# jamovi desktop and/or the docker container (the runner has put jamovi's
# libraries, jmv's included, and the installed module on .libPaths() and
# attached it). Moved here from the docker target of the previous install.sh.

# coefficient of variation, added to jmv's Descriptives as an addon (jmv::: because
# CRAN's jmv does not export the classes; jamovi's bundled jmv does)
data <- data.frame(x = c(10, 20, 30))
analysis <- jmv:::descriptivesClass$new(
    options = jmv:::descriptivesOptions$new(vars = "x", desc = "rows"),
    data = data
)
analysis$addAddon(jmvplus::descriptivesClass$new(
    options = jmvplus::descriptivesOptions$new()
))
analysis$run()

cv <- analysis$results$descriptivesT$asDF$cv[1]
stopifnot(isTRUE(all.equal(cv, 50)))
noSd <- jmv:::descriptivesClass$new(
    options = jmv:::descriptivesOptions$new(vars = "x", desc = "rows", sd = FALSE),
    data = data
)
noSd$addAddon(jmvplus::descriptivesClass$new(
    options = jmvplus::descriptivesOptions$new()
))
noSd$run()
stopifnot(! "cv" %in% names(noSd$results$descriptivesT$asDF))
cat(sprintf("   CV smoke test passed: %.0f%%\n", cv))
