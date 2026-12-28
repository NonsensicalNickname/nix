{ pkgs, ... }:
let
    sitesRepo = pkgs.fetchgit {
        url = "https://git.cdwn.gay/personal-site";
        rev = "850a8b9f5182aff42f183cb08a7fdeffbbc0a0fb";
        hash = "sha256-z4UwRpNZKxVkUNZxEfftTZ3O4eNicH6+RkS9pQvIbhc=";
    };

    pkgPath = "${pkgs._9base}/bin ${pkgs.coreutils}/bin ${pkgs.gawk}/bin ${pkgs.recutils}/bin";
    pkgPathColon = pkgs.lib.replaceString " " ":" pkgPath;

    initrcFile = pkgs.writeTextFile {
        name = "initrc.local";
        text = ''
            plan9port=${pkgs._9base}
            path=($plan9port/bin . ./bin ./bin/contrib ${pkgPath})

            debug=true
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

    postTemplate = pkgs.writeTextFile {
        name = "template.templ";
        text = ''
            <li class="goralog-article-box">
                <div class="goralog-title"><a href="{{filename}}">{{title}}</a></div>
                <div class="goralog-date">{{date}}</div>
                <div class="goralog-article-description">{{description}}</div>
            </li>
        '';
    };

    dirdir = pkgs.fetchgit {
        url = "https://github.com/RisingThumb/dirdir";
        rev = "584ed1be527ce461d92815f9605991ac42762be7";
        hash = "sha256-vw7AVxxmj9LhJZNGSIPoP+xO9yVrqPQaemwCnSCAwbY=";
    };

    commentsDir = "/var/www/cdwn.gay/comments";

    bridge = pkgs.stdenv.mkDerivation {
        pname = "bridge";
        version = "1.0";

        src = pkgs.fetchgit {
            url = "https://github.com/RisingThumb/bridge";
            rev = "4827dc42cb823841f9025c76d6e1b27bfa5eb9db";
            hash = "sha256-MDJvc5FooUPIyh7hP4+2EmQAdnMMNURkJYfW5MpDNus=";
        };

        installPhase = ''
            mkdir $out
            cp -r * $out/

            substituteInPlace $out/app.rc \
                --replace-fail \
                    "comments_dir=\$sitedir\$req_path'_werc/comments'" \
                    "comments_dir='${commentsDir}/'\$req_path"  
        '';
    };

    goralog = pkgs.stdenv.mkDerivation {
        pname = "goralog";
        version = "1.0";

        src = pkgs.fetchgit {
            url = "https://github.com/RisingThumb/goralog";
            rev = "9c571a9f0a31db5fce50fcd980d57e7c867e7dd5";
            hash = "sha256-7fuM2UbebhkByafAlZBrZtraBpYOM9FPeni4xpyCBgc=";
        };

        installPhase = ''
            mkdir $out
            cp -r * $out/

            rm $out/template.templ
            cp ${postTemplate} $out/post.templ

            substituteInPlace $out/app.rc $out/new_post.tpl \
                --replace-fail "dos2unix" "${pkgs.dos2unix}/bin/dos2unix" \

            # /blog comes from goralog_base_dir in metadata
            substituteInPlace $out/app.rc \
                --replace-fail \
                    "sed 's|sites/|https://|g;s|.md||g;s|.tpl||g;s|.html||g'" \
                    "sed 's|^filename: .*/blog|filename: /blog|;s|\\.md$||;s|\\.tpl$||;s|\\.html$||'"

            substituteInPlace $out/rss2* \
                --replace-fail "/usr/bin" "${pkgs._9base}/bin"
        '';
    };

    metadata = pkgs.fetchgit {
        url = "https://github.com/RisingThumb/metadata";
        rev = "eb03040af0db038f9a203a239bdf9aad65914bdc";
        hash = "sha256-e/u4SpPywOemNSFMeKvJIjIVePM3p9OtmNhsnPnWsYk=";
    };

    barf = pkgs.fetchgit {
        url = "git://shithub.us/sl/barf";
        rev = "1668b09fd6bcbc94a5ad9acde917de358424cf75";
        hash = "sha256-+SFjzu77zskm+go2Xt9Ty1Mg1IiaL0VFpyzX/zSo6aY=";
    };

    usersFile = pkgs.writeTextFile {
        name = "users";
        text = ''
            user ceridwen:${builtins.readFile ./password}
            group admin:ceridwen
        '';
    };

    userTree = pkgs.stdenv.mkDerivation {
        pname = "userTree";
        version = "1.0";

        src = dirOf usersFile;

        installPhase = ''
            mkdir $out

            file=${baseNameOf usersFile}

            local IFS="\n"
            while read -r line; do
                type="$(echo "$line" | cut -d ' ' -f 1)"
                body="$(echo "$line" | cut -d ' ' -f 2)"

                if [[ $type = user ]]; then
                    local IFS=" "
                    name="$(echo $body | cut -d ":" -f 1)"
                    pw="$(echo $body | cut -d ":" -f 2)"

                    mkdir "$out"/$name
                    echo $pw >> "$out"/$name/password
                elif [[ $type = group ]]; then
                    local IFS=","
                    name="$(echo $body | cut -d ":" -f 1)"
                    members="$(echo $body | cut -d ":" -f 2)"

                    mkdir "$out"/$name
                    local IFS=" "
                    for member in $members; do
                        echo "$member" >> "$out"/$name/members
                    done
                fi
            done < "$file"
        '';
    };

    werc = pkgs.stdenv.mkDerivation {
        pname = "werc";
        version = "1.0";

        buildInputs = with pkgs; [
            _9base
            recutils
            dos2unix
        ];

        src = pkgs.applyPatches {
            src = pkgs.fetchgit {
                url = "git://shithub.us/sl/werc";
                rev = "557b2eb813cdcf251fd509dbb7c959dcc1760b2e";
                hash = "sha256-x+k0aPmve8nFmYAGW/nAoe+FRPezfD3zMDBZbgLbBvA=";
            };

            patches = [ "${sitesRepo}/risingthumb_cgilib.patch" ];
        };

        installPhase = ''
            mkdir $out
            cp -r * $out/

            substituteInPlace $out/bin/werc.rc \
                --replace-fail "/bin/rc" "${pkgs._9base}/bin/rc" \
                --replace-fail \
                'path=(. /bin ./bin)' \
                'path=(. /bin ./bin ${pkgPath})'

            substituteInPlace $out/bin/cgilib.rc \
                --replace-fail "/usr/bin" "${pkgs.coreutils}/bin"

            substituteInPlace $out/bin/aux/bpst.rc \
                --replace-fail "/bin/date" "${pkgs._9base}/bin/date"

            substituteInPlace $out/bin/werclib.rc \
                --replace-fail "\$werc_root/etc/users" "${userTree}"

            cp ${initrcFile} $out/etc/initrc.local

            rm -rf $out/apps/bridge $out/apps/dirdir
            cp -r ${bridge} $out/apps/bridge
            cp -r ${dirdir} $out/apps/dirdir

            cp -r ${barf} $out/apps/barf
            cp -r ${goralog} $out/apps/goralog
            cp -r ${metadata} $out/apps/metadata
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

    bindMounts = {
        "${commentsDir}" = {
            hostPath = "/home/ceri/cdwn.gay/comments";
            isReadOnly = false;
        };
    };

    extraConfig =
        let
            wercCgi = pkgs.writeShellScript "werc-cgi.rc" ''
                cd ${werc}/bin
                export PATH="${pkgPathColon}"
                exec ${pkgs._9base}/bin/rc ./werc.rc
            '';
        in
        {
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
