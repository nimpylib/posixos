import ./helpers

when defined(js):
  tyInferred_BUG
else:
  import std/unittest

  import posixos
  const
    root = "nimposixos_test_walk"
    sub = join(root, "sub")
    subsub = join(sub, "subsub")

  proc buildTree() =
    freshDir(root)
    makedirs(subsub, exist_ok = true)
    writeText(join(root, "a.txt"), "a")
    writeText(join(sub, "b.txt"), "b")
    writeText(join(subsub, "c.txt"), "c")
  suite "walk":
    setup:
      buildTree()

    teardown:
      removeTree(root)

    test "topdown visits parents before children":
      var dirs: seq[string]
      for res in walk(root, topdown = true):
        let dirpath = res[0]
        dirs.add dirpath
        if dirpath == root:
          check "a.txt" in res[2]
          check "sub" in res[1]
        elif dirpath == sub:
          check "b.txt" in res[2]
          check "subsub" in res[1]
      check dirs[0] == root
      check sub in dirs
      check subsub in dirs

    test "bottomup visits children before parents":
      var dirs: seq[string]
      for res in walk(root, topdown = false):
        dirs.add res[0]
      check dirs[0] == subsub
      check dirs[^1] == root
      check sub in dirs

