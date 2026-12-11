{
  networkingLib,
  mcpServersCfg,
  writers,
}:
let
  mkDashboardIconUrl = iconName: "https://cdn.jsdelivr.net/gh/selfhst/icons@main/png/${iconName}.png";

  mkPackageWithVersionFor = name: "${mcpServersCfg.${name}.package}@${mcpServersCfg.${name}.version}";
in
writers.writeYAML "librechat.yaml" {
  version = "1.3.19";
  cache = true;

  interface = {
    modelSelect = true;
    presets = true;
    parameters = true;
    contextUsage = true;
    contextCost = true;
  };

  endpoints = {
    custom = [
      {
        name = "OpenRouter";
        apiKey = "\${OPENROUTER_KEY}";
        baseURL = "https://openrouter.ai/api/v1";
        modelDisplayLabel = "OpenRouter";
        models = {
          default = [
            "deepseek/deepseek-v3.2"
            "qwen/qwen3.6-plus"
            "z-ai/glm-5.1"
          ];
        };
      }
    ];
  };

  ocr = {
    strategy = "mistral_ocr";
    apiKey = "\${OCR_API_KEY}";
    baseURL = "https://api.mistral.ai/v1";
    mistralModel = "mistral-ocr-latest";
  };

  modelSpecs = {
    prioritize = true;
    list = [
      {
        name = "default-luna";
        label = "OpenAI GPT-6 Luna";
        default = true;
        mcpServers = [
          "Fetch"
          "SearXNG"
          "Trawl"
        ];
        preset = {
          endpoint = "openAI";
          model = "gpt-6-luna";
          useResponsesApi = true;
          web_search = true;
        };
      }
    ];
  };

  mcpSettings = {
    allowedAddresses = map (service: "${networkingLib.mkLocalDomain service}:443") [
      "grist"
      "searxng"
      "trek"
      "trawl"
    ];
  };

  mcpServers = {
    Fetch = {
      command = "uvx";
      iconPath = "https://img.icons8.com/?size=128&id=21339";
      args = [
        (mkPackageWithVersionFor "fetch")
      ];
    };

    Grist = {
      type = "streamable-http";
      url = "${networkingLib.mkLocalUrl "grist"}/api/mcp";
      iconPath = mkDashboardIconUrl "grist";
      apiKey = {
        source = "admin";
        key = "\${GRIST_API_KEY}";
        authorization_type = "bearer";
      };
    };

    N8N = {
      command = "npx";
      iconPath = mkDashboardIconUrl "n8n";
      args = [
        "--yes"
        (mkPackageWithVersionFor "n8n")
      ];
      env = {
        MCP_MODE = "stdio";
        LOG_LEVEL = "error";
        DISABLE_CONSOLE_OUTPUT = "true";
        N8N_API_URL = networkingLib.mkLocalUrl "n8n";
        WEBHOOK_SECURITY_MODE = "permissive";
        N8N_API_KEY = "\${N8N_API_KEY}";
      };
    };

    NixOS = {
      command = "uvx";
      iconPath = mkDashboardIconUrl "nixos";
      args = [ (mkPackageWithVersionFor "nixos") ];
    };

    SearXNG = {
      type = "streamable-http";
      url = "${networkingLib.mkLocalUrl "searxng"}/mcp";
      iconPath = mkDashboardIconUrl "searxng";
      requiresOAuth = false;
    };

    Trek = {
      type = "streamable-http";
      url = "${networkingLib.mkLocalUrl "trek"}/mcp";
      iconPath = mkDashboardIconUrl "trek";
      requiresOAuth = true;
    };

    Trawl = {
      type = "streamable-http";
      url = "${networkingLib.mkLocalUrl "trawl"}/mcp";
      iconPath = mkDashboardIconUrl "trawl";
      requiresOAuth = false;
    };
  };
}
