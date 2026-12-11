
import std/os
import std/macros
import ./common
import ./pyconfig/os_consts
export os_consts
import pkg/vsyncio/private/O_consts
export O_consts

## SEEK_* is in ./posix_like/seek_c

macro expLower(sym) =
  var s = sym.strVal
  s[0] = char(s[0].int - 32)
  let toId = ident s
  quote do:
    let `sym`* = str `toId`

expLower curdir 
expLower pardir 
expLower extsep
expLower pathsep
expLower altsep

let
  linesep* = str("\p")
  sep* = str DirSep

const DW = defined(windows)
const Js = defined(js)

when defined(nimdoc):
  const
    OsDifferContent = "<os-dependent-content>"
    devnull*: PyStr = OsDifferContent
    defpath*: PyStr = OsDifferContent
    name*: PyStr = OsDifferContent ##[

"nt" when windows, "posix" when posix;

.. note:: when in neither Windows nor POSIX,
  os.name will be defined as `str(hostOS)` iff
  `pylibOsName` is defined when compiling
]##

else:
  template win2: untyped =
    (str "nul", str ".;C:\\bin")
  template posix2: untyped =
    (str "/dev/null", str "/bin:/usr/bin")
  when DW:
    const
      name* = str "nt"
      (devnull*, defpath*) = win2()
  else:
    when defined(posix):
      const name* = str "posix"
    elif defined(pylibOsName):
      const name* = str hostOs
    elif Js:
      let platform{.importjs: "process.platform".}: cstring
      let inWin = platform == cstring"win32"
      let name* = if inWin: str"nt"
      else: str"posix"
    when Js:
      let (devnull*, defpath*) = if inWin: win2() else: posix2()
    else:
      const (devnull*, defpath*) = posix2()

