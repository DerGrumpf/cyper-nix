{
  config,
  pkgs,
  primaryUser,
  ...
}:
let
  jf = "http://127.0.0.1:8096/jellyfin";
  secretPath = config.sops.secrets."kanidm/jellyfin_secret".path;
  apiKeyPath = config.sops.secrets."services/jellyfin/apikey".path;

  ssoVersion = "4.0.0.4";
  ssoPlugin = pkgs.fetchzip {
    url = "https://github.com/9p4/jellyfin-plugin-sso/releases/download/v${ssoVersion}/sso-authentication_${ssoVersion}.zip";
    hash = "sha256-MJTyE6CeVLk7mlugauJ/F6bpi1kYwNtzNmQeH3+CFeQ=";
    stripRoot = false;
  };
  installSso = pkgs.writeShellScript "install-jellyfin-sso" ''
    d=/var/lib/jellyfin/plugins/SSO-Auth_${ssoVersion}
    install -d -o ${config.services.jellyfin.user} -g ${config.services.jellyfin.group} /var/lib/jellyfin/plugins "$d"
    cp -rT ${ssoPlugin} "$d"
    chown -R ${config.services.jellyfin.user}:${config.services.jellyfin.group} "$d"
    chmod -R u+w "$d"
  '';
in
{
  sops.secrets = {
    "services/jellyfin/${primaryUser}" = {
      owner = config.services.jellyfin.user;
      group = config.services.jellyfin.group;
      mode = "0440";
    };
    "services/jellyfin/apikey" = {
      owner = config.services.jellyfin.user;
      group = config.services.jellyfin.group;
      mode = "0440";
    };
    "kanidm/jellyfin_secret" = {
      group = "kanidm";
      mode = "0440";
    };
  };

  environment.persistence."/persist".directories = [
    {
      directory = "/var/lib/jellyfin";
      user = config.services.jellyfin.user;
      group = config.services.jellyfin.group;
      mode = "0700";
    }
  ];

  services = {
    declarative-jellyfin = {
      enable = true;
      openFirewall = true;

      system = {
        serverName = "Cyperflix";
        trickplayOptions = {
          enableHwAcceleration = true;
          enableHwEncoding = true;
        };
        pluginRepositories = [
          {
            content = {
              Enabled = true;
              Name = "Jellyfin Stable";
              Url = "https://repo.jellyfin.org/files/plugin/manifest.json";
            };
            tag = "RepositoryInfo";
          }
          {
            content = {
              Enabled = true;
              Name = "SSO";
              Url = "https://raw.githubusercontent.com/9p4/jellyfin-plugin-sso/manifest-release/manifest.json";
            };
            tag = "RepositoryInfo";
          }
        ];
      };

      network = {
        baseUrl = "/jellyfin";
        requireHttps = true;
      };

      apikeys.SSO.keyPath = apiKeyPath;

      branding.loginDisclaimer = ''
        <form action="/jellyfin/sso/OID/start/kanidm">
          <button class="raised block emby-button button-submit">Sign in with Kanidm (SSO)</button>
        </form>
      '';

      libraries = {
        Movies = {
          enabled = true;
          contentType = "movies";
          pathInfos = [ "/storage/backup/jellyfin/Movies" ];
        };
        Shows = {
          enabled = true;
          contentType = "tvshows";
          pathInfos = [ "/storage/backup/jellyfin/Shows" ];
        };
      };

      users.${primaryUser} = {
        mutable = false;
        hashedPasswordFile = config.sops.secrets."services/jellyfin/${primaryUser}".path;
        permissions.isAdministrator = true;
      };
    };

    kanidm.provision = {
      groups.jellyfin_admins.members = [ primaryUser ]; # only admin

      systems.oauth2.jellyfin = {
        displayName = "Jellyfin";
        originUrl = "https://www.cyperpunk.de/jellyfin/sso/OID/redirect/kanidm";
        originLanding = "https://www.cyperpunk.de/jellyfin/";
        basicSecretFile = secretPath;
        preferShortUsername = true;
        scopeMaps.jellyfin_users = [
          "openid"
          "profile"
          "email"
          "jellyfin_roles"
        ];
        claimMaps.jellyfin_roles = {
          joinType = "array";
          valuesByGroup = {
            jellyfin_users = [ "user" ];
            jellyfin_admins = [ "admin" ];
          };
        };
      };
    };
  };

  # Pushes the plugin config via its API (re-applied on every start)
  systemd.services = {
    jellyfin-sso-config = {
      description = "Configure Jellyfin SSO plugin (Kanidm)";
      wantedBy = [ "multi-user.target" ];
      after = [
        "jellyfin.service"
        "kanidm.service"
      ];
      requires = [ "jellyfin.service" ];
      path = [
        pkgs.curl
        pkgs.jq
      ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      script = ''
        key=$(cat ${apiKeyPath})
        body=$(jq -n --arg s "$(cat ${secretPath})" '{
          oidEndpoint: "https://auth.cyperpunk.de/oauth2/openid/jellyfin/",
          oidClientId: "jellyfin",
          oidSecret: $s,
          enabled: true,
          enableAuthorization: true,
          enableAllFolders: true,
          roles: ["user"],
          adminRoles: ["admin"],
          roleClaim: "jellyfin_roles",
          oidScopes: ["jellyfin_roles"],
          schemeOverride: "https"
        }')
        for i in $(seq 1 30); do
          if curl -fsS -X POST -H 'Content-Type: application/json' \
               -H "Authorization: MediaBrowser Token=\"$key\"" \
               --data "$body" ${jf}/sso/OID/Add/kanidm; then
            exit 0
          fi
          sleep 2
        done
        exit 1
      '';
    };
    jellyfin.serviceConfig.ExecStartPre = [ "+${installSso}" ];
  };
}
