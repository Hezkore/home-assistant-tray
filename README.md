<p align="center">
  <img src="./data/icons/home-assistant-tray.svg" alt="Home Assistant Tray logo" width="128" height="128">
</p>

<h1 align="center">Home Assistant Tray</h1>
<p align="center">A <a href="https://www.home-assistant.io">Home Assistant</a> widget for the KDE Plasma system tray.<br>
See your rooms and cameras and control your devices, from your desktop.</p>

<p align="center">
  <a href="https://kde.org/plasma-desktop">
    <img src="https://img.shields.io/badge/Desktop-KDE%20Plasma%206-1d99f3" alt="KDE Plasma 6">
  </a>
  <a href="https://www.home-assistant.io">
    <img src="https://img.shields.io/badge/Works%20with-your%20own%20server-ff4f7b" alt="Works with your own server">
  </a>
  <a href="https://www.buymeacoffee.com/hezkore">
    <img src="https://img.shields.io/badge/Buy%20Me%20a%20Coffee-Donate-ffdd00?logo=buymeacoffee&logoColor=white" alt="Donate">
  </a>
</p>

<p align="center">
  <a href="#install"><b>Install Here!</b></a>
</p>

<p align="center">
  <img src="./demo1.webp" width="456" alt="The widget with its rooms, lamps, colors, climate, a live camera and the assistant">
</p>

## Why

Home Assistant is usually a browser tab that you have to find first.\
This widget puts your home in the system tray, next to the volume and the network.\
It looks like the rest of Plasma, and follows your theme and your language.

## How

### Your rooms

Each room is a card. Click it to see its devices, then switch, dim or adjust them right there.\
The search finds any room or device by its name.\
If you prefer a list, choose the tree in the settings.

### Your whole home

The tabs collect the lights, climate, security and media of your whole home.\
One switch turns off all the lights in a room, or in the whole house.\
Click the palette on a lamp to choose its color or the warmth of its white.

### Live cameras

Click a camera to watch it live with sound, also in full screen.\
This also works with cameras that Home Assistant can only show in a browser, such as those from Google Nest.

### Your assistant

Write or talk to the assistant that you use in Home Assistant, such as "turn off everything downstairs".\
You can also type your question in the search and press Enter.\
Writing and talking can each have a keyboard shortcut, so you can ask from anywhere.

### Connecting

Press Connect and choose your home from the list that the widget finds on your network, or type its address.\
Your browser opens the login page of Home Assistant, and you log in as usual.\
There are no keys or tokens to copy.

### Your login

KDE Wallet keeps your login, so you stay connected after a restart.\
The widget sends it only over https, or to the same device that you logged in to.\
If another device has the address of your home, such as on another network, the widget asks you to log in again.

### Away from home

When you are away, the widget uses the Internet address that you set in Home Assistant, if it starts with https.\
It connects again by itself after sleep or a lost connection.

## Install

You need KDE Plasma 6.4 or newer and Python 3.

<details open>
<summary>Automatic</summary>
<br>

Paste this in a terminal:

```sh
curl -fsSL https://raw.githubusercontent.com/Hezkore/home-assistant-tray/main/install.sh | bash
```

This also installs the two Qt packages that the widget uses.\
Run it again to update the widget.

</details>

<details>
<summary>Manual</summary>
<br>

1. Install QtWebSockets, which connects to your home, and QtMultimedia, which plays cameras and the voice of the assistant:

   | Distribution | Command |
   | --- | --- |
   | Arch | `sudo pacman -S qt6-websockets qt6-multimedia` |
   | Debian, Ubuntu | `sudo apt install qml6-module-qtwebsockets qml6-module-qtmultimedia` |
   | Fedora | `sudo dnf install qt6-qtwebsockets-devel qt6-qtmultimedia` |
   | openSUSE | `sudo zypper install qt6-websockets-imports qt6-multimedia-imports` |

2. Download `home-assistant-tray.plasmoid` from the [latest release](https://github.com/Hezkore/home-assistant-tray/releases/latest).
3. Right-click your desktop and choose **Add or Manage Widgets**.
4. Choose **Get New**, then **Install Widget From Local File**, and open the file that you downloaded.

You can also do steps 3 and 4 in a terminal:

```sh
kpackagetool6 --type Plasma/Applet --install home-assistant-tray.plasmoid
```

To update, use `--upgrade` in place of `--install`, then log out and in again.\
To remove the widget:

```sh
kpackagetool6 --type Plasma/Applet --remove se.hezkore.home-assistant-tray
```

</details>

Then open the arrow in your system tray and choose Home Assistant Tray.

<details>
<summary>Cameras from Google Nest</summary>
<br>

Cameras that only work in a browser, such as those from Google Nest, also need Qt WebEngine. Many Plasma systems already have it.

| Distribution | Command |
| --- | --- |
| Arch | `sudo pacman -S qt6-webengine` |
| Debian, Ubuntu | `sudo apt install qml6-module-qtwebengine` |
| Fedora | `sudo dnf install qt6-qtwebengine` |
| openSUSE | `sudo zypper install qt6-webengine-imports` |

</details>

## Building

You need `zip` and `gettext`.

Steps:
 1. Clone using `git clone https://github.com/Hezkore/home-assistant-tray`
 2. Run `./build.sh` to make the package, or `./build.sh install` to install it too

---

Home Assistant Tray is free software under the [GNU General Public License](./LICENSE), version 3 or later.\
You may use, share and change it, and a changed version that you share must have the same license.

The icons of rooms and devices are [Material Design Icons](https://pictogrammers.com/library/mdi/).\
This is not an official Home Assistant project.
