"""Differential tests: the trust bridge between the proof and production.

The Lean proofs are about the Lean model, not about the Python that ships.
These tests close the gap from the other side: thousands of generated orders
and coupon stacks are priced by both, and the receipts must match exactly.
"""

from hypothesis import find, given, settings
from hypothesis import strategies as st
from hypothesis.errors import NoSuchExample

from checkout import checkout
from strategies import coupon_stacks, orders, realistic_coupon_stacks

EXAMPLES = 5_000


@settings(max_examples=EXAMPLES, deadline=None)
@given(order=orders, coupons=coupon_stacks)
def test_production_matches_the_verified_model(lean_oracle, order, coupons):
    assert checkout(order, coupons) == lean_oracle.checkout(order, coupons)


@settings(max_examples=EXAMPLES, deadline=None)
@given(order=orders, coupons=coupon_stacks)
def test_production_upholds_the_approved_invariants(order, coupons):
    """The invariants from `Spec.lean`, checked directly on the production code."""
    receipt = checkout(order, coupons)
    assert receipt.product_total == order.product_price - receipt.discount
    assert receipt.total == receipt.product_total + receipt.shipping
    assert receipt.total >= 0
    assert 2 * receipt.discount <= order.product_price
    assert receipt.shipping == order.shipping
    assert receipt.discount >= 0


def test_the_harness_catches_the_rejected_first_attempt(lean_oracle, attempt_1):
    """A differential test is only worth having if it can fail.

    The first attempt is a known-bad implementation, so the harness must find
    an input on which it disagrees with the verified model. Only everyday
    coupons are generated here, so the disagreement found is the stacking bug.
    """
    try:
        order, coupons = find(
            st.tuples(orders, realistic_coupon_stacks),
            lambda case: attempt_1.checkout(*case) != lean_oracle.checkout(*case),
        )
    except NoSuchExample:
        raise AssertionError("the differential harness missed a known-bad implementation")
    assert 2 * attempt_1.checkout(order, coupons).discount > order.product_price
