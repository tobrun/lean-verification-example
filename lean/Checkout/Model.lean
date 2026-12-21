/-
AGENT-OWNED MODEL.

A line-by-line Lean model of `src/checkout/discounts.py`.
Keep the two in sync: the differential tests in `tests/test_differential.py`
compare them on thousands of generated inputs.
-/
import Checkout.Spec

namespace Checkout

/--
What a single coupon asks for, before any limit is applied.
`/` on `Int` rounds toward negative infinity for a positive divisor, exactly
like `//` in Python.
-/
def couponValue (productPrice : Int) : Coupon → Int
  | .percentOff percent => productPrice * percent / 100
  | .amountOff cents => cents

/-- The combined discount all coupons ask for, before any limit is applied. -/
def requestedDiscount (productPrice : Int) (coupons : List Coupon) : Int :=
  (coupons.map (couponValue productPrice)).sum

/-- The largest discount an order may receive: 50% of the product price. -/
def maxDiscount (productPrice : Int) : Int :=
  productPrice / 2

/-- Price an order with stacked coupons. -/
def checkout (o : Order) (coupons : List Coupon) : Receipt :=
  let requested := requestedDiscount o.productPrice coupons
  let discount := min (max requested 0) (maxDiscount o.productPrice)
  let productTotal := o.productPrice - discount
  { discount := discount
    productTotal := productTotal
    shipping := o.shipping
    total := productTotal + o.shipping }

end Checkout
