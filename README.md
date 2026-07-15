# janitor-overlay

A small Nix flake and overlay for the prebuilt
[Janitor](https://github.com/alleneubank/janitor) release binaries.

Consumers download neither the Janitor source tree nor its build toolchain. Nix
fetches the platform archive published by Janitor, verifies its pinned SHA-256
hash, and installs the executable without post-install fixups. This preserves
the exact upstream bytes, including the credential-free macOS ad-hoc signature.

## Direct flake package

Add the input and make it follow the consumer's nixpkgs:

~~~nix
inputs.janitor-overlay = {
  url = "github:alleneubank/janitor-overlay";
  inputs.nixpkgs.follows = "nixpkgs";
};
~~~

Reference the package directly without adding it to a shell or global PATH:

~~~nix
janitor = janitor-overlay.packages.${system}.janitor;
~~~

At runtime, use its absolute store path:

~~~nix
"${janitor-overlay.packages.${system}.janitor}/bin/janitor"
~~~

Run it without installing it:

~~~console
nix run github:alleneubank/janitor-overlay -- --version
~~~

## Overlay

Import the overlay when an existing package set is more convenient:

~~~nix
pkgs = import nixpkgs {
  inherit system;
  overlays = [janitor-overlay.overlays.default];
};
~~~

Janitor is then available as `pkgs.janitor`. Adding that package to a
`devShell` is optional; consumers that want a clean PATH should keep using
`${pkgs.janitor}/bin/janitor` explicitly.

## Verification

~~~console
nix flake check
nix build .#janitor
./result/bin/janitor --version
~~~

The package derivation compares the extracted executable with the installed
one and disables generic fixups so that Nix does not strip or rewrite it.
