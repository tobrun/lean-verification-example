"""Hypothesis strategies for orders and coupons.

Realistic values are mixed with hostile ones: negative coupons, 900% off, and
amounts far beyond 64 bits. The verified model makes no assumption about
coupon values, so neither do the tests.
"""

from hypothesis import strategies as st

from checkout import AmountOff, Coupon, Order, PercentOff

_realistic_cents = st.integers(min_value=0, max_value=500_000)
_any_cents = st.integers(min_value=0, max_value=10**30)

orders: st.SearchStrategy[Order] = st.builds(
    Order,
    product_price=_realistic_cents | _any_cents,
    shipping=_realistic_cents | _any_cents,
)

realistic_coupons: st.SearchStrategy[Coupon] = st.one_of(
    st.builds(PercentOff, st.integers(min_value=0, max_value=100)),
    st.builds(AmountOff, _realistic_cents),
)

hostile_coupons: st.SearchStrategy[Coupon] = st.one_of(
    st.builds(PercentOff, st.integers(min_value=-(10**6), max_value=10**6)),
    st.builds(AmountOff, st.integers(min_value=-(10**30), max_value=10**30)),
)

realistic_coupon_stacks: st.SearchStrategy[list[Coupon]] = st.lists(realistic_coupons, max_size=8)
coupon_stacks: st.SearchStrategy[list[Coupon]] = st.lists(
    realistic_coupons | hostile_coupons, max_size=8
)
