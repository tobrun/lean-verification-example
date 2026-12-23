.PHONY: verify prove test lint demo-failure

# Everything CI runs: proofs, lint, example tests and differential tests.
verify: prove lint test

# Check the proofs and the gate, and build the oracle executable. Then replay the proofs in Lean's
# kernel, which catches proofs that never went through it. One process per module, because
# leanchecker 4.36.0 crashed on several at once.
prove:
	lake build
	printf '%s\n' Checkout.Spec Checkout.Model Checkout.Proofs Checkout.Gate \
		| xargs -n1 -P4 lake env leanchecker

# Run the example-based and differential tests (needs the oracle from `prove`).
test: prove
	uv run pytest

lint:
	uv run ruff check .
	uv run ruff format --check .

# Walkthrough: show Lean rejecting the agent's first proof attempt.
demo-failure:
	@if lake build Attempt1FailingProof; then \
		echo "unexpected: the first attempt was accepted"; exit 1; \
	else \
		echo; echo "Lean rejected the first attempt, as expected."; \
	fi
