class Cliscrpy < Formula
  desc "Clean CLI on top of scrcpy to mirror and control a fleet of Android phones"
  homepage "https://github.com/nerdcuba/cliscrpy"
  url "https://github.com/nerdcuba/cliscrpy/archive/refs/tags/v3.1.2.tar.gz"
  sha256 "79b6b5e3e6bf6cd1803b849169aeb102ea97d0a090a73ca4e2828441609ba686"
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
