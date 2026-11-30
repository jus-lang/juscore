type pos = { line : int; col : int }
type span = { file : string; start : pos; stop : pos }

let compare_pos a b =
  match Int.compare a.line b.line with 0 -> Int.compare a.col b.col | c -> c

let merge a b =
  if not (String.equal a.file b.file) then invalid_arg "Loc.merge";
  let start = if compare_pos a.start b.start <= 0 then a.start else b.start in
  let stop = if compare_pos a.stop b.stop >= 0 then a.stop else b.stop in
  { file = a.file; start; stop }
