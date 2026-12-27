{
  lib,
  gnugrep,
  python3Packages,
  taskwarrior3,
  kanboard,
  phabricator,
  ...
}:
(python3Packages.bugwarrior.override {
  inherit taskwarrior3;
  taskw =
    (python3Packages.taskw.override {
      taskwarrior2 = taskwarrior3;
    }).overrideAttrs
      (old: {
        doCheck = false;
        doInstallCheck = false;
      });
}).overrideAttrs
  (old: {
    # Service clients needed at runtime by the kanboard, phabricator and
    # todoist services. kanboard and phabricator are not in nixpkgs.
    propagatedBuildInputs = (old.propagatedBuildInputs or [ ]) ++ [
      kanboard
      phabricator
      python3Packages.todoist-api-python
    ];
    # All service clients are provided above, so all service tests can run.
    disabledTestPaths = [ ];
    # bugwarrior runs `task _show | grep` itself (bugwarrior/config/data.py) to
    # find the data location, so put taskwarrior3 in PATH ahead of any other
    # `task` the user may have installed.
    makeWrapperArgs = (old.makeWrapperArgs or [ ]) ++ [
      "--prefix"
      "PATH"
      ":"
      (lib.makeBinPath [
        taskwarrior3
        gnugrep
      ])
    ];
  })
