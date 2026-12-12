{
  lib,
  config,
  inputs,
  pkgs,
  ...
}:
# Modified from https://github.com/HappySR/linuwu-sense-gui/blob/main/nix/driver-and-boot.nix
let
  cfg = config.linuwu-sense;
  kernel = config.boot.kernelPackages.kernel;

  linuwu-sense = pkgs.stdenv.mkDerivation {
    pname = "linuwu-sense";
    version = "git";
    __structuredAttrs = true;

    src = inputs.linuwu-sense-pxdiv;

    # strncpy is deprecated in newer kernels; the copied fields are fixed-size.
    postPatch = ''
      sed -i 's/\bstrncpy(/memcpy(/' src/linuwu_sense.c
    '';

    nativeBuildInputs = kernel.moduleBuildDependencies;
    hardeningDisable = [
      "pic"
      "format"
    ];

    makeFlags =
      config.boot.kernelPackages.kernelModuleMakeFlags
      ++ [
        "KVER=${kernel.modDirVersion}"
        "KDIR=${kernel.dev}/lib/modules/${kernel.modDirVersion}/build"
        "INSTALL_MOD_PATH=${placeholder "out"}"
        "INSTALL_MOD_DIR=extra"
        "DEPMOD=true"
      ];

    # Install via Kbuild's modules_install so nixpkgs signs the module
    # and writes the .ko.cer that aggregation needs (nixpkgs#575192).
    installPhase = ''
      runHook preInstall
      make "''${makeFlags[@]}" \
        -C ${kernel.dev}/lib/modules/${kernel.modDirVersion}/build \
        M="$PWD" modules_install
      runHook postInstall
    '';
  };

  kbPath = "/sys/module/linuwu_sense/drivers/platform:acer-wmi/acer-wmi/four_zoned_kb";
  psPath = "/sys/module/linuwu_sense/drivers/platform:acer-wmi/acer-wmi/predator_sense";
  stateFile = "${config.users.users.${cfg.user}.home}/.config/linuwu-sense-gui/state.json";

  # Attributes the user's group may write. Edit this one list to add/remove.
  writable = [
    "${kbPath}/four_zone_mode"
    "${kbPath}/per_zone_mode"
    "${psPath}/fan_speed"
    "${psPath}/usb_charging"
    "${psPath}/battery_limiter"
    "${psPath}/backlight_timeout"
  ];

  # Runs after the module is loaded, so the sysfs files are guaranteed to exist.
  # (tmpfiles rules race with module loading at boot.)
  linuwu-sense-perms = pkgs.writeShellScript "linuwu-sense-perms" ''
    for f in ${lib.escapeShellArgs writable}; do
      [ -e "$f" ] || continue
      ${pkgs.coreutils}/bin/chgrp linuwu_sense "$f"
      ${pkgs.coreutils}/bin/chmod 0660 "$f"
    done
  '';

  # Reads the GUI's saved JSON and reapplies it (boot and resume).
  linuwu-sense-apply = pkgs.writers.writePython3 "linuwu-sense-apply" {flakeIgnore = ["E501"];} ''
    import json

    KB = "${kbPath}"
    PS = "${psPath}"
    STATE = "${stateFile}"


    def write(path, value):
        try:
            with open(path, "w") as f:
                f.write(value)
        except OSError:
            pass


    def keyboard(state):
        dim = state.get("boot_dim", False)
        if not state.get("kb_on", False):
            write(f"{KB}/four_zone_mode", "0,0,0,1,0,0,0")
            return
        if state.get("active_mode") == "zone":
            z = state.get("zone", {})
            colors = z.get("colors", ["ff0000", "00ff00", "0000ff", "ffffff"])
            bright = 0 if dim else z.get("brightness", 100)
            write(f"{KB}/per_zone_mode", ",".join(colors) + f",{bright}")
            return
        e = state.get("effect", {})
        r, g, b = e.get("color", [0, 150, 255])
        mode = e.get("mode", 3)
        bright = 0 if dim else e.get("brightness", 100)
        if mode == 0:
            hx = f"{r:02x}{g:02x}{b:02x}"
            write(f"{KB}/per_zone_mode", ",".join([hx] * 4) + f",{bright}")
        else:
            vals = [mode, e.get("speed", 5), bright, e.get("direction", 1), r, g, b]
            write(f"{KB}/four_zone_mode", ",".join(map(str, vals)))


    def main():
        try:
            with open(STATE) as f:
                state = json.load(f)
        except (OSError, ValueError):
            state = {}

        try:
            keyboard(state)
        except (TypeError, ValueError):
            pass  # malformed state; leave keyboard at firmware default
        write(f"{PS}/backlight_timeout", str(state.get("backlight_timeout", 0)))
        write(f"{PS}/fan_speed", f"{state.get('cpu_fan', 0)},{state.get('gpu_fan', 0)}")


    if __name__ == "__main__":
        main()
  '';

  predator-control = let
    pythonEnv = pkgs.python3.withPackages (ps: [ps.pygobject3 ps.pycairo]);
  in
    pkgs.stdenv.mkDerivation {
      pname = "predator-control";
      version = "0.2.0";
      dontUnpack = true;
      nativeBuildInputs = [pkgs.wrapGAppsHook4 pkgs.gobject-introspection pkgs.makeWrapper];
      buildInputs = [pkgs.gtk4];
      installPhase = ''
        install -Dm644 ${./predator-gui.py} $out/share/predator-control/predator-control.py
        makeWrapper ${pythonEnv}/bin/python3 $out/bin/predator-control \
          --add-flags "$out/share/predator-control/predator-control.py"
      '';
    };

  predator-control-desktop = pkgs.makeDesktopItem {
    name = "predator-control";
    desktopName = "Predator Control";
    comment = "Keyboard RGB and fan control";
    exec = "predator-control";
    icon = "input-keyboard";
    categories = ["Settings" "HardwareSettings"];
  };
in {
  options.linuwu-sense = {
    enable = lib.mkEnableOption "Linuwu-Sense (Acer Predator/Nitro RGB keyboard and platform module)";
    user = lib.mkOption {
      type = lib.types.str;
      description = "User who may control the keyboard and fans, and whose saved state is applied at boot.";
    };
  };

  config = lib.mkIf cfg.enable {
    boot.extraModulePackages = [linuwu-sense];
    boot.blacklistedKernelModules = ["acer_wmi"];
    boot.kernelModules = ["linuwu_sense"];

    users.groups.linuwu_sense = {};
    users.users.${cfg.user}.extraGroups = ["linuwu_sense"];

    systemd.services.linuwu-sense-apply-boot = {
      description = "Set Linuwu-Sense permissions and apply saved RGB/fan/timeout state";
      wantedBy = ["multi-user.target"];
      after = ["systemd-modules-load.service"];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStartPre = "${linuwu-sense-perms}";
        ExecStart = "${linuwu-sense-apply}";
      };
    };

    environment.systemPackages = [predator-control predator-control-desktop];

    # The EC tends to drop fan/RGB settings across suspend; reapply on wake.
    powerManagement.resumeCommands = ''
      ${linuwu-sense-perms}
      ${linuwu-sense-apply}
    '';
  };
}
