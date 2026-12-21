"""The agent's FIRST attempt, kept for the walkthrough. Do not ship this.

It reads the issue as "no coupon may take more than 50% off" and caps each
coupon individually. Stacking two 40% coupons then takes 80% off.
Its Lean model is `Attempt1/Model.lean`, and `Attempt1/Refutation.lean` proves
that it violates the approved spec.
"""

from collections.abc import Sequence

from checkout.discounts import AmountOff, Coupon, Order, PercentOff, Receipt


def coupon_discount(product_price: int, coupon: Coupon) -> int:
    """The discount of one coupon, capped at 50% of the product price."""
    match coupon:
        case PercentOff(percent):
            raw = product_price * percent // 100
        case AmountOff(cents):
            raw = cents
    return min(max(raw, 0), product_price // 2)


def checkout(order: Order, coupons: Sequence[Coupon]) -> Receipt:
    """Price an order with stacked coupons."""
    requested = sum(coupon_discount(order.product_price, coupon) for coupon in coupons)
    product_total = max(order.product_price - requested, 0)
    return Receipt(
        discount=order.product_price - product_total,
        product_total=product_total,
        shipping=order.shipping,
        total=product_total + order.shipping,
    )
