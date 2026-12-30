# jmvplus

`jmvplus` extends jamovi's built-in Descriptives analysis with the coefficient
of variation (CV), reported as a percentage when `Std. deviation` is selected.

It also adds the classical Fisher-Snedecor F-test to the Independent Samples
T-Test's `Homogeneity test` table, shown alongside Levene's test on the same
row when `Homogeneity test` is selected.

And it adds Bartlett's test to the `Homogeneity test` table of ANOVA and One-Way
ANOVA, alongside Levene's. Groups with a single observation are left out of it,
with a footnote.
