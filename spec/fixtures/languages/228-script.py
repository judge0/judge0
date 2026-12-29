import sys
assert sys.pypy_version_info[:3] == (7, 3, 12)
assert sys.version_info[:2] == (3, 10)
import sys

name = sys.stdin.readline().rstrip() or "world"
print("hello, " + name)
