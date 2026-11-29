{
  _module.args.systemdLib = {
    # Hard dependency: fails with the target and is restarted alongside it.
    requiresAfter = services: {
      Requires = services;
      After = services;
    };

    # Hard dependency: fails when the target is inactive, but isn't restarted with it.
    requisiteAfter = services: {
      Requisite = services;
      After = services;
    };

    # Soft dependency: ordered after the target, but still starts if it fails.
    wantsAfter = services: {
      Wants = services;
      After = services;
    };

    # Hard dependency: stops together with the target, not just ordered.
    bindsToAfter = services: {
      BindsTo = services;
      After = services;
    };

    # Skips the unit when a mount is missing or read-only (avoids restart loops).
    writableMountConditions = mounts: {
      ConditionPathIsMountPoint = mounts;
      ConditionPathIsReadWrite = mounts;
    };
  };
}
