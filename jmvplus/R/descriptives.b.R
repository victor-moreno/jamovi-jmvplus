descriptivesClass <- R6::R6Class(
    "descriptivesClass",
    inherit = descriptivesBase,
    private = list(
        .tr = function(text) {
            # jamovi never forwards the options protobuf (incl. `.lang`) to addon
            # analyses (only to the host), so self$options$translate() -- what
            # jmvcore::.() uses -- always sees an empty language here. The host's
            # Options object does receive it, so borrow that instead.
            lang <- tryCatch(
                self$parent$options$.__enclos_env__$private$.lang,
                error = function(e) ""
            )
            if (is.null(lang) || lang == "")
                return(jmvcore::.(text))
            # the i18n catalogs ship under the *installed* package name: "jmvplus"
            # standalone, but "vmExtras" when bundled by jamovi-combo
            pkg <- environmentName(topenv(environment()))
            if (! nzchar(pkg) || pkg == "R_GlobalEnv")
                pkg <- "jmvplus"
            jmvcore:::createTranslator(pkg, lang)$translate(text)
        },
        .init = function() {
            if (! self$options$cv || ! self$parent$options$sd)
                return()

            # The built-in results table is dynamic, so append CV after it has
            # created the selected descriptives structure.
            if (self$parent$options$desc == "columns")
                private$.initColumns()
            else
                private$.initRows()
        },
        .run = function() {
            if (! self$options$cv || ! self$parent$options$sd)
                return()

            if (self$parent$options$desc == "columns")
                private$.populateColumns()
            else
                private$.populateRows()
        },
        .initColumns = function() {
            table <- self$parent$results$descriptives
            vars <- self$parent$options$vars
            splitBy <- self$parent$options$splitBy
            grid <- private$.splitGrid()

            if (length(splitBy) > 0) {
                for (i in seq_len(nrow(grid))) {
                    suffix <- private$.suffix(grid[i, ])
                    table$addColumn(
                        name = paste0("stat[cv", suffix, "]"), title = "",
                        type = "text", value = private$.tr("Coefficient of variation (%)"),
                        combineBelow = TRUE
                    )
                    for (var in vars) {
                        table$addColumn(
                            name = paste0(var, "[cv", suffix, "]"), title = var,
                            type = "number"
                        )
                    }
                }
            } else {
                table$addColumn(
                    name = "stat[cv]", title = "", type = "text",
                    value = private$.tr("Coefficient of variation (%)"), combineBelow = TRUE
                )
                for (var in vars) {
                    table$addColumn(name = paste0(var, "[cv]"), title = var, type = "number")
                }
            }
        },
        .initRows = function() {
            table <- self$parent$results$descriptivesT
            table$addColumn(name = "cv", title = private$.tr("CV (%)"), type = "number")
        },
        .populateColumns = function() {
            table <- self$parent$results$descriptives
            vars <- self$parent$options$vars
            splitBy <- self$parent$options$splitBy
            grid <- private$.splitGrid()
            values <- list()

            if (length(splitBy) > 0) {
                for (i in seq_len(nrow(grid))) {
                    suffix <- private$.suffix(grid[i, ])
                    for (var in vars)
                        values[[paste0(var, "[cv", suffix, "]")]] <- private$.cv(var, grid[i, ])
                }
            } else {
                for (var in vars)
                    values[[paste0(var, "[cv]")]] <- private$.cv(var)
            }

            table$setRow(rowNo = 1, values = values)
        },
        .populateRows = function() {
            table <- self$parent$results$descriptivesT
            vars <- self$parent$options$vars
            splitBy <- self$parent$options$splitBy
            grid <- private$.splitGrid()
            row <- 1

            for (var in vars) {
                if (length(splitBy) > 0) {
                    for (i in seq_len(nrow(grid))) {
                        table$setRow(rowNo = row, values = list(cv = private$.cv(var, grid[i, ])))
                        row <- row + 1
                    }
                } else {
                    table$setRow(rowNo = row, values = list(cv = private$.cv(var)))
                    row <- row + 1
                }
            }
        },
        .splitGrid = function() {
            splitBy <- self$parent$options$splitBy
            if (length(splitBy) == 0)
                return(NULL)

            levels <- lapply(self$data[splitBy], levels)
            rev(expand.grid(rev(levels)))
        },
        .suffix = function(values) {
            paste0(as.character(values), collapse = "")
        },
        .cv = function(var, group = NULL) {
            column <- jmvcore::toNumeric(self$data[[var]])
            numeric <- jmvcore::canBeNumeric(column)
            weights <- attr(self$data, "jmv-weights")

            if (! numeric)
                return("")

            if (! is.null(group)) {
                splitBy <- self$parent$options$splitBy
                keep <- rep(TRUE, length(column))
                for (i in seq_along(splitBy)) {
                    split <- self$data[[splitBy[i]]]
                    keep <- keep & ! is.na(split) & split == group[i]
                }
                column <- column[keep]
                if (! is.null(weights))
                    weights <- weights[keep]
            }

            if (is.null(weights)) {
                column <- column[! is.na(column)]
                if (length(column) < 2)
                    return(NaN)

                meanValue <- mean(column)
                if (meanValue == 0)
                    return(NaN)
                return(100 * sd(column) / meanValue)
            }

            keep <- ! is.na(column) & ! is.na(weights)
            column <- column[keep]
            weights <- weights[keep]
            if (length(column) < 2 || sum(weights) <= 1)
                return(NaN)

            meanValue <- sum(column * weights) / sum(weights)
            if (meanValue == 0)
                return(NaN)

            100 * sqrt(sum(weights * (column - meanValue)^2) / (sum(weights) - 1)) / meanValue
        }
    )
)
