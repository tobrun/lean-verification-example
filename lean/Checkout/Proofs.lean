/-
AGENT-OWNED PROOFS.

Proves that the model in `Model.lean` satisfies the human-approved invariants
in `Spec.lean`. Lean checks every step at build time.
-/
import Checkout.Model

namespace Checkout

/--
The core fact everything else follows from: whatever the coupons ask for, the
granted discount lies between zero and half the product price.
-/
theorem discount_bounds (o : Order) (cs : List Coupon) (h : o.Valid) :
    0 ≤ (checkout o cs).discount ∧ 2 * (checkout o cs).discount ≤ o.productPrice := by
  obtain ⟨hPrice, _⟩ := h
  simp only [checkout, maxDiscount]
  omega

/-- The model satisfies every approved invariant. -/
theorem checkout_meets_spec : Approved checkout where
  accounting o cs _ := ⟨rfl, rfl⟩
  total_nonneg o cs h := by
    have ⟨_, hCap⟩ := discount_bounds o cs h
    obtain ⟨hPrice, hShipping⟩ := h
    show 0 ≤ o.productPrice - (checkout o cs).discount + o.shipping
    omega
  discount_cap o cs h := (discount_bounds o cs h).2
  shipping_untouched _ _ _ := rfl
  discount_nonneg o cs h := (discount_bounds o cs h).1

end Checkout
