type renderer = {
  name : string;
  render : sources:(string -> string option) -> Diagnostic.t list -> string;
}

let all =
  [
    { name = "human"; render = Render_human.render };
    { name = "json"; render = Render_json.render };
  ]

let find name = List.find_opt (fun r -> String.equal r.name name) all
