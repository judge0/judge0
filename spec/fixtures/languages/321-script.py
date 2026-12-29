import sys
assert sys.pypy_version_info[:3] == (8, 1, 1)
assert sys.version_info[:3] == (3, 12, 15)

name = sys.stdin.readline().rstrip() or "world"
print("hello, " + name)
