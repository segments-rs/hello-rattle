# syntax=docker/dockerfile:1.7
# SPDX-FileCopyrightText: 2026 Andrii Co.
# SPDX-License-Identifier: PolyForm-Small-Business-1.0.0
#
#   docker build -t hello-rattle .
#   docker run --rm hello-rattle --who Ada

# Proves both crates and runs the tests. If a proof fails, so does this step, and there is no image.
# On GitHub the workflow has proved the program already, and puts a folder with it in this stage's place.
FROM --platform=linux/amd64 dist.segments.rs/rattle:2026.12.25 AS proved
COPY . /work
RUN bazel test //... && cp bazel-bin/hello_rattle /hello-rattle

# The program is a static executable that needs nothing from Alpine. A processor has to have AVX2.
FROM --platform=linux/amd64 alpine:3.25
LABEL org.opencontainers.image.source=https://github.com/segments-rs/hello-rattle
COPY --from=proved /hello-rattle /usr/local/bin/hello-rattle
USER nobody
ENTRYPOINT ["hello-rattle"]
