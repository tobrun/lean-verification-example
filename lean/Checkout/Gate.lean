/-
HUMAN-OWNED VERIFICATION GATE - protected by CODEOWNERS.

This is what CI actually checks. The build fails unless:

1. `Checkout.checkout` is proven to satisfy `Checkout.Approved`, and
2. that proof rests only on Lean's three standard axioms.

Point 2 closes the loopholes an agent could use to fake a proof: `sorry`
(a placeholder Lean accepts with a mere warning), a custom `axiom`, or
`native_decide` all show up as extra axioms and are rejected here.
-/
import Lean
import Checkout.Proofs

open Lean Elab Command in
/-- Fail the build if the given theorem depends on anything but the standard axioms. -/
elab "#assert_standard_axioms " id:ident : command => do
  let name ← liftCoreM <| realizeGlobalConstNoOverloadWithInfo id
  let allowed := [``propext, ``Classical.choice, ``Quot.sound]
  let offending := (← collectAxioms name).toList.filter (!allowed.contains ·)
  unless offending.isEmpty do
    throwError "{name} is not a real proof, it depends on: {offending}"

/-- The gate: the shipped model meets the approved spec. -/
theorem gate : Checkout.Approved Checkout.checkout :=
  Checkout.checkout_meets_spec

#assert_standard_axioms gate
