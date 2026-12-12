
import ./common
type NativeSystemCallback* = proc (command: cstring): cint {.nimcall, raises: [].}

var nativeSystem: NativeSystemCallback
proc setSystem*(c: NativeSystemCallback) =
  ## set callback which `system`_ will call.
  ##
  ## only necessary on js-on-browser or wasm backend
  nativeSystem = c

when defined(js):
  when defined(nodejs):
    proc systemJs(command: cstring): cint =
      {.emit: """
      const {spawnSync} = require('node:child_process');
      const childProcess = spawnSync(`command`, {shell: true, stdio: 'inherit'});
      `result` = childProcess.status;
      """.}
    setSystem systemJs
  else:
    if inDeno:
      proc systemJs(command: cstring): cint =
        {.emit: """
        const isWin = Deno.build.os === 'windows';
        const childProcess = new Deno.Command(
          isWin ? 'cmd.exe' : 'sh',
          {
            args: isWin ? ['/d', '/s', '/c', `command`] : ['-c', `command`],
            stdin: 'inherit', stdout: 'inherit', stderr: 'inherit'
          }
        );
        `result` = childProcess.outputSync().code;
        """.}
      setSystem systemJs
elif not defined(wasm):
  # WASI has no libc system() or process-spawn API.
  proc c_system(cmd: cstring): cint{.importc: "system", header: "<stdlib.h>".}
  #NOTE: cannot directly pass c_system as c_system in fact has a `const char*` param type;
  #  incompatiable with `cstring` which is `char*`
  setSystem do(c: cstring) -> cint: c_system(c)

proc system*(command: string): int{.discardable.} =
  ## os.system
  runnableExamples:
    const
      # can use `os.devnull`
      mydevnull = when defined(windows): "nul" else: "/dev/null"
      e2null = "echo 1 >" & mydevnull
    assert system(e2null) == 0

  sys.audit("os.system", command)
  nativeSystem(command.cstring).int

