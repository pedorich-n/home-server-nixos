{
  config,
  inputs,
  lib,
  ...
}:
let
  mapMergeAttrsList = f: list: lib.mergeAttrsList (lib.map f list);

  secretsRoot = "${inputs.home-server-nixos-secrets}/sops/encrypted/${config.networking.hostName}";
  sopsFilePathFor = filePath: "${secretsRoot}/${filePath}";

  # Decrypts all .env files recursively found in the secrets root as is, without extracting specific keys
  envSecrets =
    let
      mkRelativePath = absPath: (lib.removePrefix "${secretsRoot}/" (builtins.unsafeDiscardStringContext absPath));

      allEnvPaths = lib.filter (p: lib.hasSuffix ".env" p) (lib.filesystem.listFilesRecursive secretsRoot);
      mkEnv = absPath: {
        ${mkRelativePath absPath} = {
          sopsFile = absPath;
          format = "dotenv";
          key = "";
        };
      };
    in
    mapMergeAttrsList mkEnv allEnvPaths;

  resticSecrets =
    let
      backups = builtins.attrNames config.services.restic.backups;

      mkResticSecrets = name: {
        "restic/${name}/password" = { };
        "restic/${name}/access_key_id" = { };
        "restic/${name}/secret_access_key" = { };
        "restic/${name}/bucket_name" = { };
        "restic/${name}/endpoint" = { };
      };
    in
    mapMergeAttrsList mkResticSecrets backups;

  osUserPasswords =
    let
      users = [
        "root"
        "user"
      ];

      mkUserPasswordSecret = user: {
        "os_passwords/${user}" = {
          neededForUsers = true;
        };
      };

    in
    mapMergeAttrsList mkUserPasswordSecret users;

  acmeSecrets = {
    "cloudflare/api_tokens/acme" = {
      owner = config.users.users.acme.name;
      group = config.security.acme.certs.local.group;
    };
  };

  autheliaSecrets =
    let
      secrets = [
        # keep-sorted start
        "authelia/jwt_secret"
        "authelia/oidc/airtrail/client_id"
        "authelia/oidc/airtrail/client_secret_hashed"
        "authelia/oidc/audiobookshelf/client_id"
        "authelia/oidc/audiobookshelf/client_secret_hashed"
        "authelia/oidc/cwa/client_id"
        "authelia/oidc/cwa/client_secret_hashed"
        "authelia/oidc/forgejo/client_id"
        "authelia/oidc/forgejo/client_secret_hashed"
        "authelia/oidc/grist/client_id"
        "authelia/oidc/grist/client_secret_hashed"
        "authelia/oidc/hmac_secret"
        "authelia/oidc/homeassistant/client_id"
        "authelia/oidc/homeassistant/client_secret_hashed"
        "authelia/oidc/immich/client_id"
        "authelia/oidc/immich/client_secret_hashed"
        "authelia/oidc/jellyfin/client_id"
        "authelia/oidc/jellyfin/client_secret_hashed"
        "authelia/oidc/librechat/client_id"
        "authelia/oidc/librechat/client_secret_hashed"
        "authelia/oidc/olivetin/client_id"
        "authelia/oidc/olivetin/client_secret_hashed"
        "authelia/oidc/olivetin/client_secret_raw"
        "authelia/oidc/papra/client_id"
        "authelia/oidc/papra/client_secret_hashed"
        "authelia/oidc/papra/client_secret_raw"
        "authelia/oidc/recyclarr/client_id"
        "authelia/oidc/recyclarr/client_secret_hashed"
        "authelia/oidc/safebucket/client_id"
        "authelia/oidc/safebucket/client_secret_hashed"
        "authelia/oidc/shelfmark/client_id"
        "authelia/oidc/shelfmark/client_secret_hashed"
        "authelia/oidc/trek/client_id"
        "authelia/oidc/trek/client_secret_hashed"
        "authelia/redis/password"
        "authelia/session_secret"
        "authelia/smtp/password"
        "authelia/smtp/username"
        "authelia/storage_encryption_key"
        # keep-sorted end
      ];

      mkSecret = secret: {
        ${secret} = {
          owner = config.services.authelia.instances.main.user;
          group = config.services.authelia.instances.main.group;
        };
      };

      extraSecrets = {
        "authelia/oidc/jwks.key" = {
          sopsFile = sopsFilePathFor "authelia/oidc/jwks.key";
          format = "binary";
          owner = config.services.authelia.instances.main.user;
          group = config.services.authelia.instances.main.group;
        };
      };

    in
    (mapMergeAttrsList mkSecret secrets) // extraSecrets;

  lldapSecrets =
    let
      secrets = [
        # keep-sorted start
        "lldap/jwt_secret"
        "lldap/key_seed"
        "lldap/users/admin/email"
        "lldap/users/admin/password"
        "lldap/users/admin/username"
        "lldap/users/authelia/email"
        "lldap/users/authelia/password"
        "lldap/users/authelia/username"
        "lldap/users/jellyfin/email"
        "lldap/users/jellyfin/password"
        "lldap/users/jellyfin/username"
        "lldap/users/radicale/email"
        "lldap/users/radicale/password"
        "lldap/users/radicale/username"
        "lldap/users/service_calendar_sync/email"
        "lldap/users/service_calendar_sync/password"
        "lldap/users/service_calendar_sync/username"
        "lldap/users/service_jksv/email"
        "lldap/users/service_jksv/password"
        "lldap/users/service_jksv/username"
        "lldap/users/service_radicale_holidays/email"
        "lldap/users/service_radicale_holidays/password"
        "lldap/users/service_radicale_holidays/username"
        "lldap/users/user_1/displayname"
        "lldap/users/user_1/email"
        "lldap/users/user_1/password"
        "lldap/users/user_1/username"
        # keep-sorted end
      ];

      mkSecret = secret: {
        ${secret} = {
          owner = config.users.users.lldap.name;
          group = config.users.users.lldap.group;
        };
      };

    in
    mapMergeAttrsList mkSecret secrets;

  redisSecrets =
    let
      secrets = [
        "authelia"
        "safebucket"
      ];

      mkSecret = service: {
        "redis/${service}/password" = {
          owner = config.services.redis.servers.${service}.user;
          group = config.services.redis.servers.${service}.group;
        };
      };
    in
    mapMergeAttrsList mkSecret secrets;

  mbsyncSecrets =
    let
      mkSecret = account: {
        "mbsync/accounts/${account}/email" = { };
        "mbsync/accounts/${account}/password" = { };
        "mbsync/accounts/${account}/imap" = { };
      };

      accounts = builtins.attrNames config.custom.mail.mbsyncAccounts;
    in
    mapMergeAttrsList mkSecret accounts;

  forgejoSecrets =
    let
      secrets = [
        "forgejo/secrets/internal_token"
        "forgejo/secrets/secret_key"
      ];

      mkSecret = secret: {
        ${secret} = {
          owner = config.services.forgejo.user;
          group = config.services.forgejo.group;
        };
      };
    in
    mapMergeAttrsList mkSecret secrets;

  cloudflaredSecrets = {
    "cloudflared/n8n_tunnel_credentials" = {
      sopsFile = sopsFilePathFor "cloudflared/n8n_credentials_json.txt";
      format = "binary";
    };

    "cloudflared/safebucket_tunnel_credentials" = {
      sopsFile = sopsFilePathFor "cloudflared/safebucket_credentials_json.txt";
      format = "binary";
    };

    "cloudflared/searxng_mcp_tunnel_credentials" = {
      sopsFile = sopsFilePathFor "cloudflared/searxng_mcp_credentials_json.txt";
      format = "binary";
    };
  };

  netdataSecrets =
    let
      secrets = [
        "netdata/notifications/telegram/bot_token"
        "netdata/notifications/telegram/recipient"
      ];

      mkSecret = secret: {
        ${secret} = {
          owner = config.services.netdata.user;
          group = config.services.netdata.group;
        };
      };
    in
    mapMergeAttrsList mkSecret secrets;

  rustfsSecrets =
    let
      mkS3Credentials = user: [
        "rustfs/${user}/access_key"
        "rustfs/${user}/secret_key"
      ];

      s3Users = [
        "admin"
        "grist"
      ];

      secrets = lib.foldl' (acc: user: acc ++ (mkS3Credentials user)) [ ] s3Users;

      mkSecret = secret: {
        ${secret} = {
          owner = config.services.rustfs.user;
          group = config.services.rustfs.group;
        };
      };
    in
    mapMergeAttrsList mkSecret secrets;

  sabnzbdSecrets =
    let
      mkSecret = secret: {
        ${secret} = {
          owner = config.services.sabnzbd.user;
          group = config.services.sabnzbd.group;
        };
      };
      secrets = [
        "sabnzbd/api_key"
        "sabnzbd/nzb_key"
        "sabnzbd/servers/blocknews/username"
        "sabnzbd/servers/blocknews/password"
        "sabnzbd/servers/thundernews/username"
        "sabnzbd/servers/thundernews/password"
      ];
    in
    mapMergeAttrsList mkSecret secrets;

  tombSecrets =
    let
      mkSecret = secret: {
        ${secret} = {
          sopsFile = sopsFilePathFor secret;
          format = "binary";

          group = config.users.groups.tomb.name;
        };
      };

      secrets = [
        "tomb/main.key"
      ];
    in
    mapMergeAttrsList mkSecret secrets;

  obsidianMirrorSecrets = {
    "obsidian-mirror/access_key_id" = { };
    "obsidian-mirror/access_key_secret" = { };
    "obsidian-mirror/endpoint" = { };
  };

