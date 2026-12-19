# Gifts on Your Watch Face for Telegram

Open Telegram on your Apple Watch, pick one of your collectible gifts and make it the watch face. The gift moves in the middle of the screen, the face takes the colour of its backdrop, and the symbols of its pattern drift as you turn your wrist. Tap it and the gift hops away to let the next one land.

Apple doesn't let anyone else make watch faces. So this one lives inside Telegram and behaves like a face.

[![A black Apple Watch with a blue Plush Pepe on its face, the time 10:09 over it, its name and number #1042 under it](Media/preview.png)](Media/demo.mp4)

▶︎ [Media/demo.mp4](Media/demo.mp4): the concept, animated (17 s).

## Why

A collectible gift is bought to be seen, but today it is mostly seen by people who open your profile. The screen you look at most is on your wrist, and Telegram already has an app there.

A gift also has everything a good watch face needs: a character that moves, one strong colour, a pattern and a number that nobody else has.

## The catch

watchOS only takes faces made by Apple. An app may add a complication to one of them or share a face that somebody has set up, but it can't bring a face of its own.

What an app may do is stay on screen. It keeps its place when the wrist goes down, dims with Always On, and is there again when the wrist goes up, for two minutes by default and for up to an hour with **Settings › General › Return to Clock › Telegram › After 1 hour**. That is enough for a gift to meet you every time you check the time, and it is how this concept works today.

If Apple ever opens watch faces to apps, the face is ready: it is a single view that needs a gift and the time.

## What it does

- **A first screen.** Telegram on the watch opens on a menu, like Settings on the iPhone: you on top, then Chats, Gifts and Contacts.
- **Your gifts.** Collectible gifts stand two in a row, each with its own backdrop and pattern. A tap opens one out of its cell.
- **Wear or set.** On a gift's page, the button at the top puts it next to your name as your status. The one at the bottom makes it the watch face.
- **The face.** The time, the gift playing under it, its name and number, all in the gift's own colour. The pattern follows the wrist, and the symbols farther from the gift travel farther, so it looks deep.
- **From gift to gift.** A tap makes the gift crouch, leap and vanish at the top, and another one lands. Its colour runs out from under it over the whole screen. The gift you stop on stays.
- **It's there at once.** The chosen gift is kept on the watch. Leave Telegram on the face and it opens on the face, before it has connected and without a network.

## How it works

| Piece | Where |
| --- | --- |
| The first screen | `MenuView.swift`, `ContactsView.swift` (new) |
| The account's collectible gifts and their files | `GiftsStore.swift`, `GiftsLoader.swift`, `CollectibleGift.swift` (new) |
| The grid and a gift's page | `GiftsView.swift`, `GiftPageView.swift` (new) |
| The face | `GiftFaceView.swift`, `GiftFaceStore.swift` (new) |
| The hop, the pattern, the backdrop, the tilt | `GiftHop.swift`, `GiftPattern.swift`, `GiftBackdropView.swift`, `WristTilt.swift` (new) |
| Gift requests for TDLib | `GetReceivedGifts.swift`, `SetEmojiStatus.swift` and their types in TDShim (new) |

- **Telegram's own pattern.** The symbols stand where the iPhone app puts them: five rings of six, with the numbers of the profile cover on the face and of the gift cell in the grid.
- **The hop is a function of time.** Where the gift is, how far it is stretched, how much of the next one is there and how far the colour has run are all computed from the seconds since the tap. Nothing has to be kept in step with anything else.
- **Always On.** When the wrist goes down the animation and the motion sensor stop, the backdrop goes dark and the time keeps going.
- **TDLib.** The watch app carries a trimmed set of TDLib's types. `getReceivedGifts` and `setEmojiStatus` are added in the same form, from the schema of the TDLib version the app uses.
- **Storage.** The gift on the face is kept on the watch, one per account: its colours in the app's settings, its two animations next to them.

## Repository

| Path | What |
| --- | --- |
| `changes.patch` | The whole feature as one patch for Telegram-iOS: 33 files, +2061 −46 |
| `Sources/` | The new files from the patch, for reading |
| `Media/demo.mp4` | The concept, animated |

## Changes

All of it is in `Telegram/WatchApp`.

| File | Change |
| --- | --- |
| `tgwatch Watch App/Gifts/` | New: the gifts, the gift's page and the face |
| `tgwatch Watch App/Menu/` | New: the first screen and the contacts |
| `tgwatch Watch App/ContentView.swift` | The menu in place of the chat list; the face over everything |
| `tgwatch Watch App/TDClient.swift` | Owns the gifts and the face; opens a chat's history for both lists |
| `tgwatch Watch App/Chats/ChatListView.swift` | Opens from the menu, no longer the root |
| `tgwatch Watch App/Assets.xcassets/` | Four icons from the iPhone app |
| `Packages/TDShim/` | The gift requests and their types |
| `tgwatch.xcodeproj/project.pbxproj` | The new files |

## Trying it

This is a change to the Telegram-iOS source tree, not a standalone app. Apply the patch to a checkout of [TelegramMessenger/Telegram-iOS](https://github.com/TelegramMessenger/Telegram-iOS) (made against `master` at `4334a025cf`, 30 Nov 2026):

```sh
git apply changes.patch
```

The watch app goes inside the iPhone app when it is built with `--embedWatchApp`. It also builds alone from `Telegram/WatchApp/tgwatch.xcodeproj`. Open Gifts, choose one and tap Set as Watch Face. To leave the face, swipe right.

## Limitations

- **Not run on a watch.** The watch app builds for the simulator and for a device. The grid, the gift's page and the face were looked at in a test window with real gift animations, but not in Telegram on an Apple Watch. The gift requests, the wrist's tilt and the battery are not tested.
- **An hour at most.** watchOS goes back to its own clock an hour after you last used the app, or when you press the Digital Crown. After that, open Telegram and the face is there.
- **The system's clock.** The small clock in the corner is hidden with SwiftUI's underscored `_statusBarHidden`. An app in the App Store shouldn't rely on it.
- **Contacts are the people you have chats with,** not the whole address book.
- **The video shows the idea, not the app.** It is a concept render: the screens are rebuilt from the app's source in an animation engine and the gifts' numbers are made up. In the video the gifts change by themselves; in the code a tap changes them. The note about Return to Clock, shown once before the first face, is not in the video.

## License

Telegram-iOS is distributed under the GNU General Public License v2.0, and so is this patch. See [LICENSE](LICENSE).
