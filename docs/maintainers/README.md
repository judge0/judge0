# Documentation for Maintainers

## Run the submission tests

Use a Linux x86-64 host with Docker Engine, Docker Compose, cgroup v2, and Python 3.8 or later. Docker must have the local image `localhost/judge0-compilers:all-8d0ebba`. The host must be able to reach containers by their Docker bridge addresses.

Run the following command from the Judge0 repository:

```bash
scripts/test-languages --extended-limits
```

The script builds the production image and starts PostgreSQL, Redis, the API, and six workers on an internal network. Only the worker container runs with privileges. The script runs RSpec, submits regression cases, and sends 380 cases through the API, Resque, and Isolate. It removes the test containers, volumes, and network on exit. A failed case causes a nonzero exit status.

To run a subset, pass language IDs after the flag. For example, `scripts/test-languages --extended-limits 44 50 89` tests binary, C, and multi-file submissions. The script still runs RSpec and the regression cases.

## Resource limits

Run `scripts/test-languages` to measure results with production defaults. Some compilers and runtimes exceed those limits even for the greeting program. The `--extended-limits` flag sets these maxima for the disposable API and workers. The worker also uses these maxima during compilation.

| Setting | Default | Extended test |
| --- | ---: | ---: |
| `MAX_CPU_TIME_LIMIT` (seconds) | 15 | 60 |
| `MAX_WALL_TIME_LIMIT` (seconds) | 20 | 90 |
| `MAX_MEMORY_LIMIT` (KB) | 512000 | 1048576 |
| `MAX_MAX_FILE_SIZE` (KB) | 4096 | 65536 |

The test client requests these additional limits for execution:

| Language IDs | Request |
| --- | --- |
| 57, 206–208, 223, 300–305, 312, 313, 320 | 65536 KB per file |
| 86, 88, 223, 301, 304 | 512000 KB of memory |
| 88 | 12 CPU seconds and 20 seconds of elapsed time |
| 223 | 120 processes or threads |

These settings apply only to the tests. The default CPU limit covers the entire group of processes. For `enable_per_process_and_thread_time_limit=true`, the worker uses Linux `prlimit` because Isolate 2.7 always measures the group. The worker rounds each CPU limit up to whole seconds. Linux counts threads together within each process.

## Fixture sources

The programs in `spec/fixtures/languages` come from [judge0/compilers at 8d0ebba](https://github.com/judge0/compilers/tree/8d0ebba3d679f8d98784a38b305b4d72ef4591c5/languages) under GPLv3. Each filename lists the IDs that share an identical program. ID 44 uses the original executable bytes. For ID 89, the runner puts the files from `multi-file` at the root of a ZIP archive.

The runner compares the fixture IDs with `/languages` and reads archived IDs from `/languages/all`. It sends empty input, `Ada`, and `Grace` to each program. IDs 43 and 82 use only empty input. Each case requires Accepted status and the exact greeting with a trailing newline. JUnit, Google Test, and NUnit cases require a greeting line and the success message from the framework.
