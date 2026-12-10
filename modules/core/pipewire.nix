{ pkgs, ... }:
{
  services.pulseaudio.enable = false;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # lowLatency.enable = true;

    # Never idle-suspend the FIIO USB DAC: its firmware wedges when the
    # device is closed and reopened, hanging the whole audio stack.
    wireplumber.extraConfig."99-fiio-no-suspend" = {
      "monitor.alsa.rules" = [
        {
          matches = [ { "node.name" = "~alsa_output.usb-XQD_Technology.*"; } ];
          actions.update-props."session.suspend-timeout-seconds" = 0;
        }
      ];
    };
  };
  hardware.alsa.enablePersistence = true;

  # FIIO DSP Audio USB DAC (3302:3bc2) has buggy firmware that stops answering
  # UAC2 clock requests (err -110) and wedges the whole audio stack.
  # 0x84961 = GET_SAMPLE_RATE | SKIP_CLOCK_SELECTOR | IGNORE_CLOCK_SOURCE
  #         | CTL_MSG_DELAY (20ms) | IFACE_DELAY | IGNORE_CTL_ERROR | IFACE_SKIP_CLOSE
  boot.extraModprobeConfig = ''
    options snd_usb_audio quirk_flags=3302:3bc2:0x84961
  '';
  environment.systemPackages = with pkgs; [ pulseaudioFull ];
}
