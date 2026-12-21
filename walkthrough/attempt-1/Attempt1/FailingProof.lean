/-
The agent's first proof attempt. Lean REJECTS this file.

Run `make demo-failure` to see the error. Four of the five invariants go
through, helper lemmas included. The 50% cap does not: once the per-coupon discounts are summed,
nothing bounds the sum by half the product price, and Lean says so.
-/
import Attempt1.Model

namespace Attempt1
open Checkout

/-- Each individual coupon is capped. This part is true, and Lean accepts it. -/
theorem couponDiscount_le (price : Int) (c : Coupon) (_ : 0 ≤ price) :
    2 * couponDiscount price c ≤ price := by
  cases c <;> simp only [couponDiscount] <;> omega

/-- Stacked coupons never add up to a negative discount. Also true, also accepted. -/
theorem requested_nonneg (price : Int) (cs : List Coupon) (h : 0 ≤ price) :
    0 ≤ (cs.map (couponDiscount price)).sum := by
  induction cs with
  | nil => simp
  | cons c cs ih =>
    have : 0 ≤ couponDiscount price c := by
      cases c <;> simp only [couponDiscount] <;> omega
    simp only [List.map_cons, List.sum_cons]
    omega

theorem checkout_meets_spec : Approved checkout where
  accounting o cs _ := by
    refine ⟨?_, rfl⟩
    simp only [checkout]
    omega
  total_nonneg o cs h := by
    obtain ⟨_, _⟩ := h
    simp only [checkout]
    omega
  shipping_untouched _ _ _ := rfl
  discount_nonneg o cs h := by
    obtain ⟨hPrice, _⟩ := h
    have := requested_nonneg o.productPrice cs hPrice
    simp only [checkout]
    omega
  discount_cap o cs h := by
    obtain ⟨_, _⟩ := h
    simp only [checkout]
    -- Stuck: the goal is about the SUM of the coupon discounts, and the only
    -- fact available, `couponDiscount_le`, is about ONE coupon.
    omega

end Attempt1
