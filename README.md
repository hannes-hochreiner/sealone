# A flake for the Seal One® security token
This flake is a technical demonstration for using the Seal One® security token with NixOS.

# Usage
Add the flake as an input and enable the module:

```nix
inputs.sealone.url = "github:hannes-hochreiner/sealone";
# ...
modules = [ sealone.nixosModules.default ];
# ...
hochreiner.services.sealone.enable = true;
```

## Do not make this flake follow your nixpkgs
Seal One® ships as a closed-source binary that depends on GTK 2. Nixpkgs has marked `gtk2` as broken (the final release was in December 2020) and will remove it before 27.05.
For this reason the flake builds the package against its own pinned nixpkgs input, `nixpkgs-sealone` (currently `nixos-25.11`), and not against the nixpkgs of the consuming system.
The input is deliberately not named `nixpkgs`, so that `inputs.sealone.inputs.nixpkgs.follows = "nixpkgs"` has no effect on it.
Making `nixpkgs-sealone` follow a newer nixpkgs will fail with `- broken: gtk2 will be removed because because its final release 2.24.33 happened in December 2020.`.
The cost is a second nixpkgs revision in the closure of the system, but only for this package and its libraries.

# Development
This package is reusing the unpack commands from the [Flatpak created for Seal One®](https://github.com/flathub/com.seal_one.SealOne/tree/master).

# License
Code in this repository is licensed under the MIT license.  
Data files are provided under the CC0 license.

# Legal
Seal One is a registered trademark of Seal One AG.  
This package is in no way associated with Seal One AG.  
The licenses listed for this project (MIT and CC0) refers exclusively to the files provided in this repository.  
Any files downloaded during the installation process are the property of their respective owners (e.g., Seal One AG).
