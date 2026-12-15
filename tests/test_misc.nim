import std/unittest

import posixos

suite "urandom":
  test "urandom returns the requested number of bytes":
    when defined(js) and not defined(nodejs):
      # ref https://github.com/nim-lang/Nim/pull/26993
      #  for reasons
      skip()
    else:
      check urandom(0).len == 0
      check urandom(16).len == 16

  test "negative size raises ValueError":
    expect ValueError:
      discard urandom(-1)

suite "cpu count":
  test "cpu_count and process_cpu_count are positive":
    check cpu_count() > 0
    check process_cpu_count() > 0

when defined(posix) or defined(js):
  suite "uname":
    test "uname fields are non-empty":
      let u = uname()
      check u.sysname.len > 0
      check u.nodename.len > 0
      check u.release.len > 0
      check u.machine.len > 0

suite "system":
  test "system redirects output to devnull":
    check system("echo 1 > " & devnull) == 0

when not defined(js):
  suite "inheritable":
    const fn = "nimposixos_test_misc.dat"

    test "get_inheritable and set_inheritable":
      defer: remove(fn)
      let fd = open(fn, O_WRONLY or O_CREAT or O_TRUNC)
      defer: close(fd)

      check not get_inheritable(fd)
      set_inheritable(fd, true)
      check get_inheritable(fd)
      set_inheritable(fd, false)
      check not get_inheritable(fd)
