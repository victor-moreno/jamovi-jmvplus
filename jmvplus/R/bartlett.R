# Bartlett's test and its columns, shared by the ANOVA and One-Way ANOVA addons.

# A group with one observation has no variance and zero degrees of freedom, so
# it carries no weight in the statistic: it is left out and reported, where
# stats::bartlett.test() stops and the whole test is lost.
bartlettTest <- function(y, group) {
    keep <- ! is.na(y) & ! is.na(group)
    y <- y[keep]
    group <- factor(group[keep])

    single <- table(group)[group] < 2
    dropped <- length(unique(group[single]))
    y <- y[! single]
    group <- factor(group[! single])

    result <- list(chi = NaN, df = NaN, p = NaN, dropped = dropped, problem = NULL)

    if (nlevels(group) < 2) {
        result$problem <- "groups"
    } else if (any(tapply(y, group, function(v) all(v == v[1])))) {
        # log(0): the statistic is infinite whatever the other groups hold
        result$problem <- "variance"
    } else {
        test <- stats::bartlett.test(y, group)
        result$chi <- unname(test$statistic)
        result$df <- unname(test$parameter)
        result$p <- test$p.value
    }
    result
}

# Extra columns on jmv's own Levene table, as in ttestis.b.R (see there why not
# a table of our own).
bartlettInit <- function(table, tr) {
    # already added by the other copy, with jmvplus and the combo both installed
    if ("bartlettChi" %in% names(table$columns))
        return()

    table$setTitle(tr("Homogeneity of Variances Test"))
    for (name in c("F", "df1", "df2", "p"))
        table$getColumn(name)$setSuperTitle(tr("Levene's"))

    title <- tr("Bartlett's")
    table$addColumn(name = "bartlettChi", title = "\u03C7\u00B2", superTitle = title, type = "number")
    table$addColumn(name = "bartlettDf", title = "df", superTitle = title, type = "integer")
    table$addColumn(name = "bartlettP", title = "p", superTitle = title, type = "number", format = "zto,pvalue")
}

bartlettFill <- function(table, rowNo, test, tr) {
    table$setRow(rowNo = rowNo, values = list(
        bartlettChi = test$chi, bartlettDf = test$df, bartlettP = test$p
    ))

    if (identical(test$problem, "groups"))
        note <- tr("Bartlett's test needs at least two groups with two or more observations")
    else if (identical(test$problem, "variance"))
        note <- tr("Bartlett's test is undefined when a group has zero variance")
    else if (test$dropped > 0)
        note <- jmvcore::format(
            tr("Groups with a single observation left out of Bartlett's test: {n}"), n = test$dropped)
    else
        return()

    table$addFootnote(rowNo = rowNo, "bartlettChi", note)
}
