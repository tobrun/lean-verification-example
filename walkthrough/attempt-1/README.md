# Attempt 1: capping each coupon

This is the agent's first implementation, preserved to show the self-correction step.
Nothing here ships.

- `discounts.py` - the Python the agent wrote first.
- `Attempt1/Model.lean` - its Lean model.
- `Attempt1/FailingProof.lean` - the proof attempt Lean rejects. Run `make demo-failure` from the repository root.
- `Attempt1/Refutation.lean` - a machine-checked proof that this attempt violates the approved spec.

The bug: each coupon is capped at 50% of the product price, but the sum of the coupons is not.
An order of 100.00 with two 40% coupons gets 80.00 off.
