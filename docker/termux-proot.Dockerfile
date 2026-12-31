# Builds p5d (aarch64-linux/glibc) for use on Termux via proot-distro.
#
# NOTE: This does NOT produce a native Termux (Android/bionic) binary.
# Blood does not currently publish an android-aarch64/bionic toolchain, so
# native Termux builds are blocked. The resulting binary runs inside a glibc
# proot-distro (e.g. Ubuntu) on Termux.
#
# Usage:
#   docker build --platform linux/arm64 -f docker/termux-proot.Dockerfile -t p5d-termux-proot .
#   docker run --rm --platform linux/arm64 -v "$PWD/dist:/out" p5d-termux-proot

FROM --platform=linux/arm64 debian:12

ARG BLOOD_VERSION=0.0.25

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates curl clang lld git \
  && rm -rf /var/lib/apt/lists/*

RUN curl -fsSL "https://github.com/anomalyco/blood/releases/download/v${BLOOD_VERSION}/blood-${BLOOD_VERSION}-linux-arm64.tar.gz" -o /tmp/blood.tar.gz \
  && mkdir -p /opt/blood /tmp/blood-extract \
  && tar -xzf /tmp/blood.tar.gz -C /tmp/blood-extract \
  && cp -r /tmp/blood-extract/. /opt/blood/ \
  && chmod +x /opt/blood/blood \
  && ln -sf /opt/blood/blood /usr/local/bin/blood \
  && rm -rf /tmp/blood.tar.gz /tmp/blood-extract

WORKDIR /src
COPY . /src

ENV BLOOD_CC=clang

CMD ["sh", "-lc", "blood pkg fetch && blood build --release -o /out/p5d && cp -r assets /out/assets && echo built /out/p5d"]
