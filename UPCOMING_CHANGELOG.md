# Changelog

## New Features

- Added back the health icon easter egg. *(With some new features...)*

## Adjustments

- Prevent note assets from reloading when they don't need to. Should improve permormance.

- Atlas characters now automatically cache filters on load.

- The game over screen now inherts the player's scroll factor.

- Combo milestone and combo drop animations now wait until they are finished before the speaker character can idle dance again.

## Bugfixes

- Fix scroll speed tweens not cancelling properly.

- Prevent `null` categories from being created in Freeplay.

- Fixed Nene's combo heart having a rim light applied to it on some stages.

# Modding API Version 1.10.0

- You can now play an uninterruptible animation with the `playAnim` event.

- You can now assign an alternate icon that appears when you press 9 in PlayState.