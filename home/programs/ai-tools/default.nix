{ config, lib, pkgs, ... }:
let
  vaultPath = "${config.home.homeDirectory}/Workspace/ai-context-vault";
  roblox = import ./roblox.nix { inherit config; };
  writablePaths = [ vaultPath ] ++ roblox.writablePaths;
  nineRouter = pkgs.writeShellApplication {
    name = "9router";
    runtimeInputs = [ pkgs.nodejs_22 ];
    text = ''
      exec npx --yes 9router --host 127.0.0.1 --tray --no-browser "$@"
    '';
  };
  openCode = pkgs.writeShellApplication {
    name = "opencode";
    text = ''
      if [ -r "$HOME/.config/ai-tools/environment" ]; then
        set -a
        # shellcheck disable=SC1091 # This is an external, untracked secrets file.
        . "$HOME/.config/ai-tools/environment"
        set +a
      fi
      exec ${pkgs.opencode}/bin/opencode "$@"
    '';
  };
  nineRouterBackup = pkgs.writeShellApplication {
    name = "9router-backup";
    runtimeInputs = [ pkgs.sqlite ];
    text = ''
      src="$HOME/.9router/db/data.sqlite"
      dst="$HOME/.local/share/9router-backup"
      [ -f "$src" ] || exit 0
      mkdir -p "$dst"
      sqlite3 "$src" ".backup '$dst/data.sqlite'"
    '';
  };
  openCodeConfig = {
    "$schema" = "https://opencode.ai/config.json";
    model = "9router/default";
    providers."9router" = {
      name = "9Router";
      env = [ "NINE_ROUTER_API_KEY" ];
      package = "@opencode/ai/providers/openai-compatible";
      settings.baseURL = "http://127.0.0.1:20128/v1";
      settings.apiKey = "{env:NINE_ROUTER_API_KEY}";
      # Single generic entry: the actual model chain lives in the 9Router
      # dashboard (localhost:20128), so switching never requires a rebuild.
      models."default" = { name = "Default (routed by 9Router)"; };
    };
    permissions = lib.concatMap
      (path: [
        { action = "external_directory"; resource = "${path}/*"; effect = "allow"; }
        { action = "read"; resource = "${path}/*"; effect = "allow"; }
        { action = "edit"; resource = "${path}/*"; effect = "allow"; }
      ])
      writablePaths;
    mcp.servers = {
      obsidian = roblox.mcp.servers.obsidian;
      roblox-studio = roblox.mcp.servers.roblox-studio;
    };
  };
  globalInstructions = ''
    # AI coding workflow

    - Before starting a task in the game project, read `${vaultPath}/_INDEX.md`, then the relevant architecture and coding-standard notes in the vault.
    - Use the `obsidian` MCP when Obsidian is running. If it is unavailable, read and write the vault directly at `${vaultPath}`.
    - Write strict Luau with `--!strict` and follow the project's Rojo file conventions.
    - After editing `.luau` files, run `selene src` and `stylua --check src`. In a non-interactive shell use `devenv shell -- selene src` and `devenv shell -- stylua --check src`.
    - Record completed features, architectural decisions, and next-step handoffs in the vault so future sessions can resume from the notes.
    - Global agents and skills live in the nixos-config repo under `home/programs/ai-tools/agents/` and `home/programs/ai-tools/skills/`; project ones live in `<repo>/.opencode/agents/` and `<repo>/.opencode/skills/`. Adding one is just a Markdown file plus a rebuild (global) or commit (project).
    - Do not put machine-specific paths or secrets in either project repository.
    - Do not create commits or push unless the user explicitly asks. When asked to commit, split changes into atomic commits with one purpose each. Use a single-line Conventional Commit message (`type(scope): concise description`), plain and specific wording, no body, no co-author trailers, and no AI attribution.

    ## Authoring agents and skills

    Follow pstack's layout for every new skill or agent:

    - A **skill** is a folder whose name equals its frontmatter `name` in kebab-case, with `SKILL.md` inside:
      - global: `nixos-config/home/programs/ai-tools/skills/<id>/SKILL.md`
      - project: `<repo>/.opencode/skills/<id>/SKILL.md`
    - Skill frontmatter has `name` and `description` only, plus `disable-model-invocation: true` when it must be invoked by name instead of auto-selected. The description says what it does and its trigger phrases, e.g. `Use for /name, "phrase", or when ...`. The body starts with `# Title`, then short imperative sections (`## Workflow`, `## Rules`, ...); long detail goes in `references/`, helper programs in `scripts/`, templates in `assets/`.
    - An **agent** is `agents/<id>.md` (project `<repo>/.opencode/agents/`, global `nixos-config/home/programs/ai-tools/agents/`) with frontmatter `description`, `mode` (`primary` or `subagent`; default `subagent`), optional `model` and `permissions`; the body is its system prompt in the same short imperative style.
    - Never hand-edit files under `.agents/skills/` — those folders are installed by `npx skills` and rebuilt from `skills-lock.json`. Author project skills in `.opencode/skills/`, global ones in nixos-config, then commit (and rebuild for global).
  '';
