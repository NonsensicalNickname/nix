{ pkgs, ... }:
let
    sitesRepo = pkgs.fetchgit {
        url = "https://git.cdwn.gay/personal-site";
        rev = "713d352a984a273dbd24689a042fe7f015adb938";
        hash = "sha256-c3GntOUzdPi8x+lAivlXQV8+HrFQmbdbKrh68p7u100=";
    };

    initrcFile = pkgs.writeTextFile {
        name = "initrc.local";
        text = ''
            plan9port=${pkgs._9base}
            path=($plan9port/bin ${pkgs.coreutils}/bin ${pkgs.gawk}/bin . ./bin ./bin/contrib)

            debug=false
            enabled_apps=()

            # left as a TODO

            # Set this to your favorite markdown formatter, eg., markdown.pl (fltr_cache
            # takes as an argument a filter, in the default configuration markdown.pl, that
            # caches output) Note that some werc components assume a markdown-like
            # formatter, but all major functionality should should be formatter agnostic.
            #formatter=(fltr_cache markdown.pl)
            formatter=(fltr_cache md2html.awk)	

            sitesdir=${sitesRepo}
        '';
    };

    wercCgi = pkgs.writeShellScript "werc-cgi.rc" ''
        cd ${werc}/bin
        export PATH="${pkgs._9base}/bin:${pkgs.gawk}/bin:${pkgs.coreutils}/bin"
        exec ${pkgs._9base}/bin/rc ./werc.rc
    '';

    bridge = pkgs.fetchgit {
        url = "https://github.com/RisingThumb/bridge";
        rev = "4827dc42cb823841f9025c76d6e1b27bfa5eb9db";
        hash = "sha256-MDJvc5FooUPIyh7hP4+2EmQAdnMMNURkJYfW5MpDNus=";
    };

    dirdir = pkgs.fetchgit {
        url = "https://github.com/RisingThumb/dirdir";
        rev = "584ed1be527ce461d92815f9605991ac42762be7";
        hash = "sha256-vw7AVxxmj9LhJZNGSIPoP+xO9yVrqPQaemwCnSCAwbY=";
    };

    barf = pkgs.fetchgit {
        url = "git://shithub.us/sl/barf";
        rev = "1668b09fd6bcbc94a5ad9acde917de358424cf75";
        hash = "sha256-+SFjzu77zskm+go2Xt9Ty1Mg1IiaL0VFpyzX/zSo6aY=";
    };

    werc = pkgs.stdenv.mkDerivation {
        pname = "werc";
        version = "1.0";

        buildInputs = with pkgs; [
            _9base
        ];

        src = pkgs.fetchgit {
            url = "git://shithub.us/sl/werc";
            rev = "557b2eb813cdcf251fd509dbb7c959dcc1760b2e";
            hash = "sha256-x+k0aPmve8nFmYAGW/nAoe+FRPezfD3zMDBZbgLbBvA=";
        };

        installPhase = ''
            mkdir $out
            cp -r * $out/

            substituteInPlace $out/bin/werc.rc \
                --replace-fail "/bin/rc" "${pkgs._9base}/bin/rc" \
                --replace-fail \
                'path=(. /bin ./bin)' \
                'path=(. /bin ./bin ${pkgs.coreutils}/bin ${pkgs.gawk}/bin ${pkgs._9base}/bin)'

            substituteInPlace $out/bin/cgilib.rc \
                --replace-fail "/bin/echo" "${pkgs._9base}/bin/echo"

            substituteInPlace $out/bin/aux/bpst.rc \
                --replace-fail "/bin/date" "${pkgs._9base}/bin/date"

            cp ${initrcFile} $out/etc/initrc.local

            rm -rf $out/apps/bridge $out/apps/dirdir
            cp -r ${bridge} $out/apps/bridge
            cp -r ${dirdir} $out/apps/dirdir
            cp -r ${barf} $out/apps/barf
        '';
    };
in
{
    name = "web";
    number = 3;
    allowedTCPPorts = [
        80
        443
    ];
    extraConfig = {
        services.lighttpd = {
            enable = true;
            configText = ''
                server.modules = (
                  "mod_alias",
                  "mod_cgi",
                  "mod_rewrite"
                )

                server.document-root = "${werc}/pub"

                index-file.names = ( )

                alias.url += (
                  "/werc.rc" => "${wercCgi}"
                )

                cgi.assign = (
                  ".rc" => ""
                )

                url.rewrite-once = (
                  "^/$" => "/werc.rc"
                )

                server.error-handler-404 = "/werc.rc"
                server.dir-listing = "disable"
            '';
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
