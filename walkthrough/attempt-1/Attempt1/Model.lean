/-
The agent's FIRST attempt, kept for the walkthrough.

It reads the issue as "no coupon may take more than 50% off" and caps each
coupon individually. Model of `walkthrough/attempt-1/discounts.py`.
-/
import Checkout.Spec

namespace Attempt1
open Checkout

/-- The discount of one coupon, capped at 50% of the product price. -/
def couponDiscount (productPrice : Int) : Coupon → Int
  | .percentOff percent => min (max (productPrice * percent / 100) 0) (productPrice / 2)
  | .amountOff cents => min (max cents 0) (productPrice / 2)

/-- Price an order with stacked coupons. -/
def checkout (o : Order) (coupons : List Coupon) : Receipt :=
  let requested := (coupons.map (couponDiscount o.productPrice)).sum
  let productTotal := max (o.productPrice - requested) 0
  { discount := o.productPrice - productTotal
    productTotal := productTotal
    shipping := o.shipping
    total := productTotal + o.shipping }

end Attempt1
