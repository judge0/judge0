import sys
from mpi4py import MPI

comm = MPI.COMM_WORLD
assert comm.size == 2
name = (sys.stdin.readline().strip() or "world") if comm.rank == 0 else None
name = comm.bcast(name, root=0)
if comm.rank == 1:
    print("hello, " + name)
