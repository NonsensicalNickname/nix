{
    pkgs,
    inputs,
    ...
}:
{
    xdg.portal = {
        config.common = {
            default = [
                "gnome"
            ];
            "org.freedesktop.portal.ScreenCast" = [
                "gnome"
            ];
        };

        enable = true;
        xdgOpenUsePortal = true;
        extraPortals = [
            pkgs.xdg-desktop-portal-gnome
            pkgs.xdg-desktop-portal-gtk
        ];
    };

    services.displayManager.sessionPackages = [
        pkgs.niri
    ];

    services.displayManager.defaultSession = "niri";
    services.displayManager.sddm = {
        enable = true;
        wayland.enable = true;
        wayland.compositor = "weston";
        theme = "catppuccin-macchiato-mauve";
    };

    environment.systemPackages = [
        (pkgs.catppuccin-sddm.override {
            flavor = "macchiato";
            accent = "mauve";
        })

        pkgs.mumble
        pkgs.chameleos
        pkgs.wob
        inputs.sable.packages.x86_64-linux.sable-desktop
    ];
}
