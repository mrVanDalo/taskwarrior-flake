{
  lib,
  rustPlatform,
  fetchCrate,
}:

# The cxxbridge code generator at the exact version that taskwarrior's `cxx`
# dependency requires. Corrosion uses a `cxxbridge` found in PATH when its
# version matches; otherwise it runs `cargo install cxxbridge-cmd` inside the
# build, which fails when the published crate's Cargo.lock does not match the
# crates vendored for taskwarrior.
rustPlatform.buildRustPackage {
  pname = "cxxbridge-cmd";
  version = "1.0.205";

  src = fetchCrate {
    pname = "cxxbridge-cmd";
    version = "1.0.205";
    hash = "sha256-FoJLgJM+rBwOZasK5XdwTERE94Amm6wXQgCaa4+kTZ0=";
  };

  cargoHash = "sha256-EivjOBEm3C46dv5uxRul6QbHKKfH9zNvlNN+wOIVFRo=";

  doCheck = false;

  meta = {
    description = "C++ code generator for the cxx crate";
    homepage = "https://github.com/dtolnay/cxx";
    license = with lib.licenses; [
      mit
      asl20
    ];
    mainProgram = "cxxbridge";
  };
}
