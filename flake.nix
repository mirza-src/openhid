{
  description = "OpenHID: Bluetooth HID Keyboard & Mouse Suite (Flutter + Android HID + Go Host Receiver + ESP32-S3 Bridge)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  };

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f (import nixpkgs {
        inherit system;
        config = {
          allowUnfree = true;
          android_sdk.accept_license = true;
        };
      }));
    in
    {
      devShells = forAllSystems (pkgs:
        let
          androidComposition = pkgs.androidenv.composeAndroidPackages {
            platformVersions = [ "34" "35" "36" ];
            buildToolsVersions = [ "34.0.0" "35.0.0" "36.0.0" ];
            abiVersions = [ "arm64-v8a" "x86_64" ];
            includeNDK = true;
            ndkVersions = [ "28.2.13676358" ];
            cmakeVersions = [ "3.22.1" "latest" ];
            includeEmulator = false;
          };
          androidSdk = "${androidComposition.androidsdk}/libexec/android-sdk";
        in
        {
          default = pkgs.mkShell {
            packages = with pkgs; [
              flutter
              jdk17
              androidComposition.androidsdk
              go
              gopls
            ];

            ANDROID_HOME = androidSdk;
            ANDROID_SDK_ROOT = androidSdk;
            JAVA_HOME = pkgs.jdk17.home;
            GRADLE_OPTS = "-Dorg.gradle.project.android.aapt2FromMavenOverride=${androidSdk}/build-tools/36.0.0/aapt2";
          };

          firmware = pkgs.mkShell {
            packages = with pkgs; [
              platformio-core
              python3
            ];
          };
        }
      );

      packages = forAllSystems (pkgs: {
        host-receiver = pkgs.buildGoModule {
          pname = "openhid-receiver";
          version = self.shortRev or self.dirtyShortRev or "dev";
          src = ./host-receiver;
          subPackages = [ "cmd/openhid-receiver" ];
          vendorHash = null;
          env.CGO_ENABLED = 0;
          meta.mainProgram = "openhid-receiver";
        };
      });
    };
}
