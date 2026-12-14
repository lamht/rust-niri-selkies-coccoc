# syntax=docker/dockerfile:1.7
# Debian Trixie + Selkies Wayland capture + nested Niri compositor.
# Niri is pinned to v25.08 because Debian Trixie ships libdisplay-info 0.2.x.

ARG SELKIES_BASE=ghcr.io/selkies-project/selkies/base:latest-debiantrixie
ARG NIRI_REF=v25.08

FROM debian:trixie-slim AS niri-builder
ARG NIRI_REF
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates curl git build-essential pkg-config clang \
    libudev-dev libgbm-dev libxkbcommon-dev libegl1-mesa-dev \
    libwayland-dev libinput-dev libdbus-1-dev libsystemd-dev \
    libseat-dev libpipewire-0.3-dev libpango1.0-dev \
    libdisplay-info-dev \
    && rm -rf /var/lib/apt/lists/*
RUN curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs \
    | sh -s -- -y --profile minimal
ENV PATH="/root/.cargo/bin:${PATH}"
RUN git clone --depth 1 --branch "${NIRI_REF}" \
    https://github.com/niri-wm/niri.git /src
WORKDIR /src
RUN cargo build --release --locked --bin niri \
    && strip --strip-unneeded target/release/niri

FROM ${SELKIES_BASE}
USER root
ENV DEBIAN_FRONTEND=noninteractive
# Selkies base image already provides the capture server, Wayland backend,
# PipeWire audio, GPU runtime and supervision. Add only the desktop shell/apps.
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates curl gnupg \
    foot fuzzel waybar thunar \
    dbus-user-session xdg-utils \
    fonts-noto-core fonts-noto-cjk fonts-liberation \
    libudev1 libgbm1 libxkbcommon0 libegl1 libwayland-client0 \
    libinput10 libdbus-1-3 libsystemd0 libseat1 \
    libpipewire-0.3-0 libpango-1.0-0 libdisplay-info2 \
    libglib2.0-0 libfontconfig1 libfreetype6 \
    libwayland-cursor0 libwayland-egl1 libwayland-server0 \
    libx11-6 libxrender1 libxrandr2 libxcb1 \
    && curl -fsSL https://browser-linux.coccoc.com/deb/public.gpg \
      | gpg --dearmor --yes -o /usr/share/keyrings/coccoc-browser.gpg \
    && echo "deb [arch=any signed-by=/usr/share/keyrings/coccoc-browser.gpg] https://browser-linux.coccoc.com/deb/ stable main" \
      > /etc/apt/sources.list.d/coccoc-browser.list \
    && apt-get update \
    && apt-get install -y --no-install-recommends coccoc-browser-stable \
    && apt-get purge -y --auto-remove gnupg \
    && apt-get clean \
    && rm -f /etc/apt/sources.list.d/coccoc-browser.list \
              /usr/share/keyrings/coccoc-browser.gpg \
    && rm -rf /var/lib/apt/lists/* /var/cache/apt/archives/*.deb \
              /var/cache/apt/archives/partial/*

COPY --from=niri-builder /src/target/release/niri /usr/local/libexec/niri-real
COPY niri/niri-selkies /usr/local/bin/niri-selkies
COPY niri/config.kdl /etc/skel/.config/niri/config.kdl
COPY niri/waybar-config.jsonc /etc/skel/.config/waybar/config.jsonc
COPY niri/waybar-style.css /etc/skel/.config/waybar/style.css

RUN chmod 0755 /usr/local/libexec/niri-real /usr/local/bin/niri-selkies \
    && mkdir -p /home/ubuntu/.config/niri /home/ubuntu/.config/waybar /downloads \
    && cp -n /etc/skel/.config/niri/config.kdl /home/ubuntu/.config/niri/config.kdl \
    && cp -n /etc/skel/.config/waybar/config.jsonc /home/ubuntu/.config/waybar/config.jsonc \
    && cp -n /etc/skel/.config/waybar/style.css /home/ubuntu/.config/waybar/style.css \
    && ln -sfn /downloads /home/ubuntu/Downloads \
    && chown -R 1000:1000 /home/ubuntu \
    && chmod 0777 /downloads

ENV HOME=/home/ubuntu \
    XDG_CONFIG_HOME=/home/ubuntu/.config \
    XDG_DATA_HOME=/home/ubuntu/.local/share \
    SELKIES_WAYLAND=true \
    SELKIES_WAYLAND_COMPOSITOR=niri-selkies \
    SELKIES_DESKTOP=false \
    SELKIES_ENABLE_RESIZE=true \
    SELKIES_AUTO_GPU=true

USER 1000:1000
