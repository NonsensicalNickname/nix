{ pkgs, ... }:
let
    cgitPackage = pkgs.cgit;
in
{
    name = "cgit";
    number = 5;
    allowedTCPPorts = [
        80
        2222
    ];
    needsNetwork = true;
    extraConfig = {
        services.cgit."git.cdwn.gay" = {
            user = "git";
            group = "git";
            enable = true;
            package = cgitPackage;
            gitHttpBackend.enable = true;
            gitHttpBackend.checkExportOkFiles = false;

            settings = {
                # TODO:
                # css and logo
                # perhaps email-filter
                enable-blame = true;
                enable-commit-graph = true;
                enable-follow-links = true;
                enable-log-filecount = true;
                enable-log-linecount = true;
                remove-suffix = true;

                source-filter = "${cgitPackage}/lib/cgit/filters/syntax-highlighting.py";
                about-filter = "${cgitPackage}/lib/cgit/filters/about-formatting.sh";

                footer = "woof!!";
                max-stats = "year";
                root-title = "git.cdwn.gay";
                root-desc = "ceridwen's projects";
                readme = [
                    ":README.md"
                    ":README"
                ];

                clone-url = [
                    "https://git.cdwn.gay/$CGIT_REPO_URL"
                    "ssh://git@git.cdwn.gay:2222/$CGIT_REPO_URL"
                ];
                project-list = "/srv/git/projects.list";
                enable-git-config = true;
            };

            scanPath = "/srv/git/repositories";
        };

        users.users."git".enable = true;

        services.gitolite = {
            enable = true;
            user = "git";
            group = "git";
            description = "ceridwen";
            adminPubkey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINx9SwAa8vqmIIj1f0xxgqvEjrmggS6hC1a0ylHuFdcw ceri@andropov";
            dataDir = "/srv/git";
        };

        programs.git = {
            enable = true;
            config.init.defaultBranch = "main";
        };

        services.openssh = {
            enable = true;
            ports = [ 22 ];
            settings.PasswordAuthentication = false;
        };

        users.users."git".openssh.authorizedKeys.keys = [
            "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAYRz8gcRysrisod32rt4r2NSdcarg+fy0WPgf7LJP04 ceri@goose"
            "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINx9SwAa8vqmIIj1f0xxgqvEjrmggS6hC1a0ylHuFdcw ceri@andropov"
        ];
    };

    nginxHost = {
        name = "git.cdwn.gay";
        value = {
            forceSSL = true;
            enableACME = true;

            locations."/" = {
                proxyPass = "http://10.100.0.5:80";
            };
        };
    };
}
