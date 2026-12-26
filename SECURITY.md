# Security policy

## Report a problem privately

**Never put details of a security problem in a public issue.** Anyone can read issues.

1. [Open an issue](https://github.com/ShadowfetchStudio/Shadowstudio/issues) titled "Private contact needed". Say only that you have a security report. Leave out the room, the problem and every other detail.
2. Wait until a maintainer gives you a private way to send the report.

GitHub also has a [private report form](https://github.com/ShadowfetchStudio/Shadowstudio/security/advisories/new). It works only while the project has it turned on. If the page lets you write a report, use it instead of an issue. Only you and the maintainers can read what you send there.

In your private report, include the version and build, your macOS version, the room, what an attacker could do and the steps to reproduce it. Use made-up data. Leave out stream keys, cookies, tokens, passwords and private media.

## Supported versions

Shadow Studio is a developer preview. The newest build and the `main` branch receive security fixes. Older builds do not. The original separate apps are not covered here.

## What to expect

We will tell you whether we can reproduce the problem and agree with you when to publish the details, normally after a fixed build is available. Reply times are not guaranteed. There is no bug bounty.

## Where data goes

Read [Privacy in Shadow Studio](Resources/PRIVACY.md) for what each room contacts and where it keeps files. Projects, libraries and backups are not encrypted by the app.

## Mac credential storage

This version uses the file-based login Keychain, with its lock state and access controls. It does not request iCloud synchronization. An accessibility attribute in an item dictionary does not establish a device-only or first-unlock guarantee on this backend. See [Apple TN3137](https://developer.apple.com/documentation/technotes/tn3137-on-mac-keychains) and [kSecAttrAccessible](https://developer.apple.com/documentation/security/ksecattraccessible). Changing backends requires a tested migration for saved accounts.
