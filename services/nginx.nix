{ pkgs, primaryUser, ... }:
let
  upstream = "10.10.0.2";

  mkProxy = port: {
    forceSSL = true;
    enableACME = true;
    locations."/" = {
      proxyPass = "http://${upstream}:${toString port}";
    };
  };

  mkWsProxy =
    port:
    (mkProxy port)
    // {
      locations."/" = {
        proxyPass = "http://${upstream}:${toString port}";
        proxyWebsockets = true;
      };
    };

  mkHttpsProxy = port: {
    forceSSL = true;
    enableACME = true;
    locations."/" = {
      proxyPass = "https://${upstream}:${toString port}";
      extraConfig = "proxy_ssl_verify off;";
    };
  };
in
{
  environment.persistence."/persist".directories = [
    {
      directory = "/var/lib/acme";
      user = "acme";
      group = "acme";
      mode = "0750";
    }
    {
      directory = "/var/www/cyperpunk.de";
      user = primaryUser;
      group = "nginx";
      mode = "0755";
    }
  ];

  networking.firewall.allowedTCPPorts = [
    80
    443
    12222
    9003
    25
    465
    993
  ];

  systemd.tmpfiles.rules = [
    # Since impermanence and tmpfiles clash against each other
    # persist needs set the permission, so /var/www
    # is always mounted with the right ones instead of std 0750
    "d /persist/var/www 0755 root root -"
    "d /var/www/cyperpunk.de 0755 ${primaryUser} nginx -"
  ];

  security.acme = {
    acceptTerms = true;
    defaults.email = "phil.keier@hotmail.com";
  };

  services.nginx = {
    enable = true;
    recommendedProxySettings = true;
    recommendedTlsSettings = true;
    recommendedOptimisation = true;
    recommendedGzipSettings = true;

    additionalModules = [ pkgs.nginxModules.subsFilter ];

    streamConfig = ''
      server {
        listen 12222;
        proxy_pass ${upstream}:12222;
      }

      server {
        listen 9003;
        proxy_pass ${upstream}:9003;
      }

      # Mail
      server {
        listen 195.90.219.9:25;
        proxy_pass ${upstream}:25;
      }

      server {
        listen 465;
        proxy_pass ${upstream}:465;
      }

      server {
        listen 993;
        proxy_pass ${upstream}:993;
      }
    '';

    virtualHosts = {
      # controller services (proxied to upstream tailscale node)
      "git.cyperpunk.de" = (mkProxy 9000) // {
        extraConfig = ''
          client_max_body_size 8192m;
          proxy_read_timeout 600s;
          proxy_send_timeout 600s;
          proxy_request_buffering off;
          proxy_buffering off;
        '';
        locations = (mkProxy 9000).locations // {
          "= /dashboard" = {
            alias = "${./forgejo/forgejo-dashboard.html}";
            extraConfig = ''
              default_type text/html;
              add_header Cache-Control "no-cache";
            '';
          };

          "/ci/" = {
            proxyPass = "http://${upstream}:8002";
            proxyWebsockets = true;
            extraConfig = ''
              proxy_set_header X-Forwarded-Proto $scheme;
              proxy_set_header X-Forwarded-Host $host;
            '';
          };
        };
      };
      "search.cyperpunk.de" = mkProxy 11080;
      "vault.cyperpunk.de" = mkWsProxy 8222;
      "calvin.cyperpunk.de" = mkWsProxy 15006;
      "auth.cyperpunk.de" = mkHttpsProxy 8444;
      "dash.cyperpunk.de" = mkWsProxy 15005;

      "mail.cyperpunk.de" = {
        locations."/".proxyPass = "http://${upstream}:80";
      };

      "www.cyperpunk.de" = {
        forceSSL = true;
        enableACME = true;
        root = "/var/www/cyperpunk.de";
        locations = {
          "/" = {
            tryFiles = "$uri $uri.html $uri/ =404";
          };
          "/jellyfin" = {
            proxyPass = "http://${upstream}:8096";
            proxyWebsockets = true;
            extraConfig = ''
              proxy_buffering off;
            '';
          };
          "/grafana" = {
            proxyPass = "http://${upstream}:2342";
            proxyWebsockets = true;
            extraConfig = ''
              add_header X-Frame-Options "";
              add_header Content-Security-Policy "frame-ancestors *";
            '';
          };
          "/jupyter/" = {
            proxyPass = "http://${upstream}:8000/jupyter/";
            proxyWebsockets = true;
            extraConfig = ''
              proxy_set_header X-Scheme $scheme;
              proxy_buffering off;
              proxy_read_timeout 86400s;
            '';
          };
          "/hydra/" = {
            proxyPass = "http://${upstream}:3000/";
            proxyWebsockets = true;
            extraConfig = ''
              	proxy_set_header X-Forwarded-Proto $scheme;
              	proxy_set_header X-Forwarded-Host $host;
              	proxy_set_header X-Forwarded-Path /hydra;
              	proxy_set_header X-Request-Base "https://www.cyperpunk.de/hydra";
              	proxy_set_header Accept-Encoding "";
              	sub_filter_once off;
              	sub_filter_types text/html text/css application/javascript;
              	sub_filter 'http://www.cyperpunk.de/static' 'https://www.cyperpunk.de/hydra/static';
              	sub_filter 'http://www.cyperpunk.de/login' 'https://www.cyperpunk.de/hydra/login';
              	sub_filter ' href="/' ' href="/hydra/';
              	sub_filter ' src="/' ' src="/hydra/';
              	sub_filter ' action="/' ' action="/hydra/';
                sub_filter '</head>' '<link rel="stylesheet" href="https://www.cyperpunk.de/hydra-theme/mocha.css"></head>';
            '';
          };
          "= /hydra-theme/mocha.css" = {
            alias = "${./hydra/hydra-theme.css}";
            extraConfig = ''
              add_header Cache-Control "no-cache";
            '';
          };
        };
      };
    };
  };
}
