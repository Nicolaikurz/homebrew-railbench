cask "railbench" do
  arch arm: "arm64", intel: "x64"

  version "26.12.2"
  sha256 arm:   "b54148ddbf96987a6c4981186b26c7d3d16e924f0c3b693980551e33efb2ad5f",
         intel: "2ca3f9b63fb316e61da0ec00e6b925ad2b8bb1f84261e8404b989608b9f2fecc"

  url "https://github.com/Nicolaikurz/railbench/releases/download/v#{version}/railbench-#{version}-mac-#{arch}.zip"
  name "RAILbench"
  desc "Model railway track planning and layout simulation tool"
  homepage "https://github.com/Nicolaikurz/railbench"

  livecheck do
    url :url
    strategy :github_latest
  end

  auto_updates false

  app "railbench.app"

  # Runs on the staged app (before it is moved to /Applications),
  # so no appdir lookup is needed. chdir "." resolves to the staged path.
  preflight_steps do
    run "/usr/bin/xattr",
        args:  ["-cr", "railbench.app"],
        chdir: "."
  end

  on_arm do
    preflight_steps do
      run "/usr/bin/codesign",
          args:  ["--force", "--deep", "--sign", "-", "railbench.app"],
          chdir: "."
    end
  end

  zap trash: [
    "~/Library/Application Support/railbench",
    "~/Library/Preferences/de.railbench.app.plist",
    "~/Library/Saved Application State/de.railbench.app.savedState",
  ]
end
