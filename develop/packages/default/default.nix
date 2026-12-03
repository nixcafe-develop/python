{
  inputs,
  lib,
  namespace,
  pkgs,
  ...
}:
let
  inherit (lib.${namespace}) mkPythonSet name workspace;
  inherit (pkgs.callPackages inputs.pyproject-nix.build.util { }) mkApplication;

  pythonSet = mkPythonSet pkgs;
in
# A virtualenv with the runtime dependencies, exposing only this project's
# files and scripts.
mkApplication {
  venv = pythonSet.mkVirtualEnv "${name}-env" workspace.deps.default;
  package = pythonSet.${name};
}
