/-
The verified model as an executable, used as the oracle in differential tests.

Protocol, one request per line on stdin and one response per line on stdout:

  request:   <productPrice> <shipping> [P<percent> | A<cents>]...
  response:  <discount> <productTotal> <shipping> <total>

Example: `10000 500 P40 A300` answers `4300 5700 500 6200`.
-/
import Checkout.Model

open Checkout

def parseCoupon (token : String) : Except String Coupon := do
  let value := (token.drop 1).toString
  let some n := value.toInt? | throw s!"bad coupon value: {token}"
  if token.startsWith "P" then
    return .percentOff n
  else if token.startsWith "A" then
    return .amountOff n
  else
    throw s!"bad coupon kind: {token}"

def answer (line : String) : Except String String := do
  let tokens := (line.splitOn " ").filter (· ≠ "")
  let price :: shipping :: coupons := tokens | throw "expected: <price> <shipping> [coupon]..."
  let some price := price.toInt? | throw s!"bad price: {price}"
  let some shipping := shipping.toInt? | throw s!"bad shipping: {shipping}"
  let coupons ← coupons.mapM parseCoupon
  let r := checkout { productPrice := price, shipping := shipping } coupons
  return s!"{r.discount} {r.productTotal} {r.shipping} {r.total}"

partial def main : IO Unit := do
  let stdin ← IO.getStdin
  let stdout ← IO.getStdout
  let rec loop : IO Unit := do
    let line ← stdin.getLine
    if line.isEmpty then
      return
    match answer line.trimAscii.toString with
    | .ok response => stdout.putStrLn response
    | .error message => stdout.putStrLn s!"error: {message}"
    stdout.flush
    loop
  loop
