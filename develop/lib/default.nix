{ inputs, lib, ... }:
let
  pyproject = fromTOML (builtins.readFile ../../pyproject.toml);
  workspace = inputs.uv2nix.lib.workspace.loadWorkspace { workspaceRoot = ../..; };
  name = inputs.pyproject-nix.lib.pypa.normalizePackageName pyproject.project.name;

  # The first `<major>.<minor>` in `requires-python` picks the interpreter,
  # so ">=3.12" means `python312`.
  version = builtins.match "[^0-9]*([0-9]+)\\.([0-9]+).*" (pyproject.project.requires-python or "");
  pythonAttr = if version == null then "python3" else "python${lib.concatStrings version}";
in
{
  inherit name workspace;

  mkPythonSet =
    pkgs:
    (pkgs.callPackage inputs.pyproject-nix.build.packages {
      python = pkgs.${pythonAttr};
    }).overrideScope
      (
        lib.composeManyExtensions [
          inputs.pyproject-build-systems.overlays.wheel
          (workspace.mkPyprojectOverlay { sourcePreference = "wheel"; })
        ]
      );

  # Installs the project from the working tree. `REPO_ROOT` is expanded at
  # runtime. Hatchling also needs `editables` for this kind of build.
  editableOverlay = lib.composeManyExtensions [
    (workspace.mkEditablePyprojectOverlay { root = "$REPO_ROOT"; })
    (final: prev: {
      ${name} = prev.${name}.overrideAttrs (old: {
        nativeBuildInputs = old.nativeBuildInputs ++ final.resolveBuildSystem { editables = [ ]; };
      });
    })
  ];
}
