# wpewebkit-nix

Nix flake that packages [WPEWebKit](https://wpewebkit.org/) and builds
GStreamer's `wpesrc` / `wpesrcbin` plugins, which are normally disabled in
nixpkgs because `wpe-webkit` isn't packaged there.

This lets you render live web content (HTML/CSS/JS) directly inside a GStreamer
pipeline — useful for overlays, tickers, browser-based sources, and similar
workflows.

## What's included

| Output | Description |
|--------|-------------|
| `packages.wpewebkit` | WPEWebKit 2.50.6 (WPE port of WebKit) |
| `packages.gst-plugins-bad-with-wpe` | `gst-plugins-bad` rebuilt with `-Dwpe=enabled` |
| `overlays.default` | Nixpkgs overlay that adds both of the above |
| `devShells.default` | Shell with a full GStreamer stack + WPE plugins |

## Binary cache

Pre-built binaries are available via [Cachix](https://app.cachix.org/cache/ejb1123)
so you don't need to compile WebKit from source.

Add to your NixOS configuration:

```nix
nix.settings = {
  substituters = [ "https://ejb1123.cachix.org" ];
  trusted-public-keys = [ "ejb1123.cachix.org-1:ay+9Fw4EX2GbTK8tqoPSYKLVpskg5MtMzxGHw27vZ2Q=" ];
};
```

Or add to `~/.config/nix/nix.conf`:

```
extra-substituters = https://ejb1123.cachix.org
extra-trusted-public-keys = ejb1123.cachix.org-1:ay+9Fw4EX2GbTK8tqoPSYKLVpskg5MtMzxGHw27vZ2Q=
```

## Quick start

```bash
# Enter a dev shell with the WPE-enabled GStreamer stack
nix develop github:youruser/wpewebkit-nix

# Verify the plugin loaded
gst-inspect-1.0 wpesrc

# Render a web page into a video sink
gst-launch-1.0 wpesrc location=https://example.com ! videoconvert ! autovideosink
```

## Usage as an overlay

### NixOS system configuration

```nix
# flake.nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    wpewebkit-nix.url = "github:youruser/wpewebkit-nix";
  };

  outputs = { self, nixpkgs, wpewebkit-nix, ... }: {
    nixosConfigurations.myhost = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        { nixpkgs.overlays = [ wpewebkit-nix.overlays.default ]; }
        ./configuration.nix
      ];
    };
  };
}
```

After applying the overlay, `pkgs.wpewebkit` and
`pkgs.gst_all_1.gst-plugins-bad-with-wpe` are available system-wide.

### Another flake

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    wpewebkit-nix.url = "github:youruser/wpewebkit-nix";
  };

  outputs = { self, nixpkgs, wpewebkit-nix, ... }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        overlays = [ wpewebkit-nix.overlays.default ];
      };
    in {
      # Use pkgs.gst_all_1.gst-plugins-bad-with-wpe in your plugin list
    };
}
```

### Combining with other gst-plugins-bad overrides

If you already override `gst-plugins-bad` (e.g. for nvcodec/QSV), chain the
override on top of the WPE-enabled build:

```nix
gst-plugins-bad-full = pkgs.gst_all_1.gst-plugins-bad-with-wpe.overrideAttrs (old: {
  buildInputs = old.buildInputs ++ [
    pkgs.nv-codec-headers
    pkgs.cudaPackages.cuda_cudart
    # ...
  ];
  mesonFlags = (builtins.filter (f:
    !(lib.hasPrefix "-Dnvcodec=" f)
  ) old.mesonFlags) ++ [
    "-Dnvcodec=enabled"
  ];
});
```

## Build notes

WPEWebKit is the full WebKit engine. The first build will be lengthy (similar to
`webkitgtk`). The derivation is marked `big-parallel` so Nix will only schedule
it when sufficient cores are available.

Supported platforms: `x86_64-linux`, `aarch64-linux`.

## Project structure

```
flake.nix                                  # Overlay, packages, devShell
pkgs/
  wpewebkit.nix                            # WPEWebKit derivation (adapted from nixpkgs webkitgtk)
  wpewebkit-fix-bubblewrap-paths.patch     # NixOS sandbox fix for bubblewrap
```
