class Cliscrpy < Formula
  desc "Clean CLI on top of scrcpy to mirror and control a fleet of Android phones"
  homepage "https://github.com/nerdcuba/cliscrpy"
  url "https://github.com/nerdcuba/cliscrpy/archive/refs/tags/v3.1.1.tar.gz"
  sha256 "b701e791a1d9a48d469d224afdeaaacc0ff061375cc9cfb9465d8ddbfb2bb579"
  license "MIT"

  depends_on "bash"
  depends_on "scrcpy"

  def install
    bin.install "cliscrpy"
    generate_completions_from_executable(bin/"cliscrpy", "completion")
  end

  def caveats
    <<~EOS
      cliscrpy also needs adb:
        brew install --cask android-platform-tools
    EOS
  end

  test do
    assert_match "cliscrpy v#{version}", shell_output("#{bin}/cliscrpy --version")
  end
end
