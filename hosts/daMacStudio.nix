{ ... }:

{
  # Let the GPU wire more of the 512 GB for oMLX. The macOS default (Metal's
  # recommended working set, ~464 GiB) caps oMLX below what two resident models
  # plus their KV caches need. 498073 MB (~486 GiB) is the value oMLX's memory
  # enforcer suggests, leaving ~25 GiB for macOS. Resets on reboot, hence a
  # boot-time daemon; check with `sysctl iogpu.wired_limit_mb`.
  launchd.daemons.iogpu-wired-limit.serviceConfig = {
    ProgramArguments = [ "/usr/sbin/sysctl" "-w" "iogpu.wired_limit_mb=498073" ];
    RunAtLoad = true;
  };

  homebrew = {

    taps = [
      {
        name = "jundot/omlx";
        clone_target = "https://github.com/jundot/omlx";
      }
    ];

    brews = [
      "cmake"
      "colima"
      "dav1d"
      "devcontainer"
      "docker"
      "ffmpeg"
      "lame"
      "libvmaf"
      "libvpx"
      {
        name = "jundot/omlx/omlx";
        trusted = true;
        start_service = true; # local LLM server on 127.0.0.1:8000, models in ~/.omlx/models
      }
      "opus"
      { name = "oven-sh/bun/bun"; trusted = true; }
      "sdl2"
      "signal-cli"
      "svt-av1"
      "x264"
      "x265"
    ];

    casks = [
      "discord"
      "gstreamer-runtime"
      "handbrake-app"
      "lm-studio"
      "mac-mouse-fix"
    ];
  };
}
