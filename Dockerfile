# syntax=docker/dockerfile:1
#
# Builds PulseGW from a Git checkout of keremzytn/PulseGW.
# For a local sibling tree, prefer Dockerfile.local with:
#   docker build -f Dockerfile.local -t pulsegw:local ../PulseGW

ARG RUST_VERSION=1.100
ARG DEBIAN_VERSION=bookworm

FROM rust:${RUST_VERSION}-${DEBIAN_VERSION} AS builder

ARG PULSEGW_GIT_URL=https://github.com/keremzytn/PulseGW.git
# Pin to a release tag/SHA in production — do not use a mutable branch.
ARG PULSEGW_GIT_REF=v0.1.0

RUN apt-get update \
    && apt-get install -y --no-install-recommends git ca-certificates pkg-config \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /src
RUN git clone --depth 1 --branch "${PULSEGW_GIT_REF}" "${PULSEGW_GIT_URL}" .

ENV CARGO_TERM_COLOR=always
RUN cargo build --release -p pulsegw \
    && strip target/release/pulsegw

FROM debian:${DEBIAN_VERSION}-slim AS runtime

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --system --create-home --uid 10001 --shell /usr/sbin/nologin pulsegw

COPY --from=builder /src/target/release/pulsegw /usr/local/bin/pulsegw
COPY conf/gateway.yaml /usr/share/pulsegw/gateway.yaml.seed
COPY conf/gateway.yaml /etc/pulsegw/gateway.yaml
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod 755 /usr/local/bin/docker-entrypoint.sh \
    && chown -R pulsegw:pulsegw /etc/pulsegw /usr/share/pulsegw

USER pulsegw
WORKDIR /home/pulsegw

EXPOSE 8080 9180

ENV RUST_LOG=info
ENV PULSEGW_CONFIG=/etc/pulsegw/gateway.yaml
ENV PULSEGW_CONFIG_SEED=/usr/share/pulsegw/gateway.yaml.seed

# /admin/health is intentionally unauthenticated (probe surface).
HEALTHCHECK --interval=10s --timeout=3s --start-period=5s --retries=3 \
  CMD curl -fsS http://127.0.0.1:9180/admin/health || exit 1

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
CMD ["--config", "/etc/pulsegw/gateway.yaml"]
