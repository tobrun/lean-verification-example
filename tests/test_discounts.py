"""Example-based tests: the behavior the business expects, case by case.

The Lean proofs say what must never happen. These tests pin down what should
happen, which the invariants alone do not: a checkout that ignored every
coupon would satisfy all of them.
"""

import pytest

from checkout import AmountOff, Order, PercentOff, Receipt, checkout


def test_no_coupons_charges_full_price():
    assert checkout(Order(10_000, 500), []) == Receipt(0, 10_000, 500, 10_500)


def test_single_percent_coupon():
    assert checkout(Order(10_000, 500), [PercentOff(20)]) == Receipt(2_000, 8_000, 500, 8_500)


def test_single_amount_coupon():
    assert checkout(Order(10_000, 500), [AmountOff(1_500)]) == Receipt(1_500, 8_500, 500, 9_000)


def test_coupons_stack():
    receipt = checkout(Order(10_000, 500), [PercentOff(20), AmountOff(1_500), PercentOff(10)])
    assert receipt == Receipt(4_500, 5_500, 500, 6_000)


def test_percent_coupons_apply_to_the_original_price():
    # 10% + 10% is 20% of the original price, not 19% compounded.
    assert checkout(Order(10_000, 0), [PercentOff(10), PercentOff(10)]).discount == 2_000


def test_stacked_coupons_are_capped_at_half_the_product_price():
    # The bug from the first attempt: two coupons that are each within the cap.
    receipt = checkout(Order(10_000, 500), [PercentOff(40), PercentOff(40)])
    assert receipt == Receipt(5_000, 5_000, 500, 5_500)


def test_cap_rounds_in_the_merchants_favor():
    # Half of 9.99 is 4.995, and the cap must not exceed it.
    assert checkout(Order(999, 0), [PercentOff(100)]).discount == 499


def test_shipping_is_never_discounted():
    assert checkout(Order(1_000, 2_500), [AmountOff(50_000)]) == Receipt(500, 500, 2_500, 3_000)


def test_free_order_stays_free():
    assert checkout(Order(0, 500), [PercentOff(50), AmountOff(100)]) == Receipt(0, 0, 500, 500)


def test_negative_coupons_never_raise_the_price():
    assert checkout(Order(10_000, 500), [AmountOff(-3_000)]) == Receipt(0, 10_000, 500, 10_500)


@pytest.mark.parametrize("order", [(-1, 0), (0, -1)])
def test_negative_orders_are_rejected(order):
    with pytest.raises(ValueError):
        Order(*order)
