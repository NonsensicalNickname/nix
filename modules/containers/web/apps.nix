pkgs:
let
    mkApp =
        app:
        pkgs.stdenv.mkDerivation {
            pname = app.name;
            version = "1.0";
            inherit (app) src;

            installPhase = ''
                mkdir -p $out
                cp -r * $out/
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
in
{
    apps =
        (map mkApp [
            {
                name = "bridge";
                src = pkgs.fetchgit {
                    url = "https://github.com/RisingThumb/bridge";
                    rev = "4827dc42cb823841f9025c76d6e1b27bfa5eb9db";
                    hash = "sha256-MDJvc5FooUPIyh7hP4+2EmQAdnMMNURkJYfW5MpDNus=";
                };
            }

            {
                name = "dirdir";
                src = pkgs.fetchgit {
                    url = "https://github.com/RisingThumb/dirdir";
                    rev = "584ed1be527ce461d92815f9605991ac42762be7";
                    hash = "sha256-vw7AVxxmj9LhJZNGSIPoP+xO9yVrqPQaemwCnSCAwbY=";
                };
            }

            {
                name = "metadata";
                src = pkgs.fetchgit {
                    url = "https://github.com/RisingThumb/metadata";
                    rev = "eb03040af0db038f9a203a239bdf9aad65914bdc";
                    hash = "sha256-e/u4SpPywOemNSFMeKvJIjIVePM3p9OtmNhsnPnWsYk=";
                };
            }

            {
                name = "barf";
                src = pkgs.fetchgit {
                    url = "git://shithub.us/sl/barf";
                    rev = "1668b09fd6bcbc94a5ad9acde917de358424cf75";
                    hash = "sha256-+SFjzu77zskm+go2Xt9Ty1Mg1IiaL0VFpyzX/zSo6aY=";
                };
            }
        ])
        ++ [
            (pkgs.stdenv.mkDerivation {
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
            })
        ];
}
