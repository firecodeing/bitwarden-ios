<p align="center">
    <picture>
        <source media="(prefers-color-scheme: dark)" srcset=".github/images/ios-dark.png">
        <source media="(prefers-color-scheme: light)" srcset=".github/images/ios-light.png">
        <img alt="Bitwarden iOS apps screenshots." src=".github/images/ios-light.png">
    </picture>
</p>
<p align="center">
    <a href="https://github.com/bitwarden/ios/actions/workflows/ci-bwpm.yml?query=branch:main" target="_blank"><img src="https://github.com/bitwarden/ios/actions/workflows/ci-bwpm.yml/badge.svg?branch=main" alt="GitHub Workflow iOS Password Manager build on main" /></a>
    <a href="https://github.com/bitwarden/ios/actions/workflows/ci-bwa.yml?query=branch:main" target="_blank"><img src="https://github.com/bitwarden/ios/actions/workflows/ci-bwa.yml/badge.svg?branch=main" alt="GitHub Workflow iOS Authenticator build on main" /></a>
    <a href="https://github.com/bitwarden/ios/actions/workflows/test.yml?query=branch:main" target="_blank"><img src="https://github.com/bitwarden/ios/actions/workflows/test.yml/badge.svg?branch=main" alt="GitHub Workflow iOS Password Manager Test on main" /></a>
    <a href="https://github.com/bitwarden/ios/actions/workflows/test-bwa.yml?query=branch:main" target="_blank"><img src="https://github.com/bitwarden/ios/actions/workflows/test-bwa.yml/badge.svg?branch=main" alt="GitHub Workflow iOS Authenticator Test on main" /></a>
</p>

---

# Bitwarden iOS Password Manager & Authenticator Apps

Please refer to the [iOS section](https://contributing.bitwarden.com/getting-started/mobile/ios/) of the [Contributing Documentation](https://contributing.bitwarden.com/) for build instructions, recommended tooling, code style tips, and lots of other great information to get you started.

This repository also contains a native macOS app target (`BitwardenMac`). After running `./Scripts/bootstrap.sh`, it can be built with:

```bash
./Scripts/build.sh project-pm.yml BitwardenMac Mac
```

The macOS app uses the Bitwarden SDK (`BitwardenSdk` Swift package) for all cryptographic
operations. The `BitwardenSdk` package pin in `project-common.yml` points at the
`macos-support-4.0.0-10167` branch of the SDK fork, which is based on the fork's `main`
(SDK 4.0.0-10296-3bc9600) and adds a macOS deployment target to the package. The SDK's
`BitwardenFFI` binary release only ships iOS slices, so building for macOS requires a macOS
xcframework slice first:

The easiest way to build the macOS app is to let the repository prepare a local SDK for you. On
a Mac with the Rust toolchain and the GitHub CLI installed, run:

```bash
./Scripts/setup-macos-ffi.sh
LOCAL_SDK_SWIFT=true ./Scripts/bootstrap.sh
./Scripts/build.sh project-pm.yml BitwardenMac Mac
```

`Scripts/setup-macos-ffi.sh` clones the SDK fork's `macos-support-4.0.0-10167` branch into
`../bitwarden-sdk-swift`, builds a `BitwardenFFI.xcframework` with macOS slices from the
`bitwarden/sdk-internal` fork at `3bc96009`, and points the SDK's `Package.swift` at the local
xcframework. `LOCAL_SDK_SWIFT=true` then regenerates the Xcode projects with the local SDK
package.

Alternatively, to publish the slice instead of using it locally:

1. On a Mac with the Rust toolchain, run `Scripts/build-macos-ffi.sh <output-dir>` from the
   SDK fork's `macos-support-4.0.0-10167` branch. The script builds the `bitwarden-uniffi`
   static library for macOS from the `bitwarden/sdk-internal` fork at `3bc96009` and combines
   it with the upstream iOS xcframework.
2. Upload the resulting `BitwardenFFI.xcframework.zip` to a release on the SDK fork and update
   the `BitwardenFFI` binary target URL and checksum in the branch's `Package.swift`.

Without that slice, the macOS target builds Swift sources but fails at the `BitwardenFFI`
binary dependency step.

The macOS app's unit tests (`BitwardenMacTests`) run with the `BitwardenMac` scheme:

```bash
xcodebuild test -workspace Bitwarden.xcworkspace -scheme BitwardenMac -destination "platform=macOS"
```

## Related projects:

- [bitwarden/server](https://github.com/bitwarden/server): The core infrastructure backend (API, database, Docker, etc).
- [bitwarden/clients](https://github.com/bitwarden/clients): Non-mobile Bitwarden Clients Applications.
- [bitwarden/directory-connector](https://github.com/bitwarden/directory-connector): A tool for syncing a directory (AD, LDAP, Azure, G Suite, Okta) to an organization.

# We're Hiring!

Interested in contributing in a big way? Consider joining our team! We're hiring for many positions. Please take a look at our [Careers page](https://bitwarden.com/careers/) to see what opportunities are [currently open](https://bitwarden.com/careers/#open-positions) as well as what it's like to work at Bitwarden.

# Contribute

Code contributions are welcome! Please commit any pull requests against the `main` branch. Learn more about how to contribute by reading the [Contributing Guidelines](https://contributing.bitwarden.com/contributing/). Check out the [Contributing Documentation](https://contributing.bitwarden.com/) for how to get started with your first contribution.

Security audits and feedback are welcome. Please open an issue or email us privately if the report is sensitive in nature. You can read our security policy in the [`SECURITY.md`](SECURITY.md) file.
