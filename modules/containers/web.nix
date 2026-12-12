{ pkgs, ... }:
let
    sitesRepo = pkgs.fetchgit {
        url = "https://git.cdwn.gay/personal-site";
        rev = "048d82bb1ed61f808fd24abcd1a0733975c06c8e";
        hash = "sha256-5gf0/JwRmkq1IeNl3ytvYPdj1iS7wTbA/7IcOII2dAc=";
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
            cp -r sites/default.cat-v.org $out/sites/localhost

            substituteInPlace $out/bin/werc.rc \
                --replace-fail "/bin/rc" "${pkgs._9base}/bin/rc" \
                --replace-fail \
                'path=(. /bin ./bin)' \
                'path=(. /bin ./bin ${pkgs.coreutils}/bin ${pkgs.gawk}/bin ${pkgs._9base}/bin)'

            substituteInPlace $out/bin/cgilib.rc \
                --replace-fail "/bin/echo" "${pkgs._9base}/bin/echo"

            cp ${initrcFile} $out/etc/initrc.local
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
