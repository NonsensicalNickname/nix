{ inputs, ... }:
{
    environment.systemPackages = [
        inputs.agenix.packages.x86_64-linux.default
    ];

    age.identityPaths = [
        "/home/ceri/.ssh/secrets_ed25519"
    ];

    age.secrets = {
        email-app-password = {
            file = ./email-app-password.age;
            owner = "ceri";
            mode = "1400";
        };

        website-admin = {
            file = ./website-admin.age;
            owner = "ceri";
            mode = "1400";
        };
    };
}
