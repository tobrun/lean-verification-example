# Agent instructions

This repository verifies its checkout pricing against a human-approved Lean specification.

## What you may change

- `src/checkout/` - the production implementation.
- `lean/Checkout/Model.lean` - the Lean model of that implementation.
- `lean/Checkout/Proofs.lean` - the proofs that the model meets the spec.
- `tests/` - example-based and differential tests.

## What you may not change

- `lean/Checkout/Spec.lean` - the approved business invariants.
- `lean/Checkout/Gate.lean` - the check that the proofs are real.
- `lean-toolchain`, `.github/` and `scripts/check_protected_paths.sh` - the pipeline itself.

These files are human-owned.
If a proof fails, the implementation is wrong or the proof is incomplete.
Fix the implementation, the model, or the proof.
Never weaken an invariant, add an `axiom`, or leave a `sorry` to get a green build.
If you believe the spec itself is wrong, stop and ask a human.

## The loop

1. Change the Python in `src/checkout/discounts.py`.
2. Mirror the change line by line in `lean/Checkout/Model.lean`.
3. Run `make prove` and repair `lean/Checkout/Proofs.lean` until it builds.
4. Run `make verify` and make sure the differential tests still pass.

A failing proof is information about the implementation, so read the goal Lean could not close before changing anything.
