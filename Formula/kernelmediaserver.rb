class Kernelmediaserver < Formula
  desc "Self-hosted media server for Live TV, movies, and TV shows"
  homepage "https://kernelmedia.tv"
  version "0.9.5"
  license "BSL-1.1"

  on_arm do
    url "https://api.kernelmedia.tv/downloads/public/free/darwin-arm64"
    sha256 "672dd59d7a88087f11732e8f4200238427b82db799469fb997e239e41c1826c0"
  end

  on_intel do
    url "https://api.kernelmedia.tv/downloads/public/free/darwin-amd64"
    sha256 "1ee52d1a530c1483cf916961bdae0cdc60d8c969bb49f12d68fe750b48a21ccd"
  end

  def install
    # Archive layout is a single top-level <platform>/ dir, which brew strips
    # on unpack, so we're already inside it here. It holds the server
    # binary (named `kernel`), the transcoder binary (`kernel-transcoder`,
    # installed by the separate `kernelmediaservernode` formula), and binaries/ (bundled
    # jellyfin-ffmpeg) -- same combined zip the .deb/.rpm packages are built
    # from. This formula only needs the server binary + ffmpeg.
    prefix.install "kernel" => "kernel-server"
    prefix.install "binaries"

    bin.install_symlink prefix/"kernel-server"
  end

  service do
    run [opt_bin/"kernel-server"]
    environment_variables KERNEL_PORT: "9014",
                           # kernel-server resolves ffmpeg relative to its working
                           # directory by default (./binaries, ./bin, ./ffmpeg);
                           # since the service's working_dir is var/kernel-server,
                           # not the Cellar path holding the bundled binaries,
                           # point it at the installed copy explicitly.
                           KERNEL_FFMPEG: opt_prefix/"binaries/ffmpeg",
                           KERNEL_FFPROBE: opt_prefix/"binaries/ffprobe",
                           # Any non-empty value disables the in-app self-updater
                           # (same check apt/yum packages use via their own
                           # KERNEL_MANAGED=apt/yum). Without this, Settings >
                           # Updates would try to swap the binary in place inside
                           # the Cellar, which `brew upgrade` doesn't know about
                           # and would leave the install in a broken state.
                           KERNEL_MANAGED: "brew"
    working_dir var/"kernel-server"
    log_path var/"log/kernel-server.log"
    error_log_path var/"log/kernel-server.log"
    keep_alive true
  end

  def post_install
    (var/"kernel-server").mkpath
    (var/"log").mkpath
  end

  test do
    # kernel-server has no --version/one-shot flag (it's a long-running
    # daemon; the only CLI flag is -v for verbose logging), so the smoke
    # test just confirms the binary is in place and executable.
    assert_predicate bin/"kernel-server", :executable?
  end
end
