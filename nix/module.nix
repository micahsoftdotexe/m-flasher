# NixOS: M-Flasher, and what lets it reach the unit without root (as the
# .deb's and .rpm's postinstall does): the udev rule giving the logged-in
# user the download-mode device, and the SCSI generic driver.
self:
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.programs.m-flasher;
in
{
  options.programs.m-flasher = {
    enable = lib.mkEnableOption "M-Flasher, the firmware flasher for M-VAVE FM-1 and SMK-37";

    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
      defaultText = lib.literalExpression "m-flasher.packages.\${system}.default";
      description = "The M-Flasher package (`m-flasher-usb` talks to the unit through libusb instead).";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ cfg.package ];
    services.udev.packages = [ cfg.package ];
    boot.kernelModules = [ "sg" ];
  };
}
