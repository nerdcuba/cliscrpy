class Cliscrpy < Formula
  desc "Clean CLI on top of scrcpy to mirror and control a fleet of Android phones"
  homepage "https://github.com/nerdcuba/cliscrpy"
  url "https://github.com/nerdcuba/cliscrpy/archive/refs/tags/v3.1.3.tar.gz"
  sha256 "8a5d058968f54ae83bc1b5f6224f5cc7856969d64c85a7d97b76b3e2d3f8878f"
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
