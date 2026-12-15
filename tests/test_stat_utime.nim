import std/unittest

import posixos
import ./helpers

const fn = "nimposixos_test_stat.dat"

suite "stat":
  test "stat, lstat and fstat":
    defer: remove(fn)
    writeText(fn, "abc")

    let st = stat(fn)
    check st.st_size == 3
    check st.st_nlink >= 1

    check lstat(fn).st_size == 3

    let fd = open(fn, O_RDONLY)
    defer: close(fd)
    check fstat(fd).st_size == 3

suite "utime":
  test "utime with float seconds":
    defer: remove(fn)
    writeText(fn, "abc")

    let t = 1_000_000_000.0
    utime(fn, (t, t))
    check abs(getmtime(fn) - t) < 1.0
    check abs(getatime(fn) - t) < 1.0

  test "utime with nanoseconds":
    defer: remove(fn)
    writeText(fn, "abc")

    const time = 1_200_000_000
    let t = (time.NsUnit)*1_000_000_000
    utime(fn, (t, t))
    check abs(getmtime(fn) - float(time)) < 1.0

  test "utime without explicit times":
    defer: remove(fn)
    writeText(fn, "abc")

    let before = getmtime(fn)
    utime(fn)
    check getmtime(fn) >= before
