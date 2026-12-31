class Zero < Formula
  desc "Command-line client for the Zero game engine and ZeroMind worlds"
  homepage "https://origozero.ai"
  url "https://github.com/OrigoZero/zeromind-plugin/releases/download/v0.9.19/zero-cli-0.9.19.tgz"
  sha256 "fd013693c89e6369740f00911fa1e3c1d084bb6df7c6277aba332e5d68815afc"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  depends_on "node"

  conflicts_with "zero", because: "both install a `zero` binary"

  def install
    system "npm", "install", *std_npm_args
    bin.install_symlink libexec.glob("bin/*")
  end

  def caveats
    <<~EOS
      `brew install zero` (without the tap) installs a different tool.
      Start with:
        zero new "My Game"
      It needs no account. The Zero engine (about 100 MB) downloads on first use
      into your home directory; `zero update` moves it to the newest release.
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/zero --version")
    assert_match "zero new", shell_output("#{bin}/zero --help")
  end
end
