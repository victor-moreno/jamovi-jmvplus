anovaClass <- R6::R6Class(
    "anovaClass",
    inherit = anovaBase,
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
            if (self$options$bartlett && self$parent$options$homo)
                bartlettInit(self$parent$results$assump$homo, private$.tr)
        },
        .run = function() {
            if (! self$options$bartlett || ! self$parent$options$homo)
                return()

            dep <- self$parent$options$dep
            factors <- self$parent$options$factors
            if (is.null(dep) || length(factors) == 0)
                return()

            # An outcome with coded levels arrives as a factor: convert it, as
            # jmv does. Cells are built from level numbers, not labels, so that
            # labels holding the separator cannot merge two cells.
            y <- jmvcore::toNumeric(self$data[[dep]])
            cells <- interaction(
                lapply(self$data[factors], function(f) as.integer(as.factor(f))), drop = TRUE)

            bartlettFill(self$parent$results$assump$homo, 1, bartlettTest(y, cells), private$.tr)
        }
    )
)
