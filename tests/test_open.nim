import std/unittest

import posixos
import ./helpers

const Js = defined(js)

const fn = "nimposixos_test_open.dat"

suite "open":
  test "opening an existing file with O_EXCL raises FileExistsError":
    defer: remove(fn)
    writeText(fn, "existing")
    expect FileExistsError:
      let _ = open(fn, O_WRONLY or O_EXCL or O_CREAT)

  test "fdopen write, seek, read and close":
    when defined(js) and not defined(nodejs): skip()
    else:
      defer: remove(fn)
      let fd = open(fn, O_RDWR or O_CREAT or O_TRUNC)
      var f = fdopen(fd, "w+")
      let s = "123"
      check f.write(s) == s.len
      check f.seek(0) == 0
      let res = f.read()
      check res == s
      f.close()

  when not defined(js):
    test "lseek":
      defer: remove(fn)
      writeText(fn, "hello")
      let fd = open(fn, O_RDONLY)
      defer: close(fd)
      check lseek(fd, 0, 0) == 0
      check lseek(fd, 0, 2) == 5
      check lseek(fd, 1, 0) == 1


suite "truncate":
  test "truncate changes a file size by path":
    defer: remove(fn)
    writeText(fn, "hello world")
    truncate(fn, 5)
    check stat(fn).st_size == 5
    truncate(fn, 8)
    check stat(fn).st_size == 8

  test "ftruncate changes a file size by descriptor":
    defer: remove(fn)
    writeText(fn, "hello world")
    let fd = open(fn, O_RDWR)
    defer: close(fd)
    ftruncate(fd, 5)
    check stat(fn).st_size == 5
