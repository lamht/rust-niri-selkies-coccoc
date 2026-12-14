# Rust Minimal Desktop: Niri + Selkies + Cốc Cốc

## What this image does

- Debian Trixie based on the official Selkies base image.
- Selkies provides the headless Wayland capture/streaming stack, browser client,
  audio, dynamic resizing and GPU selection.
- Niri is built from source and runs as a nested Wayland compositor.
- Cốc Cốc is installed from its official Linux APT repository and starts by default.
- `~/Downloads` points to `/downloads`; the container mount persists downloads.
- Waybar, Foot, Fuzzel and Thunar provide a minimal panel, terminal, launcher and file manager.

## Important compatibility note

Niri's nested/windowed mode is documented by its project as primarily intended
for development and can have hotkey issues. This image uses that mode because
Selkies owns the outer headless Wayland capture compositor. Test it before
replacing a stable Webtop/Selkies session. Niri supports touchscreen input, but
its project currently documents that touchscreen gestures are not implemented.
Basic tap/drag behavior depends on the Selkies browser input bridge and Safari.

Niri is pinned to v25.08 to match Debian Trixie's libdisplay-info 0.2.x.
Cốc Cốc for Linux is marked experimental by its publisher.

## Build and run

The published image is pulled from GitHub Container Registry. Make sure the
`rust-niri-selkies-coccoc` package is public in the repository's Packages
settings if clients should be able to pull it without logging in.

```bash
cp .env.example .env
```

Then:

```bash
chmod +x start.sh
./start.sh
```

Open `https://SERVER_IP:8080` in Safari. Web authentication is disabled.
Selkies uses HTTPS by default with a self-signed certificate; accept the
certificate warning on first use. Do not expose this unauthenticated desktop
directly to the public internet; restrict access to a trusted network or VPN.

## Dynamic resolution

`SELKIES_ENABLE_RESIZE=true` keeps Selkies' browser-window auto-resize enabled.
It adapts the virtual display to the connected browser viewport. Do not set
`SELKIES_MANUAL_RESOLUTION=true` or fixed manual width/height values.

## Intel / AMD GPU

First confirm the host exposes render devices:

```bash
ls -l /dev/dri
vainfo
```

Then obtain the host group IDs:

```bash
getent group video
getent group render
```

Put those numeric IDs into `.env` as `VIDEO_GID` and `RENDER_GID`, then start:

```bash
docker compose -f docker-compose.yml -f docker-compose.intel.yml up -d
```

For an Intel GPU, `SELKIES_AUTO_GPU=intel` selects it. Selkies supports Intel/AMD through VA-API. If no compatible GPU is detected, use the normal compose file and software encoding.

## Downloads

The default host directory is `/home/user/share/downloads`. Change `DOWNLOADS_DIR`
in `.env` if needed. The helper script creates it and applies `chmod 777`.
Inside the container, `/downloads` is also chmod 777 and `~/Downloads` is a symlink
to `/downloads`.

If you run `docker compose` directly instead of `./start.sh`, create the host
directory and run `chmod 777` on it first.

## Useful commands

```bash
docker compose logs -f rust-desktop
docker compose ps
docker compose down
docker compose pull
docker compose up -d
```

To use the Intel overlay, use the same two-file `docker compose -f ...` command
for `logs`, `down`, and `up`.

## Publishing

The GitHub Actions workflow builds the `linux/amd64` image and publishes it to
`ghcr.io/lamht/rust-niri-selkies-coccoc` on pushes to the default branch and
version tags. Pull requests build the image without publishing it.

## Notes about hardware

- The Intel overlay only exposes `/dev/dri`; it does not install host drivers.
  Intel kernel/Mesa drivers must already work on the host.
- A Xeon E5-2682 v4 has no Intel iGPU. An HP Z440 with that CPU cannot use Intel
  Quick Sync from the CPU. A supported Intel discrete GPU or a different host
  with Intel iGPU is required.
- A Quadro K2000 is not an Intel GPU. Do not set `SELKIES_AUTO_GPU=intel` for it.
- Niri does not provide a full desktop shell by itself. Waybar/Fuzzel/Foot/Thunar
  are included as the minimal companion tools.
