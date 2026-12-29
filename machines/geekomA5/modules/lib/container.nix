{
  config,
  lib,

  ...
}:
{
  _module.args.containerLib = rec {
    mkDefaultNetwork = name: {
      "${name}-internal" = {
        networkConfig.name = "${name}-internal";
      };
    };

    # UID:GID to use with `--user` or `PUID`, `GUID` inside the container. Arbitrary values.
    containerIds = rec {
      uid = 1100;
      gid = 1100;

      PUID = toString uid;
      PGID = toString gid;

      user = "${toString uid}:${toString gid}";
    };

    mkVolumeWithIdmap = {
      # Inspired by https://github.com/viperML/wrapper-manager/blob/c936f9203217e654a6074d206505c16432edbc70/default.nix
      evalMountBuilder =
        args:
        (lib.evalModules {
          modules = [
            ./podman/_volume-mount-builder-module.nix
            args
          ];
        });
      __functor = self: args: (self.evalMountBuilder args).config.result.mountString;
    };

    mkUserVolumeWith =
      {
        hostPath,
        containerPath,
        containerUid ? containerIds.uid,
        containerGid ? containerIds.gid,
        hostGid ? config.users.groups.${config.users.users.user.group}.gid,
      }:
      mkVolumeWithIdmap {
        inherit hostPath containerPath;
        uidMappings = [
          {
            idNamespace = containerUid;
            idHost = config.users.users.user.uid;
          }
        ];
        gidMappings = [
          {
            idNamespace = containerGid;
            idHost = hostGid;
          }
        ];
      };

    mkUserVolume = hostPath: containerPath: mkUserVolumeWith { inherit hostPath containerPath; };

    mkUserMediaVolume =
      hostPath: containerPath:
      mkUserVolumeWith {
        inherit hostPath containerPath;
        hostGid = config.users.groups.media.gid;
      };
  };
}
