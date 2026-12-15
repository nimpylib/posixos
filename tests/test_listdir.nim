import std/unittest

import posixos
import ./helpers

const
  cur = currentSourcePath()
  dir = "nimposixos_test_listdir"

suite "listdir":
  test "listdir contains the current test file":
    let d = dirname(cur)
    let ls = listdir(d)
    check basename(cur) in ls

  test "listdir without arguments uses the current directory":
    let old = getcwd()
    defer: chdir(old)
    chdir(dirname(cur))
    check "test_listdir.nim" in (
      when defined(js): listdir(".")
      else: listdir()
    )

const
  afile = "a.txt"
  adir = "sub"
suite "scandir":
  setup:
    freshDir(dir)
    writeText(path.join(dir, afile), "abc")
    mkdir(path.join(dir, adir))

  teardown:
    removeTree(dir)

  test "entries expose names, types, paths and stat":
    var
      sawFile = false
      sawDir = false
    for entry in scandir(dir):
      if $entry.name == afile:
        sawFile = true
        check entry.path == path.join(dir, afile)
        check not entry.is_dir()
        check not entry.is_symlink()
        check entry.stat().st_size == 3
      elif $entry.name == adir:
        sawDir = true
        check entry.path == join(dir, adir)
        check entry.is_dir()
    check sawFile
    check sawDir