in
{
  home.packages = [
    pkgs.obsidian
    pkgs.claude-code
    openCode
    nineRouter
  ];

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  systemd.user.services."9router" = {
    Unit = {
      Description = "9Router local AI gateway";
      After = [ "network-online.target" ];
    };
    Service = {
      ExecStart = "${nineRouter}/bin/9router";
      Restart = "on-failure";
      RestartSec = 5;
    };
    Install.WantedBy = [ "default.target" ];
  };

  systemd.user.services."9router-backup" = {
    Unit.Description = "Snapshot the 9Router database";
    Service = {
      Type = "oneshot";
      ExecStart = "${nineRouterBackup}/bin/9router-backup";
    };
  };

  systemd.user.timers."9router-backup" = {
    Unit.Description = "Daily 9Router database snapshot";
    Timer = {
      OnCalendar = "daily";
      Persistent = true;
    };
    Install.WantedBy = [ "timers.target" ];
  };

  home.sessionVariables.AI_CONTEXT_VAULT_PATH = vaultPath;

  home.file = {
    ".config/opencode/opencode.json".text = builtins.toJSON openCodeConfig;
    ".config/opencode/AGENTS.md".text = globalInstructions;
    ".config/environment.d/90-ai-tools.conf".source =
      config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/.config/ai-tools/environment";
  }
  # Every `agents/*.md` and `skills/<id>/` beside this module lands in the
  # OpenCode global config, so one rebuild ships them to every project.
  // lib.mapAttrs' (name: _: lib.nameValuePair ".config/opencode/agents/${name}" {
    source = ./agents + "/${name}";
  }) (lib.filterAttrs
    (name: type: type == "regular" && lib.hasSuffix ".md" name && name != "README.md")
    (builtins.readDir ./agents))
  // lib.mapAttrs' (name: _: lib.nameValuePair ".agents/skills/${name}" {
    source = ./skills + "/${name}";
  }) (lib.filterAttrs (name: type: type == "directory") (builtins.readDir ./skills));

  programs.bash.initExtra = lib.mkAfter ''
    export AI_CONTEXT_VAULT_PATH="${vaultPath}"
    if [ -r "$HOME/.config/ai-tools/environment" ]; then
      set -a
      . "$HOME/.config/ai-tools/environment"
      set +a
    fi
  '';

  programs.fish.interactiveShellInit = lib.mkAfter ''
    set -gx AI_CONTEXT_VAULT_PATH "${vaultPath}"
    if test -r "$HOME/.config/ai-tools/environment"
      for line in (string match -rv '^\s*(#|$)' "$HOME/.config/ai-tools/environment")
        set -l key (string replace -r '=.*$' "" -- $line)
        set -l value (string replace -r '^[^=]*=' "" -- $line)
        if string match -rq '^[A-Za-z_][A-Za-z0-9_]*$' -- $key
          set -gx $key "$value"
        end
      end
    end
  '';
}
