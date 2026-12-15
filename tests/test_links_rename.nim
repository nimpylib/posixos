import std/unittest

import posixos
import ./helpers

const
  dir = "nimposixos_test_links"
  src = path.join(dir, "src.txt")
  dst = path.join(dir, "dst.txt")
  lnk = path.join(dir, "link.txt")

suite "rename and replace":
  setup:
    freshDir(dir)
    writeText(src, "hello")

  teardown:
    removeTree(dir)

  test "rename moves a file":
    rename(src, dst)
    check not path.isfile(src)
    check path.isfile(dst)
    check readText(dst) == "hello"

  test "rename of a missing file raises FileNotFoundError":
    expect FileNotFoundError:
      rename(path.join(dir, "missing"), dst)

  test "replace overwrites an existing destination":
    writeText(dst, "old")
    replace(src, dst)
    check not path.isfile(src)
    check readText(dst) == "hello"

suite "remove and unlink":
  setup:
    freshDir(dir)
    writeText(src, "hello")

  teardown:
    removeTree(dir)

  test "remove deletes a file":
    remove(src)
    check not path.isfile(src)

  test "remove of a missing file raises FileNotFoundError":
    expect FileNotFoundError:
      remove(path.join(dir, "missing"))

  test "unlink deletes a file":
    unlink(src)
    check not path.isfile(src)

suite "hard links":
  setup:
    freshDir(dir)
    writeText(src, "hello")

  teardown:
    removeTree(dir)

  test "link creates a hard link":
    var linked = false
    try:
      link(src, dst)
      linked = true
    except OSError:
      skip()
    if linked:
      check samefile(src, dst)
      check readText(dst) == "hello"

when not defined(windows):
  suite "symbolic links":
    setup:
      freshDir(dir)
      writeText(src, "hello")

    teardown:
      removeTree(dir)

    test "symlink and readlink":
      var linked = false
      try:
        symlink("src.txt", lnk)
        linked = true
      except OSError:
        skip()
      if linked:
        check path.islink(lnk)
        check readlink(lnk) == "src.txt"
        check path.isfile(lnk)
        remove(lnk)
        check not path.islink(lnk)

