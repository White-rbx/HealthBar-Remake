# Pre.45.15 — Mathematical function plots

Use a function series on a Cartesian graph, with explicit domain and a bounded JSON expression. The evaluator supports arithmetic, powers, logarithms, exponential, trigonometric, absolute value and square root operations. Numeric state or derived IDs can drive parameters, and multiple functions can share one plot. Native Math accepts a formula in the graph caption.

No source language or execution API enters the evaluator. Invalid arity, undeclared references, excessive depth and nonfinite results are rejected or shown as gaps, depending on whether the problem occurs during validation or evaluation. Conservative interval checks leave a gap when a sampling interval could contain a singularity. This can hide a small additional interval around a discontinuity. Sampling changes display resolution only.

The production example passes marker extraction, validation and mocked rendering. Automated checks cover arithmetic, exact values, an off-grid rational pole, multiple potential crossings, nonfinite or invalid domains, invalid expression references, and Thai prompt routing. On mobile and PC, vary a quadratic coefficient and compare separate series against known points. Check that rational and tangent plots show gaps and a logarithmic curve omits negative X.
