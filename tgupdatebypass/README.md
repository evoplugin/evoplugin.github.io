# TGUpdateBypass

Release 1.0.1 runs automatically in compatible Telegram processes. There is no Settings page or Enabled switch. After installing/upgrading, fully close and reopen Telegram once. Installation no longer terminates Telegram. Existing Telegram data is not deleted.

The scope uses the `Telegram` executable rather than a fixed bundle identifier, so re-signed copies can load it too. Extensions and SpringBoard are excluded. The package targets rootful arm64 on iOS 9.0+ and rootless arm64/arm64e on iOS 15.0+. Both Mach-O minimum versions are checked in CI. There is no armv7/32-bit package.

The tweak supports the legacy three-argument and modern four-argument MTRequest payload setters, without hooking the responseParser getter. Hook installation checks exact method ABI and stops retrying after a supported setter is found. There is no Telegram version number allowlist.

Only known complete help.getAppUpdate requests are handled. Every other request retains the exact original parser object; unknown request formats are passed through unchanged. The client's own parser decodes help.noAppUpdate, preserving its native boxed response type. If unsupported, parsing falls back to the original response. The tweak does not drop transport requests, fabricate callbacks, modify login methods, spoof account or app credentials, inspect chat contents, or write/send diagnostics.

Full compatibility with every Telegram build is NOT established. Source compatibility checks and successful compilation do not replace testing on an iPhone. A server-rejected protocol, app version or login cannot be restored merely by hiding an update window. Service notifications and OS security update warnings are separate mechanisms and are not indiscriminately suppressed.

The owner reported that Beta 2 works on an iPhone 5s; the exact Telegram and iOS builds were not recorded. Release 1.0.0 preserved that bypass code. Release 1.0.1 narrows interception after reported lag and a flashing white window; its runtime result remains unverified. The shared repository description target is iOS 12.0-18.7.1 / 26.0-26.0.1. iOS 26 compatibility remains unverified.

Evidence:
- Legacy MTRequest (Telegram 5.1 submodule): https://github.com/peter-iakovlev/MtProtoKit/blob/e12b06d78569b89bb3aae0ce473d17426e9a278f/MTProtoKit/MTRequest.h
- Telegram 10.15 MTRequest: https://github.com/TelegramMessenger/Telegram-iOS/blob/release-10.15/submodules/MtProtoKit/PublicHeaders/MtProtoKit/MTRequest.h
- Telegram 10.15 blocking update state: https://github.com/TelegramMessenger/Telegram-iOS/blob/release-10.15/submodules/TelegramCore/Sources/State/AppUpdate.swift
- Telegram 10.15 response registry: https://github.com/TelegramMessenger/Telegram-iOS/blob/release-10.15/submodules/TelegramApi/Sources/Api0.swift
- Legacy response constructor: https://github.com/vysheng/tgl/blob/ffb04caca71de0cddf28cd33a4575922900a59ed/scheme.tl
- Intermediate response constructor: https://github.com/xelaj/mtproto/blob/d0f7a8eec0e2b92a88dbf67e08b44683f070a56c/schemes/api_113.tl
- Modern schema: https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/TelegramApi/swift_scheme.tl
