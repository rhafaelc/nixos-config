{ pkgs, ... }: {
  # Qt 6.12's uic rejects the leading global namespace in custom widget names.
  nixpkgs.overlays = [
    (_final: prev: {
      mozc = prev.mozc.overrideAttrs (old: {
        postPatch = (old.postPatch or "") + ''
          substituteInPlace src/gui/dictionary_tool/dictionary_tool.ui \
            --replace-fail "::mozc::gui::DictionaryContentTableWidget" "mozc::gui::DictionaryContentTableWidget"
        '';
      });
    })
  ];

  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5 = {
      waylandFrontend = true;
      ignoreUserConfig = true;

      addons = with pkgs; [
        fcitx5-gtk
        qt6Packages.fcitx5-configtool
        fcitx5-mozc
      ];

      settings = {
        globalOptions = {
          Hotkey = {
            EnumerateWithTriggerKeys = true;
          };

          "Hotkey/EnumerateForwardKeys" = {
            "0" = "Super+space";
          };

          "Hotkey/EnumerateBackwardKeys" = {
            "0" = "Super+Shift+space";
          };
        };

        inputMethod = {
          "Groups/0" = {
            Name = "Default";
            "Default Layout" = "us";
            DefaultIM = "keyboard-us";
          };
          "Groups/0/Items/0" = {
            Name = "keyboard-us";
            Layout = "";
          };
          "Groups/0/Items/1" = {
            Name = "mozc";
            Layout = "";
          };
          GroupOrder."0" = "Default";
        };
      };
    };
  };
}
