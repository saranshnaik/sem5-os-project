# MiniDocker: a small container runtime in C. The image holds the runtime plus gcc,
# because 'minidocker build' compiles the example program with 'gcc -static'.
FROM debian:trixie-slim@sha256:8aa5a7bf5a1955bddbe7d74fcdd0b91ab30e74362a8b73af672b0481b35b44a0 AS build
RUN apt-get update     && apt-get install -y --no-install-recommends gcc libc6-dev make     && rm -rf /var/lib/apt/lists/*
WORKDIR /src
COPY src/Makefile src/*.c src/*.h ./
RUN make

FROM debian:trixie-slim@sha256:8aa5a7bf5a1955bddbe7d74fcdd0b91ab30e74362a8b73af672b0481b35b44a0 AS runtime
RUN apt-get update     && apt-get install -y --no-install-recommends gcc libc6-dev     && rm -rf /var/lib/apt/lists/*     && useradd --uid 10001 --no-create-home --shell /usr/sbin/nologin app     && mkdir -p /app/workspace     && chown app:app /app/workspace
COPY --from=build /src/minidocker /app/minidocker
COPY --chown=app:app images/hello-world/Dockerfile.minidocker images/hello-world/hello.c /app/workspace/images/hello-world/
WORKDIR /app/workspace
USER app
ENTRYPOINT ["/app/minidocker"]
CMD ["--help"]