in
{
  sops = {
    defaultSopsFile = sopsFilePathFor "secrets.yaml";

    # Required to make the Podman mounts with idmap work, as ramfs doesn't support idmap
    useTmpfs = true;

    useSystemdActivation = true;

    age = {
      sshKeyFile = "/etc/ssh/ssh_host_ed25519_key";
      sshKeyPaths = [ ];
    };

    gnupg = {
      sshKeyPaths = [ ];
    };

    secrets = lib.mkMerge [
      {
        # keep-sorted start block=yes
        "anki-sync-server/users/user_1/password" = { };
        "apprise/urls/telegram_fs_scrub" = { };
        "apprise/urls/telegram_systemd" = { };
        "calendar_sync/calendars/on_call" = { };
        "forgejo-mirror-seeder/forgejo_token" = { };
        "forgejo-mirror-seeder/github_token" = { };
        "forgejo-mirror-seeder/repos.json" = {
          sopsFile = sopsFilePathFor "forgejo-mirror-seeder/repos_json.txt";
          format = "binary";
        };
        "home-automation/homeassistant_secrets.yaml" = {
          sopsFile = sopsFilePathFor "home-automation/homeassistant_secrets.yaml";
          owner = config.users.users.user.name;
          group = config.users.users.user.group;
          key = "";
        };
        "home-automation/zigbee2mqtt_secrets.yaml" = {
          sopsFile = sopsFilePathFor "home-automation/zigbee2mqtt_secrets.yaml";
          key = "";
        };
        "homeassistant/api/key" = { };
        "immich/api/immich-go/key" = { };
        "jellyfin/api/restic_key" = { };
        "mosquitto/users/homeassistant/password" = { };
        "mosquitto/users/iot-device/password" = { };
        "mosquitto/users/observer/password" = { };
        "mosquitto/users/zigbee2mqtt/password" = { };
        "music-history/multiscrobbler/jellyfin/api_key" = { };
        "music-history/multiscrobbler/jellyfin/username" = { };
        "music-history/multiscrobbler/koito/api_key" = { };
        "music-history/multiscrobbler/koito/username" = { };
        "music-history/multiscrobbler/lastfm/api_key" = { };
        "music-history/multiscrobbler/lastfm/secret" = { };
        "music-history/multiscrobbler/listenbrainz/api_key" = { };
        "music-history/multiscrobbler/listenbrainz/username" = { };
        "music-history/multiscrobbler/spotify/client_id" = { };
        "music-history/multiscrobbler/spotify/client_secret" = { };
        "playit/secret" = {
          sopsFile = sopsFilePathFor "playit/secret.toml";
          format = "binary";
        };
        "renovate/github_app_private_key" = {
          sopsFile = sopsFilePathFor "renovate/github_renovate_app.pem";
          format = "binary";
        };
        "tailscale/oauth_clients/server/id" = { };
        "tailscale/oauth_clients/server/secret" = { };
        "telegram-airtable-lessons/calendar_loader.toml" = {
          sopsFile = sopsFilePathFor "telegram-airtable-lessons/calendar_loader.toml";
          format = "binary";
          owner = config.users.users.user.name;
          group = config.users.users.user.group;
        };
        "telegram-airtable-lessons/telegram_bot.toml" = {
          sopsFile = sopsFilePathFor "telegram-airtable-lessons/telegram_bot.toml";
          format = "binary";
          owner = config.users.users.user.name;
          group = config.users.users.user.group;
        };
        # keep-sorted end
      }
      osUserPasswords
      envSecrets
      resticSecrets
      acmeSecrets
      tombSecrets
      redisSecrets
      obsidianMirrorSecrets
      mbsyncSecrets
      (lib.mkIf config.services.lldap.enable lldapSecrets)
      (lib.mkIf config.services.authelia.instances.main.enable autheliaSecrets)
      (lib.mkIf config.services.forgejo.enable forgejoSecrets)
      (lib.mkIf config.services.cloudflared.enable cloudflaredSecrets)
      (lib.mkIf config.services.netdata.enable netdataSecrets)
      (lib.mkIf config.services.sabnzbd.enable sabnzbdSecrets)
      (lib.mkIf config.services.rustfs.enable rustfsSecrets)
    ];
  };
}
