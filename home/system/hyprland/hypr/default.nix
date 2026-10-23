{
  pkgs,
  ...
}:
{
  home.packages = with pkgs; [
    # Theme-related
    font-awesome
    nerd-fonts.jetbrains-mono

    # Audio
    playerctl # Media player control
    pwvucontrol

    # Brightness
    brightnessctl

    # Screenshots/Recording
    slurp # Screen area selection
    wf-recorder # Screen Toolkit recording backend
    ffmpeg # Recording previews and GIF export
    bc # Screen Toolkit GIF duration calculations
    mpv # Screen Toolkit recording preview
    pulseaudio # pactl for recording audio source selection

    # Utils
    wl-clipboard # Clipboard
    cliphist # Clipboard history
  ];

  wayland.windowManager.hyprland = {
    enable = true;
    configType = "lua";
    extraLuaFiles = {
      variables = {
        content = ./lua/variables.lua;
        autoLoad = false;
      };
      animations.content = ./lua/animations.lua;
      autostart.content = ./lua/autostart.lua;
      general.content = ./lua/general.lua;
      input.content = ./lua/input.lua;
      keybinds.content = ./lua/keybinds.lua;
      monitors.content = ./lua/monitors.lua;
      rules.content = ./lua/rules.lua;
      noctalia-colors.content = ./lua/noctalia-colors.lua;
    };
  };
}
