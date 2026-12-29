# Fresco

Fresco is a desktop interface for Claude Code on Linux and Windows. This is not an official product and is not affiliated with Anthropic.

![Fresco home screen](screenshots/home.jpg)

| Chat | Permission request |
| --- | --- |
| ![Conversation](screenshots/chat.jpg) | ![Permission card](screenshots/permission.jpg) |

Fresco uses your existing Claude Code sign-in. Resume saved conversations, attach files and images, review tool requests, and track five-hour and weekly usage against a backdrop of Renaissance paintings.

## Linux

Install Quickshell, Qt 6, Python 3 and Claude Code. Sign in with the Claude Code CLI, then run `bin/fresco`. Run `bin/fresco install` to add a desktop entry or `bin/fresco uninstall` to remove it. Optional integrations use zenity for file selection, wl-clipboard for pasted images and libnotify for notifications. The interface uses Inter, Material Symbols Rounded and JetBrainsMono Nerd Font.

## Windows

Install Python 3.10 or later and sign in with Claude Code. Extract Fresco to a permanent folder and run `windows\install.bat`. Open Fresco from the Start menu. Run the installer again after moving the folder, or run `windows\install.bat -Uninstall` to remove the shortcuts and Python environment.

## Language and appearance

English, Spanish, Turkish and German are available. Fresco starts in the system language and falls back to English. Click the language code in the sidebar footer to cycle languages. On Linux, use `qs ipc -p shell.qml call app language de` from this folder to switch a running instance. On Windows, run the installed Python interpreter with `windows/fresco.py --language de`.

Place a white-on-transparent PNG at `~/.config/fresco/logo.png` to replace the animated rays. On Windows, use the same path relative to your user folder.

## Keyboard shortcuts

| Keys | Action |
| --- | --- |
| Enter / Shift+Enter | Send / insert a line break |
| Ctrl+N | New chat |
| Ctrl+K | Search chats |
| Ctrl+B | Toggle sidebar |
| Ctrl+G | Next painting |
| Esc | Stop |

The paintings are public-domain works sourced from Wikimedia Commons.
