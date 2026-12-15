import posixos
import pkg/vsyncio

proc writeText*(path, content: string) =
  var f = vsyncio.open(path, fmWrite)
  f.write content
  f.close()

proc readText*(path: string): string =
  let f = vsyncio.open(path, fmRead)
  defer: f.close()
  result = $f.readAll()

proc removeTree*(path: string) =
  if islink(path):
    remove(path)
  elif isdir(path):
    for name in listdir(path):
      removeTree(join(path, name))
    rmdir(path)
  elif isfile(path):
    remove(path)

proc freshDir*(path: string) =
  removeTree(path)
  makedirs(path)

template tyInferred_BUG* =
  # BYPASS(NIM-BUG):
  # Error: internal error: genTypeInfo(tyInferred)
  # at least 2.4.2
  discard
