import Flowref.Decoders
import Flowref.Disasm
import Anvil
/-! Round-trip oracle: lean-anvil encodes `mov eax, N` to amd64, Capstone decodes it (flowref's
    `capstoneDecoder`), and flowref's `defOf` must recover `("eax", N)` — a decoder + x86-family
    check against lean-anvil ground truth. -/
open Flowref Capstone

def samples : List UInt32 := [0, 1, 3, 9, 42, 255, 0x1234, 0x80000000, 0xFFFFFFFF]

def main : IO Unit := do
  let mut fails := 0
  for n in samples do
    let bytes : ByteArray := ⟨(Anvil.X64.movImm32 .eax n).toArray⟩
    match (capstoneDecoder.decode .x86 (bytes, 0))[0]? with
    | some i =>
      let got := defOf .x86 i
      let want : Option (String × Int) := some ("eax", Int.ofNat n.toNat)
      if got == want then IO.println s!"ok  {i.mn} {i.ops}  -> defOf {got}"
      else do fails := fails + 1; IO.println s!"FAIL mov eax,{n}: {i.mn} {i.ops} -> defOf {got}, want {want}"
    | none => fails := fails + 1; IO.println s!"FAIL mov eax,{n}: no instruction decoded"
  if fails > 0 then throw (IO.userError s!"{fails} round-trip mismatch(es)")
  else IO.println "round-trip OK: anvil encode -> capstone decode -> flowref defOf recovers ground truth"
