import sys
import numpy

assert numpy.arange(4).sum() == 6
print("hello, " + (sys.stdin.readline().rstrip() or "world"))
