
when defined(nimPreviewSlimSystem):
  import std/assertions
import std/times as ntimes
import std/macros
import pkg/handy_sugars/trans_imp
when defined(windows):
  from std/strutils import replace
  import std/private/ntpath
  import pkg/py_winapi/cwrap/locales
  import pkg/pysimperr/aritherr
import ./posix_like/stat

import ./common
export common
when InJs:
  import std/os as nos except isAbsolute
  import ./osJsPatch
else:
  import std/os as nos

import ./consts
export consts

impExpCwd path, [expanduser, ]

template templfExp(nam, nimProc, resType){.dirty.} =
  proc nam*(s: PathLike): resType = nimProc s.fspath
template templpExp(nam, nimProc, resType){.dirty.} =
  proc nam*(s: PathLike): resType = nimProc s.fspath

template templfExpRetT(nam, nimProc){.dirty.} =
  proc nam*[T](s: PathLike[T]): T = 
    s.mapPathLike nimProc
template templpExpRetT(nam, nimProc){.dirty.} =
  proc nam*[T](s: PathLike[T]): T = 
    s.mapPathLike nimProc

template fbExp(nam, nimProc) =
  templfExp(nam, nimProc, bool)
template pbExp(nam, nimProc){.dirty.} =
  templpExp(nam, nimProc, bool)

template fsExp(nam, nimProc){.dirty.} =
  templfExpRetT(nam, nimProc)
template psExp(nam, nimProc){.dirty.} =
  templpExpRetT(nam, nimProc)

fbExp isabs, isAbsolute
pbExp isfile, fileExists
pbExp isdir, dirExists
pbExp islink, symlinkExists

fsExp dirname, parentDir

fsExp basename, extractFilename  # instead of lastPathPart

template myAbsolutePath(x): untyped =
  # absolutePath raises ValueError if x is not absolute
  normpath:
    try: absolutePath x
    except ValueError: x
psExp abspath, myAbsolutePath
psExp normpath, normalizedPath

func relpath*[T](p: PathLike[T], start=curdir): T =
  mapPathLike[T] relativePath($p, $start)

when InJS:
  export getatime, getmtime, getctime
else:
  template expFRetTAsF(nam, nimProc){.dirty.} =
    ## returns Time as float
    proc nam*[T](p: PathLike[T]): float =
      p.tryOsOp: result = nimProc($p).toUnixFloat
  expFRetTAsF getctime, getCreationTime
  expFRetTAsF getmtime, getLastModificationTime
  expFRetTAsF getatime, getLastAccessTime

template jsAttrEAsOsE(res): untyped =
  when not defined(js):
    res
  else:
    try: res
    except AttributeError as e:
      raise newException(OSError,
        "underlying js stat lacks attribute: " & e.msg)

proc getsize*[T](filename: PathLike[T]): int{.raises: [OSError].} =
  # std/os.`getFileSize` doesn't work for directory
  jsAttrEAsOsE:
    int statAttr(filename, st_size)

template split2Via(p, fn) =
  let t = fn $p
  result[0] = mapPathLike[T] t[0]
  result[1] = mapPathLike[T] t[1]

func split*[T](p: PathLike[T]): (T, T) = p.split2Via nos.splitPath
func splitdrive*[T](p: PathLike[T]): (T, T) =
  when defined(windows):
    p.split2Via ntpath.splitDrive
  else:
    (T"", fspath p)
# Nim's os.splitDrive is adapted from Python's alreadly.

func splitext*[T](p: PathLike[T]): (T, T) =
  let t = p.fspath
  let s = $t
  let idx = s.searchExtPos()
  if idx == -1:
    return (t, mapPathLike[T](""))
  result = (
    mapPathLike[T](s[0..<idx]),
    mapPathLike[T](s[idx..^1])
  )

template joinImpl[T](a, b: T): T = mapPathLike[T] joinPath($a.fspath, $b.fspath)

proc nestListWithFirst*(op: NimNode; pack: NimNode; first: NimNode): NimNode =
  ## `[a, b, c]` is transformed into `op(first, op(a, op(c, d)))`.
  ## note this differs macros.nestList
  if pack.len == 0:
    return first
  result = pack[^1]
  for i in countdown(pack.len - 2, 0):
    result = newCall(op, pack[i], result)
  result = newCall(op, first, result)

# XXX: Cannot be easily impl as varargs[PathLike]
macro join*[T](a: PathLike[T], ps: varargs[PathLike[T]]): T =
  ## ..warning:: NIM-BUG: Currently this variant may fail to compile with
  ## `Error: type mismatch`
  nestListWithFirst(bindSym"joinImpl", ps, a)

macro join*[T: PyStr|PyBytes](a: T, ps: varargs[T]): T =
  nestListWithFirst(bindSym"joinImpl", ps, a)

proc samestat*(s1, s2: stat_result): bool =
   return (s1.st_ino == s2.st_ino and
            s1.st_dev == s2.st_dev)

proc samefile*(a, b: PathLike): bool{.raises: [OSError, ValueError, NotImplementedError].} =
  tryOsOp(a, b):
    jsAttrEAsOsE:
      result = samestat(stat(a), stat(b))


proc unreachable() {.noReturn.} = doAssert false
template neverE[T](res: T): T =
  try: res
  except ValueError, aritherr.OverflowError: unreachable()

proc normcase*[T](s: PathLike[T]): T =
 when not defined(windows): fspath(s) else:
  # ntpath:
  var s = fspath(s)
  if s.len == 0:
    return s
  when T is PyBytes:
    when not compiles((b"").decode("utf-8", "surrogateescape")):
      {.error: "not impl".}
    else:
      #TODO:decode
      let encoding = sys.getfilesystemencoding()
      s = s.decode(encoding, "surrogateescape").replace('/', '\\')
      s = LCMapStringEx(LOCALE_NAME_INVARIANT,
                       LCMAP.LOWERCASE, s).neverE
      return s.encode(encoding, "surrogateescape")
  else:
    return LCMapStringEx(LOCALE_NAME_INVARIANT,
                          LCMAP.LOWERCASE,
                          s.replace('/', '\\')).neverE
