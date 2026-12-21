{
  storageLib,
  ...
}:
{
  # NOTE: https://wiki.archlinux.org/title/ZFS

  # LINK https://github.com/nix-community/disko/issues/581#issuecomment-2260602290
  boot.zfs.extraPools = [ "external" ];

  disko.devices = {
    disk = {
      external_1 = {
        type = "disk";
        device = "/dev/disk/by-id/ata-ST4000VN006-3CW104_WW63HA73"; # Bay 1
        content = {
          type = "zfs";
          pool = "external";
        };
      };

      external_2 = {
        type = "disk";
        device = "/dev/disk/by-id/ata-ST4000VN006-3CW104_WW63M8ER"; # Bay 2
        content = {
          type = "zfs";
          pool = "external";
        };
      };
    };

    zpool = {
      external = {
        type = "zpool";
        mode = "mirror";

        # NOTE: https://jrs-s.net/2018/08/17/zfs-tuning-cheat-sheet/
        # NOTE: https://www.high-availability.com/docs/ZFS-Tuning-Guide
        # NOTE: https://jrs-s.net/2019/04/03/on-zfs-recordsize/

        # Properties of the zpool (zpool create -o <options>)
        options = {
          # LINK - https://openzfs.github.io/openzfs-docs/man/v2.4/7/zpoolprops.7.html#ashift
          ashift = "12"; # Means 4KiB sector size
        };

        # Properties of the FS on the zpool (zfs set <options>)
        rootFsOptions = {
          # LINK - https://openzfs.github.io/openzfs-docs/man/v2.4/7/zfsprops.7.html#compression
          compression = "zstd"; # ZSTD is based on LZ4
          # LINK - https://openzfs.github.io/openzfs-docs/man/v2.4/7/zfsprops.7.html#atime
          atime = "off"; # Disable Access Time
          # LINK - https://openzfs.github.io/openzfs-docs/man/v2.4/7/zfsprops.7.html#xattr
          xattr = "sa"; # Store Linux attributes in inodes rather than files in hidden folders
          # LINK - https://openzfs.github.io/openzfs-docs/man/v2.4/7/zfsprops.7.html#mountpoint
          mountpoint = storageLib.external;
          # LINK - https://openzfs.github.io/openzfs-docs/man/v2.4/8/zfs-mount-generator.8.html#org.openzfs.systemd:nofail
          "org.openzfs.systemd:nofail" = "on";
        };

        datasets = {
          immich = {
            type = "zfs_fs";
            options = {
              mountpoint = storageLib.externalDataset "immich-library";
              recordsize = "1M"; # Better read performance for "large" files like images, videos, etc.
              snapdir = "visible"; # Mounts snapshots directory under .zfs folder
            };
          };

          paperless = {
            type = "zfs_fs";
            options = {
              mountpoint = storageLib.externalDataset "paperless-library";
              quota = "10G";
            };
          };

          papra = {
            type = "zfs_fs";
            options = {
              mountpoint = storageLib.externalDataset "papra-library";
              quota = "10G";
              snapdir = "visible"; # Mounts snapshots directory under .zfs folder
            };
          };

          data = {
            type = "zfs_fs";
            options = {
              mountpoint = storageLib.externalDataset "data-library";
              quota = "1T";
              recordsize = "1M"; # Better read performance for "large" files like images, videos, etc.
              snapdir = "visible"; # Mounts snapshots directory under .zfs folder
            };
          };

          rustfs = {
            type = "zfs_fs";
            options = {
              mountpoint = storageLib.externalDataset "rustfs";
              quota = "10G";
            };
          };
        };
      };
    };
  };
}
