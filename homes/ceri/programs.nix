{ pkgs, config', ... }:
{
    programs.git = {
        enable = true;
        settings = {
            user = {
                name = "ceridwen15";
                email = "me@cdwn.gay";
                signingkey = "41E1454BBAD931DA";
            };
            commit.gpgsign = true;
            init.defaultBranch = "main";
        };
    };

    programs.obs-studio = {
        enable = true;

        plugins = with pkgs.obs-studio-plugins; [
            obs-pipewire-audio-capture
            obs-gstreamer
            obs-livesplit-one
        ];
    };

    programs.fuzzel = {
        enable = true;
        settings = {
            main = {
                terminal = "${pkgs.foot}/bin/foot";
                layer = "overlay";
            };
            colors = {
                background = "232136ff";
                text = "e0def4ff";
                prompt = "e0def4ff";
                placeholder = "6e6a86ff";
                input = "e0def4ff";
                match = "ea9a97ff";
                selection = "44415aff";
                selection-text = "e0def4ff";
                selection-match = "ea9a97ff";
                counter = "f6c177ff";
                border = "ea9a97ff";
            };
        };
    };

    programs.aerc = {
        enable = true;
        extraConfig.general.unsafe-accounts-conf = true;
    };

    accounts.email.accounts."ceridwen" = {
        enable = true;
        primary = true;
        address = "me@cdwn.gay";
        realName = "Ceridwen Weaving";
        userName = "me@cdwn.gay";
        gpg.key = "41E1454BBAD931DA";

        passwordCommand = [
            "cat"
            "${config'.age.secrets.email-app-password.path}"
        ];

        imap = {
            host = "imap.purelymail.com";
            port = 993;
            tls.enable = true;
        };

        smtp = {
            host = "smtp.purelymail.com";
            port = 465;
            tls.enable = true;
        };

        aerc.enable = true;
    };
}
