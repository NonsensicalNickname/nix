{
    inputs,
    pkgs,
    config,
    ...
}:
let
    sitesPath = "/var/www/sites";

    sitesRepo = pkgs.fetchgit {
        url = "https://git.cdwn.gay/personal-site";
        rev = "850a8b9f5182aff42f183cb08a7fdeffbbc0a0fb";
        hash = "sha256-z4UwRpNZKxVkUNZxEfftTZ3O4eNicH6+RkS9pQvIbhc=";
    };
in
{
    name = "web";
    number = 3;
    allowedTCPPorts = [
        80
        443
    ];

    bindMounts = {
        "${sitesPath}" = {
            hostPath = "/home/ceri/personal-site";
            isReadOnly = false;
        };
    };

    extraModules = [
        inputs.werc-flake.nixosModules.werc
    ];

    extraConfig = {
        services.werc = {
            enable = true;
            packageOverrides = (
                old: {
                    src = pkgs.applyPatches {
                        src = pkgs.fetchgit {
                            url = "git://shithub.us/sl/werc";
                            rev = "557b2eb813cdcf251fd509dbb7c959dcc1760b2e";
                            hash = "sha256-x+k0aPmve8nFmYAGW/nAoe+FRPezfD3zMDBZbgLbBvA=";
                        };

                        patches = [ "${sitesRepo}/risingthumb_cgilib.patch" ];
                    };

                    installPhase = (old.installPhase or "") + ''
                        substituteInPlace $out/bin/cgilib.rc \
                            --replace-fail "/usr/bin" "${pkgs.coreutils}/bin"
                    '';
                }
            );

            inherit sitesPath;
            inherit (import ./apps.nix pkgs) apps;

            extraConfig = "formatter=(fltr_cache md2html.awk)";
            users = [
                {
                    name = "ceridwen";
                    passwordCommand = "cat ${config.age.secrets.website-admin.path}";
                }
                {
                    name = "admin";
                    members = "ceridwen";
                }
            ];
        };
    };
    nginxHost = {
        name = "cdwn.gay";
        value = {
            forceSSL = true;
            enableACME = true;

            locations."/" = {
                proxyPass = "http://10.100.0.3:80";
            };
        };
    };
}
