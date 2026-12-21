{
  formats,
  lib,
  runCommand,
  writers,
}:
let
  generateYaml = (formats.yaml { tags = true; }).generate;

  languages = {
    # English comes from the TRaSH Guide (Language: Not English)
    Russian = 11;
    Ukrainian = 32;
  };

  mkNotLanguageTrashId = name: "my-not-${lib.toLower name}-language";

  mkNotLanguageCustomFormat = name: id: {
    trash_id = mkNotLanguageTrashId name;
    name = "Language: Not ${name}";
    trash_scores = {
      default = -10000;
    };
    specifications = [
      {
        name = "Not ${name} Language (custom)";
        implementation = "LanguageSpecification";
        negate = true;
        required = true;
        fields = {
          value = id;
        };
      }
    ];
  };

  languageCustomFormats = lib.mapAttrsToList (
    name: id:
    let
      filename = "recyclarr-custom-format-not-${lib.toLower name}.json";
    in
    {
      name = filename;
      path = writers.writeJSON filename (mkNotLanguageCustomFormat name id);
    }
  ) languages;

  recyclarrYml = generateYaml "recyclarr.yml" {
    radarr = {
      # From https://recyclarr.dev/wiki/guide-configs/ HD Bluray + WEB
      radarr-main = {
        base_url = {
          "!env_var" = "RADARR_URL";
        };
        api_key = {
          "!env_var" = "RADARR_API_KEY";
        };

        # Names from `recyclarr list naming radarr`
        media_naming = {
          folder = "jellyfin-tmdb";
          movie = {
            rename = true;
            standard = "jellyfin-tmdb";
          };
        };

        quality_definition = {
          type = "movie";
        };

        quality_profiles = [
          {
            trash_id = "d1d67249d3890e49bc12e275d989a7e9"; # HD Bluray + WEB
            name = "HD Bluray + WEB - English";
            language = "Any";
            reset_unmatched_scores = {
              enabled = true;
            };
          }
          {
            trash_id = "d1d67249d3890e49bc12e275d989a7e9"; # HD Bluray + WEB
            name = "HD Bluray + WEB - Russian";
            language = "Any";
            reset_unmatched_scores = {
              enabled = true;
            };
          }
          {
            trash_id = "d1d67249d3890e49bc12e275d989a7e9"; # HD Bluray + WEB
            name = "HD Bluray + WEB - Ukrainian";
            language = "Any";
            reset_unmatched_scores = {
              enabled = true;
            };
          }
        ];

        custom_formats = [
          {
            trash_ids = [
              "dc98083864ea246d05a42df0d05f81cc" # x265 (HD)
            ];
            assign_scores_to = [
              {
                name = "HD Bluray + WEB - English";
                score = 0;
              }
              {
                name = "HD Bluray + WEB - Russian";
                score = 0;
              }
              {
                name = "HD Bluray + WEB - Ukrainian";
                score = 0;
              }
            ];
          }
          {
            trash_ids = [
              "839bea857ed2c0a8e084f3cbdbd65ecb" # x265 (no HDR/DV)
            ];
            assign_scores_to = [
              {
                name = "HD Bluray + WEB - English";
              }
              {
                name = "HD Bluray + WEB - Russian";
              }
              {
                name = "HD Bluray + WEB - Ukrainian";
              }
            ];
          }
          {
            trash_ids = [
              "0dc8aec3bd1c47cd6c40c46ecd27e846" # Language: Not Original
            ];
            assign_scores_to = [
              {
                name = "HD Bluray + WEB - English";
                score = 0;
              }
              {
                name = "HD Bluray + WEB - Russian";
                score = 0;
              }
              {
                name = "HD Bluray + WEB - Ukrainian";
                score = 0;
              }
            ];
          }
          {
            trash_ids = [
              "0dc8aec3bd1c47cd6c40c46ecd27e846" # Language: Not English
            ];
            assign_scores_to = [
              {
                name = "HD Bluray + WEB - English";
              }
            ];
          }
          {
            trash_ids = [
              (mkNotLanguageTrashId "Russian") # Custom Language: Not Russian
            ];
            assign_scores_to = [
              {
                name = "HD Bluray + WEB - Russian";
              }
            ];
          }
          {
            trash_ids = [
              (mkNotLanguageTrashId "Ukrainian") # Custom Language: Not Ukrainian
            ];
            assign_scores_to = [
              {
                name = "HD Bluray + WEB - Ukrainian";
              }
            ];
          }
        ];
      };
    };

    sonarr = {
      # From https://recyclarr.dev/wiki/guide-configs/ WEB 1080p
      sonarr-main = {
        base_url = {
          "!env_var" = "SONARR_URL";
        };
        api_key = {
          "!env_var" = "SONARR_API_KEY";
        };

        # Names from `recyclarr list naming sonarr`
        media_naming = {
          series = "jellyfin-tvdb";
          season = "default";
          episodes = {
            rename = true;
            standard = "default";
            daily = "default";
            anime = "default";
          };
        };

        quality_definition = {
          type = "series";
        };

        quality_profiles = [
          {
            trash_id = "9d142234e45d6143785ac55f5a9e8dc9"; # WEB-1080p (Alternative)
            name = "WEB-1080p - English";
            reset_unmatched_scores = {
              enabled = true;
            };
          }
          {
            trash_id = "9d142234e45d6143785ac55f5a9e8dc9"; # WEB-1080p (Alternative)
            name = "WEB-1080p - Russian";
            reset_unmatched_scores = {
              enabled = true;
            };
          }
          {
            trash_id = "9d142234e45d6143785ac55f5a9e8dc9"; # WEB-1080p (Alternative)
            name = "WEB-1080p - Ukrainian";
            reset_unmatched_scores = {
              enabled = true;
            };
          }
        ];

        custom_formats = [
          {
            trash_ids = [
              "3bc5f395426614e155e585a2f056cdf1" # Season Pack
            ];
            assign_scores_to = [
              {
                name = "WEB-1080p - English";
              }
              {
                name = "WEB-1080p - Russian";
              }
              {
                name = "WEB-1080p - Ukrainian";
              }
            ];
          }
          {
            trash_ids = [
              "47435ece6b99a0b477caf360e79ba0bb" # x265 (HD)
            ];
            assign_scores_to = [
              {
                name = "WEB-1080p - English";
                score = 0;
              }
              {
                name = "WEB-1080p - Russian";
                score = 0;
              }
              {
                name = "WEB-1080p - Ukrainian";
                score = 0;
              }
            ];
          }
          {
            trash_ids = [
              "9b64dff695c2115facf1b6ea59c9bd07" # x265 (no HDR/DV)
            ];
            assign_scores_to = [
              {
                name = "WEB-1080p - English";
              }
              {
                name = "WEB-1080p - Russian";
              }
              {
                name = "WEB-1080p - Ukrainian";
              }
            ];
          }
          {
            trash_ids = [
              "ae575f95ab639ba5d15f663bf019e3e8" # Language: Not Original
            ];
            assign_scores_to = [
              {
                name = "WEB-1080p - English";
                score = 0;
              }
              {
                name = "WEB-1080p - Russian";
                score = 0;
              }
              {
                name = "WEB-1080p - Ukrainian";
                score = 0;
              }
            ];
          }
          {
            trash_ids = [
              "69aa1e159f97d860440b04cd6d590c4f" # Language: Not English
            ];
            assign_scores_to = [
              {
                name = "WEB-1080p - English";
              }
            ];
          }
          {
            trash_ids = [
              (mkNotLanguageTrashId "Russian") # Custom Language: Not Russian
            ];
            assign_scores_to = [
              {
                name = "WEB-1080p - Russian";
              }
            ];
          }
          {
            trash_ids = [
              (mkNotLanguageTrashId "Ukrainian") # Custom Language: Not Ukrainian
            ];
            assign_scores_to = [
              {
                name = "WEB-1080p - Ukrainian";
              }
            ];
          }
        ];
      };
    };
  };

  settingsYml = generateYaml "settings.yml" {
    server.schedule.cron = "0 3 * * *";

    resource_providers = [
      {
        name = "custom-language-formats-radarr";
        type = "custom-formats";
        path = "custom-formats";
        service = "radarr";
      }
      {
        name = "custom-language-formats-sonarr";
        type = "custom-formats";
        path = "custom-formats";
        service = "sonarr";
      }
    ];
  };
in
runCommand "recyclarr-config" { } (
  ''
    mkdir -p $out/custom-formats

    cp ${recyclarrYml} $out/recyclarr.yml
    cp ${settingsYml} $out/settings.yml
  ''
  + lib.concatMapStringsSep "\n" (format: "cp ${format.path} $out/custom-formats/${format.name}") languageCustomFormats
)
