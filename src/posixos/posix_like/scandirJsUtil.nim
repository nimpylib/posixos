
import std/jsffi
import ./jsStat
from ../common import importNode, catchJsErrAndRaise

const NodeJs = defined(nodejs)

using path: cstring
type Dirent* = ref object of JsObject  ## fs.Dirent(nodejs)/Deno.DirEntry(Deno)

gen_isDirFileSym Dirent

proc name*(dirent: Dirent): string =
  $dirent["name"].to(cstring)

when NodeJs:
  type Dir = JsObject  ## fs.Dir

  # readdirSync returns array, which might be too expensive.
  proc opendirSync(p: cstring): Dir{.importNode(fs, opendirSync).}
  proc closeSync(self: Dir){.importcpp.}
  proc readSync(self: Dir): Dirent{.importcpp.}

  iterator scandirJs*(path): Dirent =
    var dir: Dir
    catchJsErrAndRaise block:
      dir = opendirSync(path)
    var d: Dirent
    while true:
      d = readSync(dir)
      if d.isNull: break
      yield d
else:
  proc readDirSync(path: cstring): JsObject#[IteratorObject<DirEntry>]#{.importjs: "Deno.readDirSync(#)".}
  iterator iterItems(obj: JsObject): JsObject =
    ## Yields the `values` of each field in a JsObject, wrapped into a JsObject.
    var v: JsObject
    {.emit: "for (`v` of `obj`) {".}
    yield v
    {.emit: "}".}
  iterator scandirJs*(path): Dirent =
      var it: JsObject
      catchJsErrAndRaise block:
        it = readDirSync(path)
      for d in it.iterItems:
        yield d.to Dirent

