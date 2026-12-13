{ pkgs, ... }:
let
    cgitPackage = pkgs.cgit.overrideAttrs (old: {
        postInstall = (old.postInstall or "") + ''
            cp ${./cgit.css} $out/cgit/cgit.css
            cp ${./cgit-footer.html} $out/cgit/cgit-footer.html
            cp ${./syntax-highlighting.py} $out/cgit/syntax-highlighting.py
        '';
    });

    pythonEnv = pkgs.python314.withPackages (ps: [
        ps.pygments
        ps.catppuccin
    ]);

    syntaxHighlighter = pkgs.writeShellScript "cgit-syntax-highlighting" ''
        exec ${pythonEnv}/bin/python3 ${cgitPackage}/cgit/syntax-highlighting.py "$@"
    '';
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
            gitHttpBackend.enable = true;
            gitHttpBackend.checkExportOkFiles = false;
            package = cgitPackage;

            settings = {
                css = "/cgit.css";
                # TODO:
                # logo, perhaps email-filter
                enable-blame = true;
                enable-commit-graph = true;
                enable-follow-links = true;
                enable-log-filecount = true;
                enable-log-linecount = true;
                remove-suffix = true;

                source-filter = "${syntaxHighlighter}";
                about-filter = "${cgitPackage}/lib/cgit/filters/about-formatting.sh";

                footer = "${cgitPackage}/cgit/cgit-footer.html";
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

                robots = "noindex, nofollow";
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
            extraGitoliteRc = ''
                $RC{UMASK} = 0027;
                $RC{WRITER_CAN_UPDATE_DESC} = 1;
            '';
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
