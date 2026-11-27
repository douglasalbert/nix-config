{ ... }:

{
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
