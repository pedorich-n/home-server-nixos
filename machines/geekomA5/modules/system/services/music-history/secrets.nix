{
  config,
  pkgs,
  networkingLib,
  lib,
  ...
}:
let
  portsCfg = config.custom.networking.ports.tcp;

  artistRenames = {
    # Spotify name -> MusicBrainz name
    # keep-sorted start
    "Aquarium" = "Аквариум";
    "DakhaBrakha" = "ДахаБраха";
    "Kino" = "Кино";
    "Krovostok" = "Кровосток";
    "Lyapis Trubetskoy" = "Ляпис Трубецкой";
    "Mumiy Troll" = "Мумий Тролль";
    "Naadia" = "Наадя";
    "Naik Borzov" = "Найк Борзов";
    "Okean Elzy" = "Океан Ельзи";
    "Samoe Bolshoe Prostoe Chislo" = "Самое Большое Простое Число";
    "Sektor Gaza" = "Сектор Газа";
    "Splean" = "Сплин";
    "Vagonovozhatye" = "Вагоновожатые";
    "Vyacheslav Butusov" = "Вячеслав Бутусов";
    "Zemfira" = "Земфира";
    "[Би-2]" = "Би-2";
    "И Друг Мой Грузовик..." = "...и Друг Мой Грузовик";
    "Морэ & Рэльсы" = "МОРЭ&РЭЛЬСЫ";
    # keep-sorted end
  };

  mkRenameRule = source: target: {
    search = source;
    replace = target;
  };

  titleRegexes = lib.map (regex: "/${regex}/i") [
    ''\s*[–—−‐-]\s+(?:[0-9]+\s+)?Remaster(?:ed)?'' # Match " - Remastered", " - 2015 Remaster", etc.
    ''\((?:[0-9]+\s+)?Remaster(?:ed)?\)'' # Match "(Remastered)", "(2015 Remaster)", etc.
    ''\s*\([0-9]+['""`'′″]+\s+Version\)'' # Match "7' Version", " (7" Version)", etc.
    ''\s*[–—−‐-]\s+[0-9]+['""`'′″]+\s+Version'' # Match " - 7' Version", etc.
    ''\s*[–—−‐-]\s+Bonus(?:\s+Track)?'' # Match " - Bonus Track", "- Bonus", etc.
    ''\s*\(Bonus(?:\s+Track)?\)'' # Match " (Bonus Track)", " (Bonus)", etc.
    ''\s*[–—−‐-]\s+Live'' # Match " - Live", "- Live", etc.
    ''\s*\(Live\)'' # Match " (Live)", etc.
  ];

  albumRegexes = lib.map (regex: "/${regex}/i") [
    ''\((?:[0-9]+\s+)?Remaster(?:ed)?(?:\s+Version)?\)'' # Match "(2015 Remastered Version)", "(Remaster)", etc.
    ''\(Deluxe(?:\s+(?:Version|Edition))?\)'' # Match "(Deluxe)", "(Deluxe Version)", "(Deluxe Edition)", etc.
  ];

  defaultPlayTransform = {
    /*
      First, replace known artist name variants with the correct ones,
      then clean up the title with some regexes (e.g. remove "Remastered", "7' Version", etc.),
      then clean up album name with some regexes (e.g. remove "Deluxe Edition", "Remastered Version", etc.),
      then try to match with MusicBrainz,
      and if that fails use the native algorithm of Multi-Scrobbler (extract fields from source and apply some heuristics)
    */
    preCompare = [
      {
        type = "user";
        name = "ArtistRenames";
      }
      {
        type = "user";
        name = "FieldsCleanup";
      }
      {
        # if MusicBrainz is successful then do NOT run native, only run native if MusicBrainz fails to find a match
        type = "musicbrainz";
        name = "MusicBrainz";
        onSuccess = "stop";
        onFailure = "continue";
      }
      {
        type = "native";
      }
    ];
  };
