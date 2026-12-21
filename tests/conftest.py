"""Shared test fixtures: the verified Lean model, running as an oracle process."""

import importlib.util
import subprocess
from collections.abc import Iterator, Sequence
from pathlib import Path
from types import ModuleType

import pytest

from checkout import AmountOff, Coupon, Order, PercentOff, Receipt

REPO_ROOT = Path(__file__).resolve().parent.parent
ORACLE_BINARY = REPO_ROOT / ".lake" / "build" / "bin" / "oracle"


class LeanOracle:
    """Asks the compiled Lean model what a checkout should cost."""

    def __init__(self, binary: Path) -> None:
        self._process = subprocess.Popen(
            [str(binary)],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            text=True,
        )

    def checkout(self, order: Order, coupons: Sequence[Coupon]) -> Receipt:
        assert self._process.stdin is not None and self._process.stdout is not None
        self._process.stdin.write(_encode(order, coupons) + "\n")
        self._process.stdin.flush()
        response = self._process.stdout.readline().strip()
        if not response or response.startswith("error:"):
            raise RuntimeError(f"Lean oracle failed: {response or 'no response'}")
        discount, product_total, shipping, total = (int(field) for field in response.split())
        return Receipt(discount, product_total, shipping, total)

    def close(self) -> None:
        assert self._process.stdin is not None
        self._process.stdin.close()
        self._process.wait(timeout=10)


def _encode(order: Order, coupons: Sequence[Coupon]) -> str:
    tokens = [str(order.product_price), str(order.shipping)]
    for coupon in coupons:
        match coupon:
            case PercentOff(percent):
                tokens.append(f"P{percent}")
            case AmountOff(cents):
                tokens.append(f"A{cents}")
    return " ".join(tokens)


@pytest.fixture(scope="session")
def lean_oracle() -> Iterator[LeanOracle]:
    if not ORACLE_BINARY.exists():
        pytest.fail(f"{ORACLE_BINARY} not found, run `lake build` first", pytrace=False)
    oracle = LeanOracle(ORACLE_BINARY)
    yield oracle
    oracle.close()


@pytest.fixture(scope="session")
def attempt_1() -> ModuleType:
    """The agent's rejected first attempt, loaded from the walkthrough."""
    path = REPO_ROOT / "walkthrough" / "attempt-1" / "discounts.py"
    spec = importlib.util.spec_from_file_location("attempt_1_discounts", path)
    assert spec is not None and spec.loader is not None
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module
