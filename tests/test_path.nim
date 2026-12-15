import std/unittest

import posixos
import ./helpers

const
  cur = currentSourcePath()
  fn = "nimposixos_test_path.dat"

suite "os.path basics":
  test "basename and dirname":
    check basename(cur) == "test_path.nim"
    check dirname(cur).len > 0
    check dirname(join("a", "b")) == "a"

  test "isabs":
    check isabs(cur)
    check not isabs("some-relative-path")

  test "abspath":
    when defined(js) and not defined(nodejs): skip() #TODO:deno
    else:
      check isabs(abspath("."))

  test "isabs on Windows paths":
    when defined(windows):
      check isabs(r"C:\foo")
      check isabs(r"C:/foo")
      check isabs(r"\\server\share")
      check isabs(r"\\?\C:\foo")
      check not isabs("relative")

  test "normpath":
    check normpath(join("a", ".", "b", "..", "c")) == join("a", "c")

  test "join":
    check join("a", "b") == "a" & sep & "b"

  test "split, splitext and splitdrive":
    let p = path.join("a", "b.tar.gz")
    let parts = path.split(p)
    proc eq(a: PyStr, b: string): bool =
      tyInferred_BUG
      a == b
    check parts[0].eq "a"
    check parts[1].eq "b.tar.gz"

    when not defined(js):
      tyInferred_BUG
      let extParts = path.splitext(p)
      check extParts[0].eq $join("a", "b.tar")
      check $extParts[1] == ".gz"

      when defined(windows):
        let driveParts = splitdrive(r"C:\foo\bar")
        check $driveParts[0] == "C:"
        check $driveParts[1] == r"\foo\bar"
      else:
        let driveParts = splitdrive(p)
        check $driveParts[0] == ""
        check $driveParts[1] == p

  test "expanduser leaves unknown users unchanged":
    let p = "~no_such_user_nimposixos/x"
    check expanduser(p) == p

suite "os.path file queries":
  test "isfile, isdir, islink and getsize":
    defer: remove(fn)
    writeText(fn, "hello")
    check isfile(fn)
    check not isdir(fn)
    check not islink(fn)
    check getsize(fn) == 5
    check getsize(cur) > 0

  test "samefile and samestat":
    defer: remove(fn)
    writeText(fn, "hello")
    check samefile(fn, fn)
    check samestat(stat(fn), stat(fn))
    expect OSError:
      discard samefile(fn, fn & ".missing")
