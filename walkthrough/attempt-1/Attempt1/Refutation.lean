/-
Why the first proof attempt could never succeed.

A failed proof only says "not proven yet". This file settles the question: it
is a machine-checked proof that the first attempt VIOLATES the approved spec,
with a concrete order as the witness.
-/
import Attempt1.Model

namespace Attempt1
open Checkout

/-- A 100.00 order with 5.00 shipping. -/
def witnessOrder : Order := { productPrice := 10000, shipping := 500 }

/-- Two coupons that are each individually fine: 40% off, twice. -/
def witnessCoupons : List Coupon := [.percentOff 40, .percentOff 40]

/-- Stacked, they take 80.00 off a 100.00 order. -/
example : (checkout witnessOrder witnessCoupons).discount = 8000 := by decide

/-- The first attempt does not satisfy the approved invariants. -/
theorem checkout_violates_spec : ¬ Approved checkout := by
  intro h
  have hCap := h.discount_cap witnessOrder witnessCoupons (by decide)
  revert hCap
  decide

end Attempt1
