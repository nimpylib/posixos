

when defined(js):
  import std/jsffi
  from ./common import catchJsErrAsCode, catchJsErrAndRaise, PathLike
  import ./posix_like/jsStat
  const NodeJs = defined(nodejs)
  when NodeJs:
    import std/os
    export isAbsolute
  else:
    import ./private/defined_macros
    proc isAbsolute*(d: string): bool =
      if d.len == 0: return false
      if ms_windows:
        if d[0] in {'/', '\\'}:
          return true
        result = d.len >= 3 and
          d[0] in {'a'..'z', 'A'..'Z'} and
          d[1] == ':'
      else:
        result = d[0] == '/'
  template existsWrap(existsX, isX; statF: untyped = statSync) =
    proc existsX*(d: string): bool =
      var s: Stat
      let err = catchJsErrAsCode(block:
        s = statF(cstring d)
      )
      if err != 0: return false
      else: s.isX()
  existsWrap dirExists, isDirectory
  existsWrap fileExists, isFile
  existsWrap symlinkExists, isSymbolicLink, lstatSync

  # easy to impl getCreationTime, etc.
  # but that'll introduce the conversions between `DateTime`, which is no need,
  # we just impl the used `get?time`
  func valueOf(obj: Date): c_double{.importcpp.}
  template gen_getxtime(getxtime, attr) =
    proc getxtime*(p: PathLike): float =
      var s: Stat
      let cs = cstring($p)
      catchJsErrAndRaise proc() =
        s = statSync(cs)
      s.attr.valueOf() / 1000
  gen_getxtime getctime, ctime
  gen_getxtime getmtime, mtime
  gen_getxtime getatime, atime


