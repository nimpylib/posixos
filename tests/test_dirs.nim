import std/unittest

import posixos
import ./helpers

const base = "nimposixos_test_dirs"

suite "mkdir and rmdir":
  test "rmdir of a nonexistent directory raises FileNotFoundError":
    expect FileNotFoundError:
      rmdir(join(base, "missing"))

  test "mkdir with a missing parent raises FileNotFoundError":
    expect FileNotFoundError:
      mkdir(join(base, "missing-parent", "child"))

suite "makedirs and removedirs":
  test "makedirs creates parents and removedirs removes them":
    removeTree(base)
    defer: removeTree(base)

    let root = path.join(base, "a", "b", "c")
    makedirs(root)
    check path.isdir(root)

    expect OSError:
      makedirs(root)
    makedirs(root, exist_ok = true)

    removedirs(root)
    check not isdir(root)
    check not isdir(path.join(base, "a"))

suite "getcwd and chdir":
  test "chdir changes the current directory":
    let
      old = getcwd()
      d = path.join(base, "cwd")
    defer:
      chdir(old)
      removeTree(base)

    freshDir(d)
    chdir(d)
    check basename(getcwd()) == "cwd"
    check getcwdb().len > 0
    chdir(old)
    check getcwd() == old
