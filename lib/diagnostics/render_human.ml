let severity_name (c : Code.t) =
  match Code.severity c with `Error -> "error" | `Warning -> "warning"

let block (d : Diagnostic.t) =
  Printf.sprintf "%s[%s]: %s\n  --> %s:%d:%d\n" (severity_name d.code)
    (Code.to_string d.code) d.message d.span.file d.span.start.line
    d.span.start.col

let render ~sources:_ diagnostics =
  String.concat "" (List.map block diagnostics)
