
import std/[algorithm, os]

proc testFiles(): seq[string] =
  for kind, path in walkDir("tests"):
    if kind == pcFile:
      let t = path.splitFile
      if t.name[0] == 't' and t.ext == ".nim":
        result.add path
  result.sort()
task t, "t": echo testFiles()

proc runJs*(node, args: string, define = node) =
  for testFile in testFiles():
    let tup = testFile.splitFile
    let
      name = tup.name
      dir = tup.dir
    let output =  dir / (name & '.' & node & ".js")
    exec "nim js --hints:off -d:"&define & ' ' & quoteShell("-o:" & output) & ' ' & quoteShell(testFile)
    exec node & ' ' & args & ' ' &
      quoteShell(output)

task testNode, "Test Node.js backend":
  runJs "node", "", "nodejs"
task testDeno, "Test Deno backend":
  runJs "deno", "run --allow-read --allow-write --allow-sys --allow-run"