in
{
  sops.templates = {
    "music-history/multiscrobbler/config.json" = {
      owner = config.users.users.user.name;
      group = config.users.users.user.group;
      restartUnits = [
        "multiscrobbler.service"
      ];

      # See structure at https://docs.multi-scrobbler.app/playground/
      file = pkgs.writers.writeJSON "multiscrobbler-config.json" {
        auth.mode = "disabled";
        base_url = networkingLib.mkLocalUrl "multiscrobbler";
        logging = {
          level = "debug";
        };
        cache = {
          valkey = "redis://host.containers.internal:${portsCfg.redis-multiscrobbler.portStr}";
        };

        sources = [
          # keep-sorted start block=yes
          {
            name = "Jellyfin";
            enable = true;
            type = "jellyfin";
            id = "jellyfin";
            clients = [
              "koito"
              "lastfm"
              "listenbrainz"
            ];
            data = {
              url = networkingLib.mkLocalUrl "jellyfin";
              user = config.sops.placeholder."music-history/multiscrobbler/jellyfin/username";
              apiKey = config.sops.placeholder."music-history/multiscrobbler/jellyfin/api_key";
            };
            options = {
              playTransform = defaultPlayTransform;
            };
          }
          {
            name = "Spotify";
            enable = true;
            type = "spotify";
            id = "spotify";
            data = {
              clientId = config.sops.placeholder."music-history/multiscrobbler/spotify/client_id";
              clientSecret = config.sops.placeholder."music-history/multiscrobbler/spotify/client_secret";
              redirectUri = "${networkingLib.mkLocalUrl "multiscrobbler"}/callback";
            };
            clients = [
              "koito"
              "listenbrainz"
            ];
            options = {
              scrobbleBacklog = true;
              playTransform = defaultPlayTransform;
            };
          }
          # keep-sorted end
        ];

        clientDefaults = {
          verbose = {
            match = {
              onNoMatch = true;
              confidenceBreakdown = true;
            };
          };
        };

        clients = [
          # keep-sorted start block=yes
          {
            name = "Koito";
            enable = true;
            type = "koito";
            id = "koito";
            configureAs = "client";
            data = {
              token = config.sops.placeholder."music-history/multiscrobbler/koito/api_key";
              username = config.sops.placeholder."music-history/multiscrobbler/koito/username";
              url = networkingLib.mkLocalUrl "koito";
            };
          }
          {
            name = "LastFM";
            enable = true;
            type = "lastfm";
            id = "lastfm";
            configureAs = "client";
            data = {
              apiKey = config.sops.placeholder."music-history/multiscrobbler/lastfm/api_key";
              secret = config.sops.placeholder."music-history/multiscrobbler/lastfm/secret";
              redirectUri = "${networkingLib.mkLocalUrl "multiscrobbler"}/lastfm/callback";
            };
          }
          {
            name = "ListenBrainz";
            enable = true;
            type = "listenbrainz";
            id = "listenbrainz";
            configureAs = "client";
            data = {
              token = config.sops.placeholder."music-history/multiscrobbler/listenbrainz/api_key";
              username = config.sops.placeholder."music-history/multiscrobbler/listenbrainz/username";
            };
          }
          # keep-sorted end
        ];

        transformers = [
          {
            type = "user";
            name = "ArtistRenames";
            defaults = {
              artists = lib.mapAttrsToList mkRenameRule artistRenames;
            };
          }
          {
            type = "user";
            name = "FieldsCleanup";
            defaults = {
              title = titleRegexes;
              album = albumRegexes;
            };
          }
          {
            # From https://docs.multi-scrobbler.app/configuration/transforms/musicbrainz/#sensible-default-1
            name = "MusicBrainz";
            type = "musicbrainz";
            data = {
              apis = [
                {
                  # Uses default Musicbrainz server https://musicbrainz.org
                  enable = true;
                  # In ms. Default is 6000. Lately I've been getting a lot of timeouts 😕
                  # Defined in https://github.com/FoxxMD/multi-scrobbler/blob/72ad7e/src/backend/common/vendor/musicbrainz/MusicbrainzApiClientPool.ts#L117
                  requestTimeout = 15000;
                }
                {
                  # Uses BrainzMash: a community-run pool of read-only hybrid Musicbrainz/Lidarr metadata servers.
                  # It provides higher rate limit than official Musicbrainz server at a cost of a slower updates propagation.
                  #
                  # Kept disabled: multi-scrobbler routes each lookup to the enabled API with the most
                  # rate-limit capacity left (BrainzMash 4req/s vs musicbrainz.org 1req/s), so BrainzMash
                  # answered nearly every request and its stale entries were used as-is. Its records are
                  # not revalidated against musicbrainz.org, so releases deleted or merged in the official
                  # database kept resolving to their old MBIDs. There is no per-API priority setting
                  # upstream, and ordering the entries does not express one.
                  enable = false;
                  url = "https://api.brainzmash.cc";
                }
              ];
            };
            defaults = {
              /*
                This enables text similarity scoring between the source and MusicBrainz result. Default values are 0.3 for each field.
                By prioritizing the albumWeight and de-prioritizing the titleWeight MS will be more likely to match the correct release
                even if the title is "wrong", because I assume the album name coming from the source is correct, while title might contain extras like "Remastered", "Live", etc.

                2.4 was chosen because `releaseCountryPriority` can produce max value of `2` (if the release is XW),
                so if there's an album with the same name that wasn't released worldwide,
                I want it to be ranked higher than an album with a different name that was released worldwide,
                because country should be an additional factor, not the main one.
              */
              albumWeight = 2.4;
              artistWeight = 0.3;
              titleWeight = 0.3;

              releaseStatusPriority = [
                "official"
                "pseudo-release" # Transliterations, alternative titles, etc.
              ];
              releaseCountryPriority = [
                "XW" # Worldwide
                "XE" # Europe
              ];
              searchArtistMethod = "native";

              searchOrder = [
                "mbidrecording" # MusicBrainz recording ID
                "isrc" # International Standard Recording Code
                "basicOrIds" # Use Artist, Album MusicBrainz IDs if any are available otherwise a combination of artist, album, track names
                "artist" # Attempt to extract artist names from the track
              ];
            };
          }
        ];
      };
    };
  };

}
