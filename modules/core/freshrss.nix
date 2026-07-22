{ config, ... }:
let
  sessionDir = "${config.services.freshrss.dataDir}/sessions";
in
{
  services.freshrss = {
    enable = true;
    baseUrl = "http://localhost";
    virtualHost = "localhost";
    defaultUser = "admin";
    # No login: localhost-only personal reader. Anyone who can reach the page
    # is admin, so do not expose port 80 to an untrusted network.
    authType = "none";
    # sqlite backend: no separate database server needed.
    database.type = "sqlite";
  };

  # FreshRSS relies on PHP's default session.save_path, which is unset in the
  # php.ini and does not resolve to a writable location under the hardened
  # php-fpm sandbox. Sessions (and the login CSRF token) are then silently
  # dropped, so every login POST fails with 403. Point sessions at a writable
  # directory under the data dir.
  services.phpfpm.pools.freshrss.settings = {
    "php_admin_value[session.save_path]" = sessionDir;
  };

  systemd.tmpfiles.rules = [
    "d ${sessionDir} 0700 freshrss freshrss -"
  ];
}
