# Meditate App
[![License: MIT](https://img.shields.io/badge/license-MIT-purple.svg)](https://opensource.org/licenses/MIT)

A simple meditation app built with Flutter, created to experiment with UI design and custom widgets.

<a href="https://github.com/thpir/Meditate-app/releases" target="_blank"><img src="screenshots/github_badge.png" alt="Download from Github" style="width: 217px !important;" ></a>

## Screens

### Home
Set your meditation duration and background sound, then start a session. In the top-right corner, the standing-person icon opens the stand-up alert and the drop icon opens the water tracker. A small red dot on an icon shows that its alert is on. The menu in the top-left corner opens your history, the settings and the avatar picker. If a setting can't be read when the app starts, only that setting goes back to its default, and a short message tells you. A short message also tells you when a change or a session can't be saved on your phone.

<img src="screenshots/home.png" alt="Home Screen" width="300"/>

### Session
A countdown timer with audio playback, and a gong and a vibration when the session ends. At the end, the timer gives way to a "Well done" message with a burst of confetti and a button to start again. The session keeps running when you lock the screen: pause, resume or stop it from the notification, the lock screen or your headset. A phone call pauses it, and it picks up again when you hang up. Going back during a session asks first, so you never leave by accident.

<img src="screenshots/session.png" alt="Session Screen" width="300"/>

### History
Look back at your habits, one week at a time. Pick Meditation or Hydration from the dropdown to see how many minutes you meditated, or how much water you drank, on each day of the week in a bar chart, with today's bar in navy and the week's total underneath. Use the arrows to look back at earlier weeks. Every session of at least a minute is recorded, also when you stop early, and every day's water is kept after the daily reset. If a week can't be read, a note under the total says so.

### Water Intake
Track how much water you drink today: pick an amount, tap + or − and watch the water rise toward your daily goal. The count resets automatically every day, and each day's total is kept in your history. The bell icon in the top-right corner opens the water alert. If the water you logged earlier today can't be read, a note under the amount says so.

<img src="screenshots/water_intake.png" alt="Water Intake Screen" width="300"/>

### Stand-Up Alert
Get a reminder to stand up every 15, 20, 30 or 45 minutes or every hour, only during the hours you choose. Tap the circle to turn the alert on or off.

### Water Alert
Get a reminder with a soft water-drop sound to drink water every 30 or 45 minutes, every hour, every 1.5 hours or every 2 hours, only during the hours you choose. Once you've reached your daily goal, the reminders stop until the next day. Tap a reminder to go straight to the water tracker.

### Settings
Customize your display name and set your daily water goal.

<img src="screenshots/settings.png" alt="Settings Screen" width="300"/>

### Pick Avatar
Choose an avatar that suits you.

<img src="screenshots/pick_avatar.png" alt="Pick Avatar Screen" width="300"/>

## Support free apps! 
If you like it, please consider buying me a coffee.

<a href="https://www.buymeacoffee.com/thpir" target="_blank"><img src="https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png" alt="Buy Me A Coffee" style="height: 60px !important;width: 217px !important;" ></a>