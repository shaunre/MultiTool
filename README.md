
# MultiTool - Macro Button & Hotkey Utility for Half Life Alyx, GTA 6, and more

A lightweight AutoHotkey macro tool originally developed for Half-Life: Alyx, now adapted to work with Chiaki-ng and GTA 6's cheat input system.

![Multi-tool screenshot](https://raw.githubusercontent.com/shaunre/MultiTool/main/multitool1.jpg)
Short demo: https://youtube.com/shorts/hNwJpNBnUa8


## Why I made this

GTA 6's cheat code entry system can be pretty cumbersome. On top of being quite restrictive, with some cheats locked behind story completion and additional achievements, it also prevents certain cheats from being stacked together, such as Infinite Focus and Infinite Ammo.

To me, this makes being able to enter cheats quickly essential, without having to repeatedly navigate through the same button combinations.

That's why I adapted my old Half-Life: Alyx MultiTool macro button program to work with Chiaki-ng, allowing you to quickly send inputs to GTA 6. 

MultiTool is a lightweight AutoHotkey script that lets you create customizable macro buttons, assign individual hotkeys, or organize your favorite macros into a QuickSelect List that can be activated using a shared hotkey.

While the current setup is geared toward GTA 6, the tool can be useful for much more than just cheat codes.

## Features

- **Custom macro buttons:** Create and configure buttons containing simple commands or more advanced navigation sequences.
- **Individual hotkeys:** Assign a dedicated hotkey to any macro button.
- **QuickSelect List:** Add your favorite macros to a navigable list that uses a single shared hotkey.
- **Button Grouping:** Chain together buttons with grouping. Activating the parent button will run each child button in order. 
- **Flexible input methods:** Use mouse clicks, individual hotkeys, or a combination of both.
- **Advanced navigation editor:** Record input sequences as you type them or enter each step individually.
- **Customizable controls:** Configure navigation keys, activation hotkeys, and other options.

## Installation

There are two ways to use MultiTool:

### Option 1: Compiled EXE (easiest)

Download and run the compiled EXE. No AutoHotkey installation is necessary.

### Option 2: Raw AutoHotkey script

If you want to inspect or modify the script, install [AutoHotkey v1.1](https://www.autohotkey.com/) and run the `.ahk` file directly.

**Important:** This script uses AutoHotkey v1, not v2.

### Buttons.txt

MultiTool requires a text file named `buttons.txt` in the same folder as the application.

You can use the included `buttons.txt`, which already contains a collection of GTA 6 cheats, or create a blank text file with that name and build your own collection.

## Chiaki-ng Setup

Before using MultiTool with GTA 6, there's one important setting to change in Chiaki-ng:

1. Open Chiaki-ng.
2. Navigate to **Settings → Controllers**.
3. Turn **D-pad Touch Emulation OFF**.

This setting must be disabled even if you intend to enter cheats manually rather than using the macro buttons.

If you've customized your controller key mappings, make sure:
- L1 is mapped to `2`.
- R1 is mapped to `3`.
- Dpad is assigned to arrow keys, Up, Down, Left, Right

If you haven't modified any of your key bindings within chiaki, then you should be good to go. 

## Basic Usage

### Global Settings

 Global settings are the "settings" button at the top of the menu, next to the help button. 
If you use the included buttons.txt, you shouldn't need to modify the settings.

The "Target window" is the name of the window you want to send cheats to, in this case "Chiaki-ng" if your Chiaki-ng program is called something else, you may need to edit the target window. You don't need to include the full name of the window, but keep in mind it is case sensitive.
You _can_ leave the target window field blank, and the macro will send to the last active program (not including the tool). This is useful if your macros are intended to be used between several programs. 

"Center menu" is if you have the program minimized or out of view and want to open it to the center of your window. 
It uses the active window rather than the target window in case say you want the menu to pop up on another monitor, rather than say your game. Default hotkey is ctrl+alt+tilde.

"Send console key before command" means each time you activate a macro, it will send that key first. In this case for GTA 6, it sends the up key first, which opens your phone.
"Additional send" is similar, but allows for more than one key, and also the option to hold the keys during navigation. For GTA 6, the field contains "23" which means hold keys 2 and 3 during navigation, then release when navigation is finished. 
"Close console after send" isn't enabled, but you can enable it to send backspace which will close out of your phone after the cheat is activated. 
Send input method is for games that require console commands be typed out rather than pasted. Ideally, you can just paste the command, but some games don't recognize it, so you use simulated typing. This does not matter for GTA 6, but generally it's safer to set it to simulated typing. 

The Quick select options are for having multiple macros share the same hotkey. So for example you may want to put your favorite cheats in that list. Navigate the list in game using page up and page down keys, and a voiceover will say which macro is selected. Use F1 to activate the selection. 
Personally. I like to put my favorite vehicle cheats in there


### Sending a macro

A regular left-click on any macro button will send its input sequence to Chiaki-ng.

You can also assign individual hotkeys to buttons if you prefer activating them without using the mouse.

### Editing a macro

Right-click any existing macro button to open its editor.

From there, you can:
- Assign a command or advanced navigation (or both).
- Change the button's name.
- Add the macro to the QuickSelect List.
- Assign an alternate command for toggle mode
- Assign an individual hotkey.

Most of those are optional. The only thing it really needs is name and something to do, whether it's a command or advanced navigation.

### Creating a new macro

![Quick Guide](https://raw.githubusercontent.com/shaunre/MultiTool/main/Quick_Guide_Add_button.jpg)


1. Click the large **+** button on the main menu.
2. This opens the button editor.
3. Click **Advanced Navigation** near the top of the editor.
4. In the Advanced Navigation window, click the large circular button to begin recording.
5. A Save/Cancel prompt will appear.
6. Enter the desired cheat or input sequence using your keyboard's arrow keys.
7. Click Save when finished.

The editor will then display an individual field for each recorded step, allowing you to review or modify the sequence.

Once you're happy with the sequence, save it in the navigation editor.

Back in the button editor, give your macro a name and optionally assign it an individual hotkey or add it to the QuickSelect List.

## Using the QuickSelect List

The QuickSelect List is useful if you want the convenience of hotkeys without having to remember a different hotkey for every macro.

Instead of assigning a unique hotkey to every button, you can add your favorite macros to the QuickSelect List. You then use a single shared hotkey to activate whichever macro is currently selected.

The basic workflow is:

1. Navigate the list using your configured Up and Down keys.
2. Windows voice feedback announces the currently selected macro (if enabled).
3. A tooltip also displays the selected macro's name.
4. Press the shared activation hotkey to send the selected macro.

This is particularly useful if you want to bind the shared activation hotkey to a controller button.


## Using Button Grouping

This is intended for activating multiple macros with a single press. If you have commands or cheats you tend to activate together (e.g. God mode, super sprint, super jump) You can simply right click which button you want to be the parent button, go down to the button grouping dropdown list, and select a group. 
Save, and then for each button you want to add to the group, do the same thing. Right click the button to open the editor, go down to button grouping, and then select the same group, and save. Those buttons will be moved into the group. Right click the button for the group and a menu of all the buttons in that 
group will pop out. From there you can individually activate the child buttons if you want. 



## Example: Using MultiTool in VR


I use Advanced OVR Settings to bind its Shortcut Key 1 (Ctrl + Shift + M) to the A button on my left controller.

I then use a Bluetooth foot pedal that sends Up and Down keystrokes to navigate the QuickSelect List.

As I navigate, MultiTool announces the name of the selected macro through Windows system audio.

This means I can switch between macros and activate them using my controller and foot pedal, without having to pause the game or take off my headset.

You could use a similar setup with other games or applications that benefit from quickly selecting and sending different input sequences.

## Requirements

- Windows
- Chiaki-ng (for the GTA 6 setup)
- AutoHotkey v1.1 (only if using the raw script)
- `buttons.txt` in the same folder as MultiTool

## Limitations

GTA 6 can only receive dpad input so quickly. Roughly 150ms between button presses. Any faster and a button press can get missed. 100ms is the hard cutoff. 150ms is the sweet spot, which is what things are set to by default. Personally, I think trying to go a little faster isn't worth it, but you might like 120ms. 
Don't forget you can edit the delay within the advanced navigation menu. Right click a button to edit, click advanced navigation, and the delay field is at the bottom. You can also edit the buttons.txt with notepad++ and bulk edit.
Another limitation: my own coding skills. While every feature and function is deliberately made by myself, I did vibe-code much of the scripting, so I just wanted to be transparent about that.

Another thing I noticed, while the macros enter the cheat successfully most of the time, the times it fails are typically due to there being an active animation or something in game preventing you from taking out your phone. For example, if you're on the verge of dying and begin to enter a vehicle, you'll need to wait
until you sit down and the animation settles before activating the macro. Otherwise, you'll see your weapon wheel open. Wait for the weapon wheel to close (don't try to spam buttons) and then try the macro again. 
Otherwise, it works very consistently, and even when you're under pretty heavy fire. My player has been under such heavy fire that it doesn't even look like they took out the phone, yet it still activates. Though sometimes, heavy fire can still interrupt things enough, so just be ready to try the macro again.
Also with spamming buttons, don't try to spam the macro. Wait until you hear the cheat activation in game before activating another macro. You can be a little early, but generally, just wait until one cheat activates before doing another. 

## Download

https://github.com/shaunre/MultiTool/releases/tag/Automation

I hope you find this useful, whether it's for GTA 6 or something else entirely!

