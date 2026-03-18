{
  description = "WPEWebKit for Nix — includes GStreamer WPE plugin (wpesrc) overlay";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = { self, nixpkgs }:
    let
      supportedSystems = [ "x86_64-linux" "aarch64-linux" ];
      forAllSystems = nixpkgs.lib.genAttrs supportedSystems;

      # The overlay that other flakes / system configs can consume.
      # Adds `wpewebkit` and overrides `gst_all_1.gst-plugins-bad` to
      # include the WPE plugin.
      overlayFn = final: prev: let
        wpewebkit = final.callPackage ./pkgs/wpewebkit.nix {
          harfbuzz = final.harfbuzzFull;
          inherit (final.gst_all_1) gst-plugins-base gst-plugins-bad;
          inherit (final) libwpe-fdo libwpe;
        };
      in {
        inherit wpewebkit;

        gst_all_1 = prev.gst_all_1 // {
          gst-plugins-bad-with-wpe = prev.gst_all_1.gst-plugins-bad.overrideAttrs (old: {
            buildInputs = old.buildInputs ++ [
              wpewebkit
              final.libwpe-fdo
              final.libwpe
              final.libxkbcommon
              final.wayland
            ];
            mesonFlags = (builtins.filter (f:
              !(nixpkgs.lib.hasPrefix "-Dwpe=" f)
            ) old.mesonFlags) ++ [
              "-Dwpe=enabled"
            ];
          });
        };
      };
    in {
      overlays.default = overlayFn;

      packages = forAllSystems (system:
        let
          pkgs = import nixpkgs {
            inherit system;
            overlays = [ overlayFn ];
          };
        in {
          wpewebkit = pkgs.wpewebkit;
          gst-plugins-bad-with-wpe = pkgs.gst_all_1.gst-plugins-bad-with-wpe;
          default = pkgs.gst_all_1.gst-plugins-bad-with-wpe;
        }
      );

      devShells = forAllSystems (system:
        let
          pkgs = import nixpkgs {
            inherit system;
            overlays = [ overlayFn ];
          };

          gstPlugins = [
            pkgs.gst_all_1.gstreamer.out
            pkgs.gst_all_1.gst-plugins-base
            pkgs.gst_all_1.gst-plugins-good
            pkgs.gst_all_1.gst-plugins-bad-with-wpe
            pkgs.gst_all_1.gst-plugins-ugly
            pkgs.gst_all_1.gst-libav
          ];

          gstPluginPath = nixpkgs.lib.makeSearchPath "lib/gstreamer-1.0" gstPlugins;
        in {
          default = pkgs.mkShell {
            name = "gstreamer-wpe";

            buildInputs = gstPlugins ++ [
              pkgs.gst_all_1.gstreamer
              pkgs.wpewebkit
            ];

            shellHook = ''
              export GST_PLUGIN_SYSTEM_PATH_1_0=""
              export GST_PLUGIN_PATH="${gstPluginPath}"
              echo "GStreamer WPE dev shell ready"
              echo "  Test:  gst-inspect-1.0 wpesrc"
              echo "  Run:   gst-launch-1.0 wpesrc location=https://example.com ! videoconvert ! autovideosink"
            '';
          };
        }
      );
    };
}
