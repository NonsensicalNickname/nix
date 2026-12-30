let
    ceridwenSecrets = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIM8wgAowUsbo8EZbiVOtu3T7UVSQvJ/PhD7C+CoTMy91 ceri@andropov";
in
{
    "email-app-password.age".publicKeys = [
        ceridwenSecrets
    ];

    "website-admin.age".publicKeys = [
        ceridwenSecrets
    ];
}
