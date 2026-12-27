///|
async fn main {
  let args = @env.args()
  if args.length() == 2 && (args[1] == "--help" || args[1] == "-h") {
    println("Hudum Audit 0.1.0 — offline Mongolian Unicode diagnostics")
    println("Usage: hudum-audit <UTF-8 text file>")
    println(
      "Reports JSON to stdout; never changes input. Use ./ for paths named --help or --version.",
    )
    return
  }
  if args.length() == 2 && args[1] == "--version" {
    println("0.1.0")
    return
  }
  guard args.length() == 2 else { fail("Usage: hudum-audit <UTF-8 text file>") }
  let input = @utf8.decode(@fs.read_binary(args[1])[:], ignore_bom=false)
  let report = @audit.audit(input)
  println(@json.ToJson::to_json(report).stringify())
}
