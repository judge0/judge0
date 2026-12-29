#include <mpi.h>
#include <stdio.h>
#include <string.h>

int main(int argc, char **argv) {
    int rank, size;
    char name[256] = "world";
    MPI_Init(&argc, &argv);
    MPI_Comm_rank(MPI_COMM_WORLD, &rank);
    MPI_Comm_size(MPI_COMM_WORLD, &size);
    if (size != 2) MPI_Abort(MPI_COMM_WORLD, 1);
    if (rank == 0 && fgets(name, sizeof(name), stdin)) name[strcspn(name, "\n")] = 0;
    MPI_Bcast(name, sizeof(name), MPI_CHAR, 0, MPI_COMM_WORLD);
    if (rank == 1) printf("hello, %s\n", name);
    MPI_Finalize();
    return 0;
}
