type c = { mutable reversed : Diagnostic.t list }

let create () = { reversed = [] }
let report c d = c.reversed <- d :: c.reversed

let compare_key (a : Diagnostic.t) (b : Diagnostic.t) =
  let by_file = String.compare a.span.file b.span.file in
  if by_file <> 0 then by_file
  else
    let by_line = Int.compare a.span.start.line b.span.start.line in
    if by_line <> 0 then by_line
    else
      let by_col = Int.compare a.span.start.col b.span.start.col in
      if by_col <> 0 then by_col
      else String.compare (Code.to_string a.code) (Code.to_string b.code)

let to_list c = List.stable_sort compare_key (List.rev c.reversed)
