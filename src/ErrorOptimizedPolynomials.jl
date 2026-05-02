"""
    ErrorOptimizedPolynomials

Polynomial approximations that optimise both approximation errors and
finite-precision evaluation errors, implementing the algorithms of:

> J. Sarnoff, "Error-Optimised Polynomial Approximation for Hardware-Level
> Function Evaluation", 2024.

The package provides:

* `horner_scheme`, `fma_horner_scheme`, `estrin_scheme`, `fma_estrin_scheme` —
  pre-built `EvalScheme` objects for the most common evaluation strategies.
* `build_eval_scheme`, `lin_eval_error` — build custom schemes from symbolic
  round-trip error expressions.
* `eval_approx_optimize` (absolute mode), `eval_approx_optimize_relative`,
  `eval_approx_optimize_relative_zero` — the core optimisation driver.
* `approximate`, `approximate_abs`, `approximate_rel`,
  `approximate_abs_budget`, `approximate_rel_budget` — adaptive piecewise
  approximation.
* `provide_source`, `provide`, `provide_file` — generate standalone Julia
  evaluation code from an approximation result.

# Julia version
Requires Julia ≥ 1.12.

# Basic usage
```julia
using ErrorOptimizedPolynomials

# Build a Horner evaluation scheme for degree-4 polynomials.
scheme = horner_scheme(4)

# Optimise: find the degree-4 polynomial p minimising
#   max_{t ∈ [-1,1]}  |sin(t) - p(t)|  +  evaluation_error_bound(p, t)
result = eval_approx_optimize(sin, 4, (-1.0, 1.0), scheme)
println("Verified total error: ", result.total_error)
println("Polynomial: ", result.poly)

# Adaptive piecewise approximation.
pa = approximate(sin, (-π, π); target=1e-8, n=5, scheme=horner_scheme(5))
println(pa)
```
"""
module ErrorOptimizedPolynomials

# ---------------------------------------------------------------------------
# Dependencies
# ---------------------------------------------------------------------------
using ArgCheck: @argcheck
using LinearAlgebra: dot
using LinearSolve
using Optim
using Polynomials
using Printf

# ---------------------------------------------------------------------------
# Includes — ordered so that each file sees only previously defined symbols
# ---------------------------------------------------------------------------

# Core types and utilities
include("core/types.jl")
include("core/numerics.jl")
include("core/constraints.jl")
include("core/linear_solve_backend.jl")

# Evaluation-error analysis
include("schemes/eval_error.jl")
include("schemes/horner.jl")
include("schemes/estrin.jl")

# Exchange algorithm components
include("exchange/search.jl")
include("exchange/init_points.jl")
include("exchange/solve_primal.jl")
include("exchange/find_new_index.jl")
include("exchange/exchange.jl")
include("exchange/driver.jl")

# Adaptive piecewise approximation
include("piecewise/approximate.jl")

# Source generation
include("provide.jl")

# High-level interface
include("interface.jl")

# ---------------------------------------------------------------------------
# Exports — `using ErrorOptimizedPolynomials` brings these into scope.
#
# Stable high-level API (the only intentionally exported symbols):
#   - High-level fit interface
#   - Evaluation-scheme builders (named schemes users actually build)
#   - Code generation
#
# Expert / internal API (accessible via qualified import but NOT exported):
#   - eval_approx_optimize* drivers
#   - approximate_abs*, approximate_rel*, approximate_abs_budget*,
#     approximate_rel_budget*
#   - exchange, init_points, solve_primal, find_new_index
#   - Types: Index, EvalScheme, OptimResult, ResultBasis, GridSearch, …
#   - Helpers: basis_info, solution_coefficients, monomial_dot, …
# ---------------------------------------------------------------------------

# High-level stable interface
export approxfit, fit_abs, fit_rel, recommend_parameters, plan_fit
export ObjectiveSpec, ComplexitySpec, PrecisionSpec, SearchSpec, FitPlan
export FitParameters, Approximation
export error_bound, coeff_count, is_piecewise, pieces

# Evaluation-scheme builders (users construct these by name)
export horner_scheme, fma_horner_scheme
export estrin_scheme, fma_estrin_scheme
export horner_eval, fma_horner_eval, estrin_eval, fma_estrin_eval

# Code generation
export provide_source, provide, provide_file

end  # module ErrorOptimizedPolynomials
