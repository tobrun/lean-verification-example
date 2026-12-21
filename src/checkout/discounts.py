"""Coupon stacking at checkout.

This is the production implementation. Its behavior is modeled line by line in
`lean/Checkout/Model.lean`, where it is proven to satisfy the approved
invariants in `lean/Checkout/Spec.lean`. Change the two together: the
differential tests fail when they drift apart.

All money is in integer cents.
"""

from collections.abc import Sequence
from dataclasses import dataclass


@dataclass(frozen=True)
class Order:
    """What the customer is buying, before any coupon is applied."""

    product_price: int
    shipping: int

    def __post_init__(self) -> None:
        if self.product_price < 0:
            raise ValueError("product_price must not be negative")
        if self.shipping < 0:
            raise ValueError("shipping must not be negative")


@dataclass(frozen=True)
class PercentOff:
    """A percentage off the product price, for example `PercentOff(20)`."""

    percent: int


@dataclass(frozen=True)
class AmountOff:
    """A fixed amount off the product price, in cents."""

    cents: int


type Coupon = PercentOff | AmountOff


@dataclass(frozen=True)
class Receipt:
    """What the customer is charged."""

    discount: int
    product_total: int
    shipping: int
    total: int


def coupon_value(product_price: int, coupon: Coupon) -> int:
    """What a single coupon asks for, before any limit is applied."""
    match coupon:
        case PercentOff(percent):
            return product_price * percent // 100
        case AmountOff(cents):
            return cents


def requested_discount(product_price: int, coupons: Sequence[Coupon]) -> int:
    """The combined discount all coupons ask for, before any limit is applied."""
    return sum(coupon_value(product_price, coupon) for coupon in coupons)


def max_discount(product_price: int) -> int:
    """The largest discount an order may receive: 50% of the product price."""
    return product_price // 2


def checkout(order: Order, coupons: Sequence[Coupon]) -> Receipt:
    """Price an order with stacked coupons."""
    requested = requested_discount(order.product_price, coupons)
    discount = min(max(requested, 0), max_discount(order.product_price))
    product_total = order.product_price - discount
    return Receipt(
        discount=discount,
        product_total=product_total,
        shipping=order.shipping,
        total=product_total + order.shipping,
    )
