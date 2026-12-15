
import std/os
import pkg/autoconf_sugars
import pkg/errno
const Js = defined(js)
when Js:
  import pkg/pyerrors/oserr
else:
  import ../consts

import ../common

when Js:
  proc openSync(path: cstring, flags: cint|cstring, mode: cint): cint{.importNode(fs, openSync).}
  # in fact flags, mode is optional and accepts cstring, but we don't need such variants here
  proc closeSync(fd: cint){.importNode(fs, closeSync).}
  proc c_close(fd: cint): int =
    catchJsErrAsCode closeSync(fd)

  proc c_close(fd: cint, msg: var string): int =
    ## compat close
    catchJsErrAsCode msg, closeSync(fd)

else:
  when defined(windows):
    when defined(nimPreviewSlimSystem):
      import std/widestrs

    proc c_wopen(path: WideCString, flags: cint): cint{.
      varargs, importc:"_wopen", header:"<io.h>".}

    # if `fd` is invalide, functions returns -1 and errno is set to EBADF.
    proc c_close(fd: cint): cint{.importc:"_close", header:"<io.h>".}
  else:
    import std/posix

    proc c_openat(
      dirfd: cint, pathname: cstring, flags: cint
    ): cint{.varargs, importc: "openat", header: "<fcntl.h>".}
    
    template c_close(fd): cint = posix.close(fd)

const DEFAULT_DIR_FD* = from_c_int(AT_FDCWD, "<fcntl.h>", -100)

proc open*(path: PathLike, flags: int, mode=0o777, dir_fd = -1): int =
  ## `dir_fd` is ignored under Windows
  sys.audit("open", path, mode, flags)
  let
    mode = mode.cint
    flags = flags.cint

  var fd: cint
  let spath = $path
  while true:
    when Js:
      let p = cstring(spath)
      fd = -1
      catchJsErrAndSetErrno block:
        fd = openSync(p, flags, mode)
    elif defined(windows):
      let cflags = flags or O_NOINHERIT 
      fd = c_wopen(newWideCString(spath), cflags, mode)
    else:
      let cflags = flags or O_CLOEXEC
      if dir_fd != -1 and dir_fd != DEFAULT_DIR_FD:
        fd = c_openat(dir_fd.cint, spath.cstring, cflags, mode)
      else:
        fd = posix.open(spath.cstring, cflags, Mode mode)
    if not (
      fd < 0 and isErr EINTR
    ): break
  if fd < 0:
    path.raiseErrnoWithPath()
  result = fd
  when not Js and not defined(windows):
    discard setInheritable(FileHandle fd, false)


proc close*(fd: int) =
  when Js:
    var msg = ""
    let res = c_close(fd.cint, msg)
    if res != 0:
      raise newException(OSError, msg & ", close fd: " & $fd)
  else:
    if c_close(fd.cint) == -1.cint:
      raiseErrno()

proc closerange*(fd_low, fd_high: int) =
  for fd in fd_low..<fd_high:
    discard c_close(fd.cint)

