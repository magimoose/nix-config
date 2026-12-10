{ inputs, pkgs, ... }:
{
  programs.firefox = {
    enable = true;
    policies = {
      # Block the reddit feed, but allow single posts (for example, from search results)
      WebsiteFilter = {
        Block = [ "*://*.reddit.com/*" ];
        Exceptions = [ "*://*.reddit.com/r/*/comments/*" ];
      };
      # New reddit changes pages without a page load, so WebsiteFilter misses links to the feed.
      # Old reddit loads a full page for each link.
      ExtensionSettings."{9063c2e9-e07c-4c2c-9646-cfe7ca8d0498}" = {
        install_url = "https://addons.mozilla.org/firefox/downloads/latest/old-reddit-redirect/latest.xpi";
        installation_mode = "force_installed";
      };
    };
  };
}
