
import pkg/vsyncio/extra/truncate as lib
import ../common

proc ftruncate*(file: Positive, length: Natural) =
  sys.audit("os.truncate", file, length)
  lib.ftruncate(file, length)

proc truncate*(file: CanIOOpenT, length: Natural) =
  sys.audit("os.truncate", file, length)
  when file is int:
    lib.ftruncate(file, length)
  else:
    lib.truncate($file, length)

