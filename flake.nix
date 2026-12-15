# @file flake.nix
#
# @version 1.0.0
# @author BleckWolf25
# @license MIT
#
# @summary Nix flake supplying a reproducible development shell and package build for The Great Calculator.
#
# @description
# Provides a devShell bundling Node.js 22, pnpm 9 and the shared browser libraries Playwright
# needs so the project develops and tests on NixOS without imperative installs, plus a package
# that builds the static HTML export inside a hermetic pnpm dependency environment.
#
# @since 15/12/2026
# @updated 15/12/2026

{
  description = "The Great Calculator - scientific & minimal graphic calculator built with Next.js";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
  };

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];

      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      # ---------- PACKAGE

      packages = forAllSystems (
        pkgs:
        let
          thegreatcalculator = pkgs.stdenv.mkDerivation (finalAttrs: {
            pname = "thegreatcalculator";
            version = "4.0.0";

            src = self;

            nativeBuildInputs = with pkgs; [
              nodejs_22
              pnpm_9.configHook
            ];

            env = {
              NEXT_TELEMETRY_DISABLED = "1";
              HUSKY = "0";
            };

            pnpmDeps = pkgs.pnpm_9.fetchDeps {
              inherit (finalAttrs) pname version src;
              # The first `nix build` fails and prints the real hash; replace
              # lib.fakeSha256 with that value, then `nix build` runs offline.
              hash = pkgs.lib.fakeSha256;
            };

            buildPhase = ''
              runHook preBuild
              pnpm run build
              runHook postBuild
            '';

            installPhase = ''
              runHook preInstall
              cp -r out $out
              runHook postInstall
            '';

            meta = with pkgs.lib; {
              description = "Scientific & minimal graphic calculator built with Next.js";
              homepage = "https://greatcalculator.vercel.app";
              license = licenses.mit;
              platforms = platforms.unix;
            };
          });
        in
        {
          default = thegreatcalculator;
          thegreatcalculator = thegreatcalculator;
        }
      );

      # ---------- DEV SHELL

      devShells = forAllSystems (
        pkgs:
        let
          devShell = pkgs.mkShell {
            packages = with pkgs; [
              nodejs_22
              pnpm_9
              git
            ];

            shellHook = ''
              # Point Playwright at the browsers shipped by nixpkgs so
              # `pnpm test:e2e` works on NixOS. If the browser revision does
              # not match @playwright/test, unset the variable and run
              # `pnpm exec playwright install chromium` instead.
              export PLAYWRIGHT_BROWSERS_PATH=${pkgs.playwright-driver.browsers}
            '';
          };
        in
        {
          default = devShell;
        }
      );
    };
}
