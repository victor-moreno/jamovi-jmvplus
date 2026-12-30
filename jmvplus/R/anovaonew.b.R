anovaOneWClass <- R6::R6Class(
    "anovaOneWClass",
    inherit = anovaOneWBase,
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
            if (self$options$bartlett && self$parent$options$eqv)
                bartlettInit(self$parent$results$assump$eqv, private$.tr)
        },
        .run = function() {
            if (! self$options$bartlett || ! self$parent$options$eqv)
                return()

            deps <- self$parent$options$deps
            group <- self$parent$options$group
            if (is.null(group) || length(deps) == 0)
                return()

            values <- lapply(deps, function(dep) jmvcore::toNumeric(self$data[[dep]]))
            keep <- rep(TRUE, nrow(self$data))
            if (self$parent$options$miss == "listwise")
                keep <- stats::complete.cases(as.data.frame(values), self$data[[group]])

            for (i in seq_along(deps)) {
                test <- bartlettTest(values[[i]][keep], self$data[[group]][keep])
                bartlettFill(self$parent$results$assump$eqv, i, test, private$.tr)
            }
        }
    )
)
