# Lean verification in an agentic engineering loop

A small, runnable example of formal verification as the check on an AI coding agent.

The agent implements a feature in Python.
A human-approved Lean specification says what "correct" means.
The agent has to prove its implementation meets that specification, and it cannot edit the specification to make the proof pass.

## The scenario

The coding agent is handed this issue (`docs/issue.md`):

> Add support for stacking multiple discount coupons during checkout.
> Discounts can be combined, but they must never result in a negative order total, exceed 50% of the original product price, or apply to shipping costs.

## The loop

| Step | Who | What | Where |
| --- | --- | --- | --- |
| 1. Specification | Human | Translate the issue into invariants and approve them | `lean/Checkout/Spec.lean` |
| 2. Implementation | Agent | Implement coupon stacking in the Python codebase | `src/checkout/discounts.py` |
| 3. Formal verification | Agent | Model the implementation in Lean and prove the invariants | `lean/Checkout/Model.lean`, `lean/Checkout/Proofs.lean` |
| 4. Self-correction | Agent | A proof fails, so fix the implementation and the model | `walkthrough/attempt-1/` |
| 5. Differential testing | CI | Compare production against the verified model on thousands of inputs | `tests/test_differential.py` |
| 6. Continuous verification | CI | Every future change goes through the same pipeline | `.github/workflows/verify.yml` |

## Run it

You need [elan](https://github.com/leanprover/elan) for Lean and [uv](https://docs.astral.sh/uv/) for Python.

```sh
make verify         # proofs, lint, example tests, differential tests
make demo-failure   # watch Lean reject the agent's first attempt
```

## Step 1: the human writes the spec

`lean/Checkout/Spec.lean` defines `Approved`, a property of any pricing function.
It holds when the function respects five rules for every valid order and every possible list of coupons.

```lean
structure Approved (checkout : Order → List Coupon → Receipt) : Prop where
  accounting : ...          -- the receipt adds up
  total_nonneg : ...        -- issue rule 1: never a negative total
  discount_cap : ∀ (o : Order) (cs : List Coupon), o.Valid →
    2 * (checkout o cs).discount ≤ o.productPrice   -- issue rule 2: at most 50% off
  shipping_untouched : ...  -- issue rule 3: shipping is never discounted
  discount_nonneg : ...     -- a coupon never makes an order more expensive
```

The issue lists three rules and the spec has five.
Writing the spec surfaced two things the issue left unsaid.
Without `accounting`, an implementation could report a small discount while applying a large one.
Without `discount_nonneg`, a coupon with a negative value could raise the price.
This is the part of the work that stays with the engineer: deciding what correct means.

Coupon values are deliberately unconstrained.
The rules must hold for a 900% coupon and for a coupon worth minus five dollars.

## Step 2 and 3: the agent implements and proves

The production code is ordinary Python:

```python
def checkout(order: Order, coupons: Sequence[Coupon]) -> Receipt:
    requested = requested_discount(order.product_price, coupons)
    discount = min(max(requested, 0), max_discount(order.product_price))
    product_total = order.product_price - discount
    ...
```

`lean/Checkout/Model.lean` mirrors it line by line:

```lean
def checkout (o : Order) (coupons : List Coupon) : Receipt :=
  let requested := requestedDiscount o.productPrice coupons
  let discount := min (max requested 0) (maxDiscount o.productPrice)
  let productTotal := o.productPrice - discount
  ...
```

`lean/Checkout/Proofs.lean` proves `Approved checkout`.
Lean checks every step when the project builds.

## Step 4: the proof that failed

The agent did not get there on the first try.
Its first implementation, kept in `walkthrough/attempt-1/`, read "must not exceed 50%" as a limit on each coupon:

```python
def coupon_discount(product_price: int, coupon: Coupon) -> int:
    ...
    return min(max(raw, 0), product_price // 2)
```

Every example the agent thought to test passed.
Four of the five invariants were proven.
The fifth was not, and `make demo-failure` shows what Lean said:

```text
error: Attempt1/FailingProof.lean:49:4: omega could not prove the goal:
a possible counterexample may satisfy the constraints
  a ≥ 1
  a - c ≤ 0
where
 a := o.productPrice
 c := (List.map (couponDiscount o.productPrice) cs).sum
```

In words: nothing stops the sum of the coupon discounts from reaching the full product price.
Two 40% coupons are each within the limit and together take 80% off.

`walkthrough/attempt-1/Attempt1/Refutation.lean` goes one step further than a failed proof.
It is a machine-checked proof that the first attempt violates the spec, with that exact order as the witness.

The fix is to cap the combined discount instead of each coupon, which is what `src/checkout/discounts.py` does today.

## Step 5: differential testing

The proof is about the Lean model.
What ships is the Python.
`tests/test_differential.py` connects the two.

The Lean model is compiled to a native executable (`lean/Oracle.lean`).
Hypothesis generates 5,000 orders and coupon stacks per run, including hostile ones, and the Python receipt must equal the Lean receipt exactly.

A second test feeds the rejected first attempt through the same harness and requires the harness to catch it.
A differential test that cannot fail proves nothing.

## Step 6: the agent cannot move the goalposts

The value of the whole setup depends on one boundary: the agent owns the implementation, the human owns the definition of correct.
Four mechanisms hold that boundary.

- **The gate.**
  `lean/Checkout/Gate.lean` fails the build unless `Approved checkout` is proven using only Lean's standard axioms.
  That rejects `sorry`, custom axioms and `native_decide`, the ways to make an unfinished proof look finished.
- **The kernel replay.**
  CI and `make prove` run `leanchecker`, which checks the compiled proofs again in Lean's kernel.
  That rejects a proof that skipped the kernel with `debug.skipKernelTC`, which the gate alone accepts.
- **Code ownership.**
  `.github/CODEOWNERS` assigns the spec, the gate, the toolchain pin and the CI configuration to a human.
  With a branch protection rule that requires code owner review, an agent cannot merge a change to them.
- **The spec guard.**
  The `spec-guard` CI job fails any pull request that touches those files until a maintainer applies the `spec-change-approved` label.

`AGENTS.md` tells agents the same thing in plain language, but the enforcement does not rely on the agent following instructions.

## What this does and does not guarantee

**Proven, for every possible input:** the Lean model satisfies the five invariants.

**Tested, on thousands of inputs per run:** the Python implementation behaves like the Lean model.

**Trusted, not checked:**

- The spec says what the business actually wants.
  A wrong spec is proven just as rigorously as a right one.
- The Lean kernel, the Lean compiler and the Python interpreter are correct.
- The model stays a faithful mirror of the Python.
  Differential testing gives strong evidence for this, not a proof.

Two more limits are worth knowing.

The invariants are safety properties: they say what must never happen.
A checkout that ignored every coupon would satisfy all five.
What should happen is pinned down by the example tests in `tests/test_discounts.py`.

The spec is silent wherever the invariants do not reach.
The two attempts treat a negative coupon differently when it is stacked with a positive one, and the differential harness flags that immediately.
Neither behavior violates an invariant, so which one is right is a product decision, not something the proof can answer.

## Layout

```text
lean/Checkout/Spec.lean      human-owned   the approved invariants
lean/Checkout/Gate.lean      human-owned   rejects fake proofs
lean/Checkout/Model.lean     agent-owned   Lean model of the Python
lean/Checkout/Proofs.lean    agent-owned   proof that the model meets the spec
lean/Oracle.lean                           the model as an executable, for tests
src/checkout/discounts.py    agent-owned   the production implementation
tests/                                     example and differential tests
walkthrough/attempt-1/                     the rejected first attempt
```
