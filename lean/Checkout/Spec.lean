/-
HUMAN-OWNED SPECIFICATION - protected by CODEOWNERS.

This file is the approved, mathematical statement of what "correct" means for
coupon stacking at checkout. It is the translation of the GitHub issue in
`docs/issue.md` into precise properties.

Agents may change how the discount is computed (`Model.lean`) and how the
properties are proven (`Proofs.lean`). They may not change this file to make an
implementation pass. Any edit here requires human review.

All money is in integer cents.
-/
namespace Checkout

/-- What the customer is buying, before any coupon is applied. -/
structure Order where
  /-- Price of the products in the cart, in cents. -/
  productPrice : Int
  /-- Shipping cost, in cents. -/
  shipping : Int
  deriving Repr, DecidableEq

/-- A well-formed order has no negative amounts. -/
def Order.Valid (o : Order) : Prop :=
  0 ≤ o.productPrice ∧ 0 ≤ o.shipping

instance (o : Order) : Decidable o.Valid :=
  inferInstanceAs (Decidable (_ ∧ _))

/--
A discount coupon.
The values are deliberately unconstrained: the properties below must hold even
for nonsensical coupons such as 900% off or a negative amount.
-/
inductive Coupon where
  /-- A percentage off the product price, for example `percentOff 20`. -/
  | percentOff (percent : Int)
  /-- A fixed amount off the product price, in cents. -/
  | amountOff (cents : Int)
  deriving Repr, DecidableEq

/-- What the customer is charged. -/
structure Receipt where
  /-- Total discount granted across all stacked coupons, in cents. -/
  discount : Int
  /-- What is charged for the products, in cents. -/
  productTotal : Int
  /-- What is charged for shipping, in cents. -/
  shipping : Int
  /-- The order total, in cents. -/
  total : Int
  deriving Repr, DecidableEq

/--
The approved business invariants.

`Approved checkout` says that the pricing function `checkout` respects every
rule below, for every valid order and every possible list of coupons.
-/
structure Approved (checkout : Order → List Coupon → Receipt) : Prop where
  /-- The receipt adds up: the reported discount is the discount actually applied. -/
  accounting : ∀ (o : Order) (cs : List Coupon), o.Valid →
    (checkout o cs).productTotal = o.productPrice - (checkout o cs).discount ∧
    (checkout o cs).total = (checkout o cs).productTotal + (checkout o cs).shipping
  /-- Issue rule 1: discounts never result in a negative order total. -/
  total_nonneg : ∀ (o : Order) (cs : List Coupon), o.Valid →
    0 ≤ (checkout o cs).total
  /-- Issue rule 2: the combined discount never exceeds 50% of the product price. -/
  discount_cap : ∀ (o : Order) (cs : List Coupon), o.Valid →
    2 * (checkout o cs).discount ≤ o.productPrice
  /-- Issue rule 3: discounts never apply to shipping costs. -/
  shipping_untouched : ∀ (o : Order) (cs : List Coupon), o.Valid →
    (checkout o cs).shipping = o.shipping
  /-- Added during spec review: a coupon never makes an order more expensive. -/
  discount_nonneg : ∀ (o : Order) (cs : List Coupon), o.Valid →
    0 ≤ (checkout o cs).discount

end Checkout
