{ ... }:
{
    name = "web";
    number = 3;
    allowedTCPPorts = [
        80
        443
    ];
    extraConfig = {
        environment.etc."web/index.html" = {
            enable = true;
            text = ''
                <head>
                    <meta charset="utf-8" />
                    <title>ceridwen</title>
                </head>

                <h1>hi im ceridwen (17, she/it, sydney australia)</h1>
                <h2>moar website coming soon maybe</h2>
                <p>
                    i like programming languages, functional programming, nixos, and sometimes computer graphics.
                    my projects are currently on 
                    <a href="https://codeberg.org/ceridwen15">codeberg</a>, and my github account used for contributions is 
                    <a href="https://github.com/NonsensicalNickname">here</a>
                </p>

                <h3>contact me</h3>
                <ul>
                    <li>email me: me [at] cdwn [dot] gay</li>  
                    <li>talk to me on matrix: @ceridwen:matrix.cdwn.gay</li>
                    <li>telex me: i wish</li>  
                </ul>

                <h3>subdomains</h3>
                <ul>
                    <li><a href="https://git.cdwn.gay">git.cdwn.gay</a>, a WIP cgit instance for my projects</li>
                </ul>
            '';
        };

        services.lighttpd = {
            enable = true;
            document-root = "/etc/web/";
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
