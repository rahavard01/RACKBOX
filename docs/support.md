# RACKBOX Support

[Privacy policy](privacy.md) · [Report an issue](https://github.com/rahavard01/RACKBOX/issues/new) · [Release history](https://github.com/rahavard01/RACKBOX/releases)

Use the RACKBOX installer or portable ZIP on Windows and the signed RACKBOX APK on Android. You can update in place and keep your saved servers. Older launchers and update clients still receive compatible downloads.

## Get connected

1. Choose **+** in **Overview**. Enter your server address, SSH port, username and password or private key.
2. Check the host fingerprint against a trusted source, such as your hosting console, before accepting it.
3. Open **Terminal → New session**. You can connect while Overview is refreshing. If a connection drops, use **Retry** in the same tab. Resuming the remote shell depends on the server and whether the original session still exists.

| I need help with | What to check |
| --- | --- |
| Unreachable server | Verify the hostname, port, network access and SSH service. For local servers, allow local network access on your device. |
| Unexpected host key | Stop and confirm the new fingerprint with the administrator before proceeding. |
| App lock | In **Settings → Security**, use the unlock method offered by your device. Set up a device passcode or Windows Hello first. If secure storage is unavailable, unlock the device and retry. |
| App preview | Hide app preview covers content when switching apps or leaving a desktop window. On Android it also prevents screenshots. |
| Server widgets | Go to **Settings → Security → Server widgets**. Select one or more profiles, save, then add the widget from the system gallery. On Android use the arrow to switch between selected servers. The Apple medium widget shows one card and the large widget shows two. On iOS 17 and macOS 14 or later, use **Choose servers** to configure individual widgets. Open Overview to refresh old readings. |
| Moving to another device | Open **Profile transfer → Export**, choose a strong password, then import the encrypted .sbx file on the other device. This transfers profiles, including credentials. It does not transfer live sessions, scripts or app lock settings. Keep the password separate. |

## Contact support

Email **[Rahavard01@gmail.com](mailto:Rahavard01@gmail.com)** with the subject “RACKBOX Support”. Include your platform and app version. Do not send login credentials or backups.

### Public bug reports

[Open a support request on GitHub](https://github.com/rahavard01/RACKBOX/issues/new). Include the RACKBOX version shown in **About**, operating system, steps to reproduce and the expected result.

> **GitHub issues are public.** Remove server addresses, usernames, keys, tokens, passwords, backup files and identifying screenshots. For a sensitive concern, use email.
