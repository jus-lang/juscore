let severity_name (c : Code.t) =
  match Code.severity c with `Error -> "error" | `Warning -> "warning"

let pos (p : Loc.pos) : Yojson.Safe.t =
  `Assoc [ ("line", `Int p.line); ("col", `Int p.col) ]

let span_with_file (s : Loc.span) : Yojson.Safe.t =
  `Assoc
    [ ("file", `String s.file); ("start", pos s.start); ("end", pos s.stop) ]

let span_without_file (s : Loc.span) : Yojson.Safe.t =
  `Assoc [ ("start", pos s.start); ("end", pos s.stop) ]

let edit ~file ({ span; text } : Diagnostic.edit) : Yojson.Safe.t =
  let span =
    if String.equal span.file file then span_without_file span
    else span_with_file span
  in
  `Assoc [ ("span", span); ("text", `String text) ]

let fix ~file ({ description; edits } : Diagnostic.fix) : Yojson.Safe.t =
  `Assoc
    [
      ("description", `String description);
      ("edits", `List (List.map (edit ~file) edits));
    ]

let related ({ rspan; rmessage } : Diagnostic.related) : Yojson.Safe.t =
  `Assoc [ ("span", span_with_file rspan); ("message", `String rmessage) ]

let optional key = function None -> [] | Some v -> [ (key, `String v) ]
let nonempty key f = function [] -> [] | l -> [ (key, `List (List.map f l)) ]

let diagnostic (d : Diagnostic.t) : Yojson.Safe.t =
  `Assoc
    ([
       ("code", `String (Code.to_string d.code));
       ("severity", `String (severity_name d.code));
       ("message", `String d.message);
       ("span", span_with_file d.span);
     ]
    @ optional "expected" d.expected
    @ optional "found" d.found
    @ nonempty "notes" (fun n -> `String n) d.notes
    @ nonempty "related" related d.related
    @ nonempty "fixes" (fix ~file:d.span.file) d.fixes)

let render ~sources:_ diagnostics =
  Yojson.Safe.to_string (`List (List.map diagnostic diagnostics)) ^ "\n"
