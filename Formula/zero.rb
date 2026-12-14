class Zero < Formula
  desc "Command-line client for the Zero game engine and ZeroMind worlds"
  homepage "https://origozero.ai"
  url "https://registry.npmjs.org/@origozero/zeromind/-/zeromind-0.8.2.tgz"
  sha256 "8cf128289fe81183c3b1dd10ec43635774920b9f3fcd3678a4c4ad6106b9a2e0"
  license "MIT"

  livecheck do
    url "https://registry.npmjs.org/@origozero/zeromind/latest"
    strategy :json do |json|
      json["version"]
    end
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
        zero login --no-browser
        zero engine install
        zero --help
      The Zero engine (about 95 MB) downloads on first use into your home directory.
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/zero --version")
    assert_match "zero login", shell_output("#{bin}/zero --help")
  end
end
