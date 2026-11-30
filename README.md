# MiniDocker

A small Docker-like container runtime in C for Linux: it builds a tiny image from a C program and runs it in its own PID, mount and hostname namespaces.

[![docker](https://github.com/saranshnaik/sem5-os-project/actions/workflows/docker.yml/badge.svg)](https://github.com/saranshnaik/sem5-os-project/actions/workflows/docker.yml)
![C](https://img.shields.io/badge/language-C-blue)
![Docker](https://img.shields.io/badge/docker-ready-2496ED)

## Demo

Output from the container image (build the sample image, list it, run it). The program inside the container sees itself as PID 1 with the custom hostname; the "Running image" line appears last only because stdout is piped when captured.

```text
Building image 'hello-world' from images/hello-world/Dockerfile.minidocker
Compiling: gcc -static -o /tmp/minidocker_hello-world_app images/hello-world/hello.c
Successfully built image 'hello-world'
Binary 'app' available in image
Available images:
Images:
images/hello-world
Hello World from Minidocker Container!
This is running from a custom container image
Container PID: 1
Container Hostname: minidocker-container
Demonstration successful!
Running image: hello-world
Starting container with hostname: minidocker-container
```

A recorded GIF is not included yet: N/A.

## Problem

Docker feels like magic until you see how little the kernel needs to give a process its own world. This project, an Operating Systems course project, rebuilds the core idea in about 400 lines of C: a root filesystem, new namespaces, a hostname, and an "image" that is just a folder with a binary in it. It is an educational implementation, not a replacement for Docker.

## Features

- `run IMAGE_NAME`: run an image in new PID, mount and UTS (hostname) namespaces, chrooted into the image folder
- `build DOCKERFILE_PATH IMAGE_NAME`: build an image from a minimal Dockerfile (it reads the `gcc` line and compiles a static binary)
- `images`: list available images
- Options: `--hostname`, `--rootfs`, `--interactive`, `--init-rootfs`, `--help`
- Separate modules for containers, filesystems and images; Makefile build

## Architecture

```mermaid
flowchart TD
    CLI["main.c: run / build / images / options"] --> IMG["image.c: build_image, load_image, list_images"]
    CLI --> CON["container.c: run_container, run_from_image"]
    IMG -->|"gcc -static"| BIN[("images/NAME/bin/app")]
    CON -->|"clone(CLONE_NEWNS | NEWUTS | NEWPID)"| CHILD[child process]
    CHILD --> FS["filesystem.c: chroot into image folder"]
    CHILD --> HOST[sethostname]
    FS --> EXEC["execvp(entrypoint)"]
    BIN -.-> FS
```

`run_container()` calls `clone()` with three namespace flags. The child sets the hostname, chroots into the image folder and executes the entrypoint. Network setup is a placeholder that only prints a message. Images live in an `images/` folder relative to where you run the program.

## Tech stack

| Part | Choice |
|---|---|
| Language | C (`-std=c99`), POSIX/Linux system calls (`clone`, `chroot`, `sethostname`) |
| Build | `make`, `gcc` 14 (Debian trixie) |
| Image | `debian:trixie-slim` + `gcc` (needed by `build`), about 394 MB |
| CI | GitHub Actions: build + smoke test on push, pull request and monthly |

## Quickstart (Docker)

```bash
git clone https://github.com/saranshnaik/sem5-os-project.git && cd sem5-os-project
docker build -t minidocker .
docker run --rm --user root --cap-add SYS_ADMIN --cap-add SYS_CHROOT --entrypoint sh minidocker -c "/app/minidocker build images/hello-world/Dockerfile.minidocker hello-world && /app/minidocker run hello-world"
```

Git Bash on Windows rewrites `/app/...` paths; prefix the third command with `MSYS_NO_PATHCONV=1` there (PowerShell and Linux need nothing).

Why the extra flags: creating namespaces and chrooting need root with `SYS_ADMIN` and `SYS_CHROOT`. The image's default user is non-root (uid 10001), so plain `docker run --rm minidocker` (just `--help`) and `images` work without any extra privileges. No environment variables, keys or data are needed.

Smoke test (checks `--help`, non-root default user, and the build + run session above):

```bash
sh scripts/smoke-test.sh
```

## Local development (without Docker)

Needs a Linux machine, `gcc`, `make`, and root (or the capabilities above) to run containers.

```bash
cd src
make
./minidocker --help
./minidocker build ../images/hello-world/Dockerfile.minidocker hello-world
sudo ./minidocker run hello-world
```

Other commands: `./minidocker images`, `./minidocker --hostname NAME COMMAND`, `./minidocker --rootfs PATH COMMAND`, `./minidocker --interactive COMMAND`, `./minidocker --init-rootfs PATH`. `make clean` removes build output.

## Project structure

```text
src/                container.c, filesystem.c, image.c, main.c (+ headers), Makefile
images/hello-world/ sample image: Dockerfile.minidocker + hello.c
examples/hello.c    sample program
test/               test_container.sh (original manual test script)
Dockerfile          multi-stage build, non-root default user
scripts/smoke-test.sh          CI smoke test
.github/workflows/docker.yml   CI
```

The repository also contains compiled files (`src/*.o`, `src/minidocker`, `src/images/`). They are build output and are ignored by the Docker build.

## Results / metrics

N/A: no evaluation. The smoke test shows the contained program running as PID 1.

## Limitations & roadmap

- Linux only; running a container needs root (or `SYS_ADMIN` + `SYS_CHROOT`). It is not tested on macOS or Windows without a Linux VM.
- Isolation is partial: PID, mount and hostname namespaces plus `chroot`. No network, user or cgroup isolation, and no resource limits.
- `build` understands only a tiny Dockerfile subset (a `gcc` line); the other lines are not interpreted.
- Roadmap: network and user namespaces, cgroup limits, a real Dockerfile parser, layered images, remove committed build artifacts from the repository.

## References

- Operating Systems course project (Linux process management, filesystem isolation, system programming in C).
- Linux manual pages: `clone(2)`, `chroot(2)`, `namespaces(7)`.
- Author: Saransh.

## License

No license granted; all rights reserved.
