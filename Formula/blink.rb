class Blink < Formula
  desc "< 800 KB zero-network local System-1 decision engine compiled in pure Blood"
  homepage "https://github.com/hellokaton/blink.blood"
  version "0.1.0"
  license "Apache-2.0"

  on_macos do
    on_arm do
      url "https://github.com/hellokaton/blink.blood/releases/download/v#{version}/blink-v#{version}-macos-arm64.tar.gz"
      sha256 "adde6ade223dd207b1d381a55be314a8d9f76580d6595c4da42da97619edd8b6"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/hellokaton/blink.blood/releases/download/v#{version}/blink-v#{version}-linux-arm64.tar.gz"
      sha256 "e6a06a9a79bda3dde9942b0dd5231c0220ccf21ff87340f6d028da9e00429ff4"
    end
    on_intel do
      url "https://github.com/hellokaton/blink.blood/releases/download/v#{version}/blink-v#{version}-linux-x86_64.tar.gz"
      sha256 "228f39005cad316a815285f379d87b894e18a82f8dbe5c86e0cf46fdad17df28"
    end
  end

  def install
    bin.install "blink"
    if File.exist?("include/blink.h")
      include.install "include/blink.h"
    end
    if File.exist?("libblink.dylib")
      lib.install "libblink.dylib"
    elsif File.exist?("libblink.so")
      lib.install "libblink.so"
    end
  end

  test do
    assert_match "blink 0.1.0", shell_output("#{bin}/blink --version")
  end
end
