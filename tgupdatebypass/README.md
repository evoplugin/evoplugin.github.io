# TGUpdateBypass

The MTRequest setter and blocking/noAppUpdate path were also checked in Telegram's exact release-10.15 source. This is source compatibility evidence, not a device test.

- https://github.com/TelegramMessenger/Telegram-iOS/blob/release-10.15/submodules/MtProtoKit/PublicHeaders/MtProtoKit/MTRequest.h
- https://github.com/TelegramMessenger/Telegram-iOS/blob/release-10.15/submodules/TelegramCore/Sources/State/AppUpdate.swift

First beta, official 64-bit Telegram (`ph.telegra.Telegraph`) only. Target OS range: iOS 9.0–18.7.1; full device/client coverage is not verified. The rootful build is arm64, not armv7. Rootless requires iOS 15 or later.

The update option wraps the verified MTProtoKit `MTRequest` response parser only for a complete `help.getAppUpdate` request. The client's own parser decodes `help.noAppUpdate`; if it cannot decode that constructor, the original response is used. Login, message and account requests are not matched. The network transport and callbacks are unchanged. Existing update notices require restarting Telegram.

Optional low-power hints make Telegram observe its normal low-power flag inside that process; this does not change the phone's battery setting. Performance improvements are not benchmarked. Defaults: Enabled off, hide reminders on, low-power hints off.

Hiding an update notice does not restore server compatibility for an obsolete client. Unsupported MTProtoKit signatures are left untouched. No credentials, conversations, request contents or diagnostic logs are written or transmitted by the tweak.

API references, inspected 2026-12-09:

- [Telegram MTRequest header](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/MtProtoKit/PublicHeaders/MtProtoKit/MTRequest.h)
- [Telegram app update handling](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/TelegramCore/Sources/State/AppUpdate.swift)
- [Current TL schema](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/TelegramApi/swift_scheme.tl)
- [Legacy four-string update request](https://github.com/vysheng/tgl/blob/ffb04caca71de0cddf28cd33a4575922900a59ed/scheme.tl)
