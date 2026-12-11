{ lib, hostname, ... }:

# pi's models.json, shared by every Mac. The Mac Studio runs oMLX
# (127.0.0.1:8000); other devices reach it through the Tailscale Aperture
# gateway, which forwards sampling fields and chat_template_kwargs unchanged
# but only exposes /v1/chat/completions, so every provider uses
# openai-completions (pi's samplingParams also only apply to that API).
#
# Each model routed through Aperture must also be added to its "local studio"
# provider in the Tailscale admin console.
#
# pi only reads this file; settings.json (default model, thinking level) stays
# per-device because pi writes to it.
let
  zeroCost = {
    input = 0;
    output = 0;
    cacheRead = 0;
    cacheWrite = 0;
  };

  # pi /thinking levels -> oMLX chat-template kwargs. "off" sends
  # enable_thinking=false; other levels send enable_thinking=true plus the
  # model's own effort name from thinkingLevelMap (null hides a level).
  chatTemplateThinking = {
    thinkingFormat = "chat-template";
    chatTemplateKwargs = {
      enable_thinking."$var" = "thinking.enabled";
      reasoning_effort = {
        "$var" = "thinking.effort";
        omitWhenOff = true;
      };
    };
  };

  models = [
    {
      # Model card: temperature 1.0, top_p 1.0, 1M context, max_tokens >= 256K.
      # Effort accepts low / high / max (or 1-100) in oMLX; "medium" is rejected.
      id = "DeepSeek-V4.1-Flash-1017-oQ4e-mtp";
      name = "DeepSeek V4.1 Flash (Studio)";
      reasoning = true;
      input = [ "text" ];
      contextWindow = 262144;
      maxTokens = 65536;
      cost = zeroCost;
      samplingParams = {
        temperature = 1.0;
        top_p = 1.0;
      };
      thinkingLevelMap = {
        minimal = null;
        low = "low";
        medium = null;
        high = "high";
        max = "max";
      };
      compat = chatTemplateThinking;
    }
    {
      # oMLX's default model since 2026-12-10 (oQ8e, ~60 GB). Sampling from the
      # model's generation_config: temperature 1.0, top_p 0.95, top_k 20.
      # 1M native context; capped at 256K here like the others. Effort levels
      # are low / high / xhigh (high is the template default). Needs oMLX
      # >= 0.8.5 with Trust Remote Code on.
      id = "Qwen4-35B-A3B-oQ8e-mtp";
      name = "Qwen4 35B A3B (Studio)";
      reasoning = true;
      input = [ "text" ];
      contextWindow = 262144;
      maxTokens = 65536;
      cost = zeroCost;
      samplingParams = {
        temperature = 1.0;
        top_p = 0.95;
        top_k = 20;
      };
      thinkingLevelMap = {
        minimal = null;
        low = "low";
        medium = "high";
        high = "xhigh";
      };
      compat = chatTemplateThinking;
    }
    {
      # Model card: 262,144 native context. Thinking: temperature 1.0,
      # top_p 0.95, top_k 20, min_p 0, presence_penalty 0. Non-thinking:
      # temperature 0.7, top_p 0.8, top_k 20, presence_penalty 1.5.
      # Effort levels are low / medium / xhigh.
      id = "Qwen3.8-Flash-Next-oQ4e-mtp";
      name = "Qwen3.8 Flash Next (Studio)";
      reasoning = true;
      input = [ "text" ];
      contextWindow = 262144;
      maxTokens = 65536;
      cost = zeroCost;
      samplingParams = {
        temperature = 1.0;
        top_p = 0.95;
        top_k = 20;
        min_p = 0.0;
        presence_penalty = 0.0;
      };
      samplingParamsByThinkingLevel.off = {
        temperature = 0.7;
        top_p = 0.8;
        top_k = 20;
        presence_penalty = 1.5;
      };
      thinkingLevelMap = {
        minimal = null;
        low = "low";
        medium = "medium";
        high = "xhigh";
      };
      compat = chatTemplateThinking;
    }
  ];

  provider = baseUrl: apiKey: {
    inherit baseUrl models apiKey;
    api = "openai-completions";
  };

  isStudio = hostname == "daMacStudio";
in
{
  # First-run defaults for a device that has never run pi. pi owns settings.json
  # afterwards (it writes to it), so an existing file is left alone.
  home.activation.piDefaultSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    settings="$HOME/.pi/agent/settings.json"
    if [ ! -e "$settings" ]; then
      $DRY_RUN_CMD mkdir -p "$HOME/.pi/agent"
      $DRY_RUN_CMD cp ${builtins.toFile "pi-settings.json" (builtins.toJSON {
        defaultProvider = "aperture";
        defaultModel = "DeepSeek-V4.1-Flash-1017-oQ4e-mtp";
        defaultThinkingLevel = "high";
      })} "$settings"
      $DRY_RUN_CMD chmod u+w "$settings"
    fi
  '';

  home.file.".pi/agent/models.json".text = builtins.toJSON {
    "$schema" = "https://pi.dev/schemas/models.schema.json";
    providers = {
      # Aperture adds the upstream oMLX key itself.
      aperture = provider "https://aperture.caracal-mora.ts.net/v1" "none";
    }
    // lib.optionalAttrs isStudio {
      # Direct to oMLX, bypassing Aperture (fallback if the gateway is down).
      # oMLX requires an API key. This is the inference-only sub key (it cannot
      # reach admin routes); pi reads it from the login Keychain when first needed.
      omlx = provider "http://127.0.0.1:8000/v1" "!security find-generic-password -s omlx-api-key -w";
      lmstudio = {
        baseUrl = "http://localhost:1234/v1";
        api = "openai-completions";
        apiKey = "lm-studio";
        models = [
          {
            id = "qwen/qwen3.6-35b-a3b";
            name = "Qwen 3.6 35B A3B";
          }
        ];
      };
    };
  };
}
