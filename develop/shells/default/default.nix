{
  inputs,
  lib,
  namespace,
  pkgs,
  system,
  ...
}:
let
  inherit (lib.${namespace})
    editableOverlay
    mkPythonSet
    name
    workspace
    ;
  gitHooks = inputs.self.checks.${system}.git-hooks;

  pythonSet = (mkPythonSet pkgs).overrideScope editableOverlay;
  virtualenv = pythonSet.mkVirtualEnv "${name}-dev-env" workspace.deps.all;
in
pkgs.mkShell {
  packages =
    with pkgs;
    [
      virtualenv
      uv
    ]
    ++ gitHooks.enabledPackages;

  # Nix owns the virtualenv, so uv must not sync it or download interpreters.
  env = {
    UV_NO_SYNC = "1";
    UV_PYTHON = pythonSet.python.interpreter;
    UV_PYTHON_DOWNLOADS = "never";
  };

  shellHook = ''
    unset PYTHONPATH
    export REPO_ROOT=$(git rev-parse --show-toplevel)
    ${gitHooks.shellHook}
  '';
}
