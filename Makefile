.PHONY: verify prove test lint demo-failure

# Everything CI runs: proofs, lint, example tests and differential tests.
verify: prove lint test

# Check the proofs and the gate, and build the oracle executable.
prove:
	lake build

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
