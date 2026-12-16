#SingleInstance Force

if not A_IsAdmin
{
    Run *RunAs "%A_ScriptFullPath%"
    ExitApp
}


textFilePath := A_ScriptDir "\buttons.txt"
savedMenuX := "none"
savedMenuY := "none"

defaultSendSelectedHotkey := "^+m"
defaultNavigateUpHotkey := "Up"
defaultNavigateDownHotkey := "Down"

defaultTargetWindow := "VConsole2"
defaultSendTilde := 0
defaultConsoleKey := "SC029"  ; Physical tilde/backtick key by default
defaultConsoleKeyDelay := 0
defaultScrollWheelNavigation := 0
defaultDisableQuickSelectVoiceover := 0
defaultCommandInput := "Paste"
defaultCloseConsoleWithEsc := 0
defaultCloseConsoleKey := "Esc"
defaultAdditionalSendEnabled := 0
defaultAdditionalSendText := ""
defaultHoldAdditionalKeys := 0
defaultCenterMenuHotkey := "^!``"

sendSelectedHotkey := defaultSendSelectedHotkey
navigateUpHotkey := defaultNavigateUpHotkey
navigateDownHotkey := defaultNavigateDownHotkey

targetWindow := defaultTargetWindow
sendTilde := defaultSendTilde
consoleKey := defaultConsoleKey
consoleKeyDelay := defaultConsoleKeyDelay
scrollWheelNavigation := defaultScrollWheelNavigation
disableQuickSelectVoiceover := defaultDisableQuickSelectVoiceover
commandInput := defaultCommandInput
closeConsoleWithEsc := defaultCloseConsoleWithEsc
closeConsoleKey := defaultCloseConsoleKey
additionalSendEnabled := defaultAdditionalSendEnabled
additionalSendText := defaultAdditionalSendText
holdAdditionalKeys := defaultHoldAdditionalKeys
centerMenuHotkey := defaultCenterMenuHotkey

FileRead, fileContent, %textFilePath%
lineArray := StrSplit(fileContent, "`n")

buttonTexts := []
speechTexts := []
buttonDisplayNames := []
buttonHasCustomNames := []
buttonInDropdown := []
buttonGroupNumbers := []
buttonGroupParents := []
buttonGroupBypass := []
groupChildHwndMap := {}
buttonTooltipMap := {}

; Rearranging buttons by dragging (see REARRANGE BUTTONS BY DRAGGING)
btnIndexHwnd := {}          ; button line number -> its control in the main menu
btnGroupLabelHwnd := {}     ; group parent control -> its "Group N" label
buttonOrderPerm := []       ; pending order (empty = nothing moved)
btnDragSrc := ""
btnDragActive := false
btnDragStartX := 0
btnDragStartY := 0
btnPendingA := 0
btnPendingB := 0
btnPendingMode := ""
btnPendingBefore := 0
btnPendingContext := ""
btnOverlayCreated := {}
globalSettingsButtonHwnd := 0
activeButtonTooltipHwnd := 0
quickSelectDropdownHwnd := 0
quickSelectTooltipActive := false

buttonAlternateTexts := []
buttonHotkeys := []
buttonToggleStates := []

activeButtonHotkeys := []
buttonHotkeyMap := {}
activeGlobalHotkeys := []

quickSelectIndexes := []

dropdownItems := ""
quickSelectCount := 0

; ============================================================
; ADVANCED NAVIGATION STATE
; ============================================================

; Coordinates in the recorder and the player are screen coordinates.
CoordMode, Mouse, Screen

buttonNavSteps := []
buttonNavDelays := []
bsNavSteps := []
bsNavDelay := 150
advNavDelay := 150

advNavOpen := false
advNavHwnd := 0
advNavSteps := []
advNavPage := 1
advFieldsPerPage := 15
advActiveIndex := 1
advActiveEdit := ""
advArmedField := ""
advNavControls := []
advRecordButtons := {}
advPlusButtons := {}
advMinusButtons := {}
advArmButtons := {}
advShowAllCoords := false
advCoordMarkers := {}

advRecordingActive := false
advRecordInsertIndex := 0
advRecordedActions := []
advRecordedTextBuffer := ""
advTypingState := {}
advLastRecordClickTime := 0
advDragRecordActive := false
advDragRecordStartX := 0
advDragRecordStartY := 0
advRecordPromptHwnd := 0

advNavRunning := false
groupRunActive := false
groupRunCancel := false
groupShakeCount := 0
groupLastShakeDirection := ""
groupLastShakeTime := 0
groupLastShakeX := 0
groupLastShakeY := 0
advCancel := false
advDragHolding := false
advDragButton := ""
advStepDelay := 150           ; default pause between steps (ms)
advShakeCount := 0
advLastShakeDirection := ""
advLastShakeTime := 0
advLastCancelX := 0
advLastCancelY := 0
ignoreMouseDetection := false

movementFuzzEnabled := true   ; smooth, slightly randomized mouse movement
clickFuzzEnabled := true      ; +/- 3 pixel click offset

; Physical keys watched by the recorder / step fields.
advKeyWatchState := {}
advKeyWatchList := []
advKeyWatchNames := StrSplit("A,B,C,D,E,F,G,H,I,J,K,L,M,N,O,P,Q,R,S,T,U,V,W,X,Y,Z,0,1,2,3,4,5,6,7,8,9,F1,F2,F3,F4,F5,F6,F7,F8,F9,F10,F11,F12,F13,F14,F15,F16,F17,F18,F19,F20,F21,F22,F23,F24,Numpad0,Numpad1,Numpad2,Numpad3,Numpad4,Numpad5,Numpad6,Numpad7,Numpad8,Numpad9,Up,Left,Right,Down,NumpadAdd,NumpadSub,NumpadMult,NumpadDiv,NumpadDot,Tab,Esc,Backspace,Delete,Insert,Home,End,PgUp,PgDn,PrintScreen,Pause,MButton,XButton1,XButton2", ",")

for advInitIndex, advInitKey in advKeyWatchNames
{
    advKeyWatchList.Push(advInitKey)
    advKeyWatchState[advInitKey] := false
}


inHotkeySettings := false

Loop % lineArray.MaxIndex()
{
    line := RTrim(lineArray[A_Index], "`r")
    trimmedLine := Trim(line)

    StringLower, lowerLine, trimmedLine

    if (lowerLine = "[hotkey settings]")
    {
        inHotkeySettings := true
        continue
    }

    if (!inHotkeySettings)
        continue

    equalPos := InStr(line, "=")

    if (equalPos)
    {
        settingName := Trim(SubStr(line, 1, equalPos - 1))
        settingValue := Trim(SubStr(line, equalPos + 1))

        StringLower, lowerSettingName, settingName

        if (lowerSettingName = "sendselected")
        {
            if (settingValue != "")
                sendSelectedHotkey := settingValue
        }
        else if (lowerSettingName = "navigateup")
        {
            if (settingValue != "")
                navigateUpHotkey := settingValue
        }
        else if (lowerSettingName = "navigatedown")
        {
            if (settingValue != "")
                navigateDownHotkey := settingValue
        }
        else if (lowerSettingName = "targetwindow")
        {
            ; An empty TargetWindow is intentional: use the last active
            ; non-tool application instead of matching a fixed window title.
            targetWindow := settingValue
        }
        else if (lowerSettingName = "sendtilde")
        {
            if (settingValue = "1")
                sendTilde := 1
            else
                sendTilde := 0
        }
        else if (lowerSettingName = "consolekey")
        {
            if (settingValue != "")
                consoleKey := settingValue
        }
        else if (lowerSettingName = "consolekeydelay")
            consoleKeyDelay := settingValue + 0
        else if (lowerSettingName = "scrollwheel")
        {
            if (settingValue = "1")
                scrollWheelNavigation := 1
            else
                scrollWheelNavigation := 0
        }
        else if (lowerSettingName = "disablevoiceover")
            disableQuickSelectVoiceover := (settingValue = "1") ? 1 : 0
        else if (lowerSettingName = "commandinput")
        {
            if (settingValue = "Manual typing")
                commandInput := "Manual typing"
            else
                commandInput := "Paste"
        }
        else if (lowerSettingName = "closeconsolewithesc")
        {
            if (settingValue = "1")
                closeConsoleWithEsc := 1
            else
                closeConsoleWithEsc := 0
        }
        else if (lowerSettingName = "closeconsolekey")
        {
            if (settingValue != "")
                closeConsoleKey := settingValue
        }
        else if (lowerSettingName = "additionalsendenabled")
            additionalSendEnabled := (settingValue = "1") ? 1 : 0
        else if (lowerSettingName = "additionalsendtext")
            additionalSendText := settingValue
        else if (lowerSettingName = "holdadditionalkeys")
            holdAdditionalKeys := (settingValue = "1") ? 1 : 0
        else if (lowerSettingName = "centermenu")
        {
            if (settingValue != "")
                centerMenuHotkey := settingValue
        }
        else if (lowerSettingName = "lastx")
            savedMenuX := settingValue
        else if (lowerSettingName = "lasty")
            savedMenuY := settingValue
    }
}


; ============================================================
; PROCESS BUTTONS.TXT
; ============================================================

inHotkeySettings := false

Loop % lineArray.MaxIndex()
{
    line := RTrim(lineArray[A_Index], "`r")
    trimmedLine := Trim(line)

    StringLower, lowerLine, trimmedLine

    if (lowerLine = "[hotkey settings]")
    {
        inHotkeySettings := true
        continue
    }

    if (inHotkeySettings)
        continue

    if (trimmedLine = "")
        continue

    ; Ignore stray position entries left by older versions of the position saver.
    if (RegExMatch(trimmedLine, "i)^Last[XY]\s*="))
        continue

    ; Advanced navigation steps live in a [nav=...] tag; read them, then
    ; remove the tag so the rest of the line parses exactly as before.
    buttonNavSteps[A_Index] := ExtractNavSteps(line)
    buttonNavDelays[A_Index] := ExtractNavDelay(line)
    line := RemoveNavDelayTag(line)
    line := RemoveNavTag(line)

    ParseButtonLine(line, buttonText, displayName, speechText, hasCustomName, inDropdown, alternateText, buttonHotkey, groupNumber, groupIsParent, groupBypass)

    buttonTexts[A_Index] := buttonText
    speechTexts[A_Index] := speechText
    buttonDisplayNames[A_Index] := displayName
    buttonHasCustomNames[A_Index] := hasCustomName
    buttonInDropdown[A_Index] := inDropdown
    buttonGroupNumbers[A_Index] := groupNumber
    buttonGroupParents[A_Index] := groupIsParent
    buttonGroupBypass[A_Index] := groupBypass

    buttonAlternateTexts[A_Index] := alternateText
    buttonHotkeys[A_Index] := buttonHotkey

    buttonToggleStates[A_Index] := 0

    if (inDropdown)
    {
        quickSelectCount++
        quickSelectIndexes[quickSelectCount] := A_Index

        if (dropdownItems != "")
            dropdownItems .= "|"

        dropdownItems .= displayName
    }
}


; ============================================================
; INITIAL SELECTION
; ============================================================

quickSelectPosition := 1


; ============================================================
; SPEECH
; ============================================================

voice := ComObjCreate("SAPI.SpVoice")

voice.Rate := -2
voice.Volume := 70


; ============================================================
; CALCULATE BUTTON LAYOUT
; ============================================================

; Start a new column after 10 visible macro buttons. The + button is separate.
maxButtonsPerColumn := 15

buttonCount := 0

Loop % lineArray.MaxIndex()
{
    line := RTrim(lineArray[A_Index], "`r")
    trimmedLine := Trim(line)

    StringLower, lowerLine, trimmedLine

    if (lowerLine = "[hotkey settings]")
        break

    if (trimmedLine = "")
        continue

    if (RegExMatch(trimmedLine, "i)^Last[XY]\s*="))
        continue

    if (buttonGroupNumbers[A_Index] && !buttonGroupParents[A_Index])
        continue

    buttonCount++
}


; The + button is always present as the final button.
displayButtonCount := buttonCount + 1


if (displayButtonCount > 0)
    columnCount := Ceil(displayButtonCount / maxButtonsPerColumn)
else
    columnCount := 1

columnWidth := 210


; If + is the only button in its column, don't give it a full column width.
if (buttonCount > 0 && Mod(buttonCount, maxButtonsPerColumn) = 0)
{
    ; All regular buttons fill complete columns, and + starts a new
    ; column. Only give that final column enough room for the + button.
    mainGuiWidth := ((columnCount - 1) * columnWidth) + 60
}
else
{
    ; + shares the last column with regular buttons.
    mainGuiWidth := (columnCount * columnWidth) + 10
}

if (mainGuiWidth < 220)
    mainGuiWidth := 220


if (displayButtonCount < maxButtonsPerColumn)
    rowsNeeded := displayButtonCount
else
    rowsNeeded := maxButtonsPerColumn


mainGuiHeight := 90 + (rowsNeeded * 40) + 10


; ============================================================
; PREVENT MINIMIZE FROM ACTIVATING THE OVERLAY
; ============================================================

OnMessage(0x0112, "HandleMainGuiSysCommand")
OnMessage(0x0021, "HandleMainGuiMouseActivate")
OnMessage(0x007B, "HandleGroupMenuContextMenu")
OnMessage(0x0319, "AdvHandleMediaAppCommand")


; ============================================================
; CREATE MAIN GUI
; ============================================================
; +AlwaysOnTop keeps the menu visible.
; E0x08000000 = WS_EX_NOACTIVATE, so clicking the overlay
; does not make it the foreground window and steal focus from the game.

; Open where the menu was last time if that spot is still on a connected
; monitor; otherwise open on the primary monitor.
ResolveMenuStartPosition(savedMenuX, savedMenuY, mainGuiWidth, mainGuiHeight)

Gui +LastFound +AlwaysOnTop +E0x08000000
Gui, Show, % "x" . savedMenuX . " y" . savedMenuY . " w" . mainGuiWidth . " h" . mainGuiHeight, Multi-tool
mainGuiHwnd := WinExist()

; Remember where the menu is: when the script exits or reloads, and every few seconds.
OnExit("SaveMenuPositionOnExit")
SetTimer, SaveMenuPositionTimerLabel, 3000
OnMessage(0x200, "MainGuiMouseMove")
OnMessage(0x205, "MainGuiRightButtonUp")


; ============================================================
; RELOAD WHILE PRESERVING THE MENU POSITION
; ============================================================

ReloadMainMenu()
{
    SaveMenuPosition()

    Reload
}


; ============================================================
; FORMAT HOTKEY FOR MACRO BUTTON LABELS
; ============================================================

FormatHotkeyForDisplay(hotkey)
{
    prefix := ""
    keyName := hotkey

    while (SubStr(keyName, 1, 1) = "^"
        || SubStr(keyName, 1, 1) = "!"
        || SubStr(keyName, 1, 1) = "+"
        || SubStr(keyName, 1, 1) = "#"
        || SubStr(keyName, 1, 1) = "*"
        || SubStr(keyName, 1, 1) = "~"
        || SubStr(keyName, 1, 1) = "$")
    {
        modifier := SubStr(keyName, 1, 1)
        keyName := SubStr(keyName, 2)

        if (modifier = "^" && !InStr(prefix, "Ctrl"))
            prefix .= (prefix = "" ? "" : "+") . "Ctrl"
        else if (modifier = "!" && !InStr(prefix, "Alt"))
            prefix .= (prefix = "" ? "" : "+") . "Alt"
        else if (modifier = "+" && !InStr(prefix, "Shift"))
            prefix .= (prefix = "" ? "" : "+") . "Shift"
        else if (modifier = "#" && !InStr(prefix, "Win"))
            prefix .= (prefix = "" ? "" : "+") . "Win"
    }

    StringUpper, keyName, keyName

    if (prefix != "" && keyName != "")
        return prefix . "+" . keyName

    return keyName
}


; ============================================================
; TRACK LAST ACTIVE NON-MENU WINDOW
; Used as a fallback when the target window isn't found.
; ============================================================

lastActiveHwnd := 0
SetTimer, TrackLastActiveWindow, 100


; ============================================================
; DROPDOWN
; ============================================================

dropdownWidth := mainGuiWidth - 20

if (quickSelectCount > 0)
{
    Gui, Add, DropDownList, x10 y50 w%dropdownWidth% vQuickSelect gQuickSelectChanged, %dropdownItems%
}
else
{
    Gui, Add, DropDownList, x10 y50 w%dropdownWidth% vQuickSelect gQuickSelectChanged, QuickSelect List items appear here
    GuiControl, Choose, QuickSelect, 1
}

GuiControlGet, quickSelectDropdownHwnd, Hwnd, QuickSelect

; ============================================================
; EDIT HOTKEYS
; ============================================================

topButtonWidth := Floor((mainGuiWidth - 30) / 2)
helpButtonX := 20 + topButtonWidth

Gui, Add, Button, x10 y10 w%topButtonWidth% h30 gOpenHotkeySettings vGlobalSettingsButton, Settings
GuiControlGet, globalSettingsButtonHwnd, Hwnd, GlobalSettingsButton

Gui, Add, Button, x%helpButtonX% y10 w%topButtonWidth% h30 gOpenHelpMenu, Help


; ============================================================
; REGULAR BUTTONS
; ============================================================

buttonNumber := 0

Loop % lineArray.MaxIndex()
{
    line := RTrim(lineArray[A_Index], "`r")
    trimmedLine := Trim(line)

    StringLower, lowerLine, trimmedLine

    if (lowerLine = "[hotkey settings]")
        break

    if (trimmedLine = "")
        continue

    if (buttonGroupNumbers[A_Index] && !buttonGroupParents[A_Index])
        continue

    buttonNumber++

    displayName := buttonDisplayNames[A_Index]
    if (buttonHotkeys[A_Index] != "")
        displayName .= " | " . FormatHotkeyForDisplay(buttonHotkeys[A_Index])

    buttonName := "MyButton" A_Index

    zeroBasedNumber := buttonNumber - 1

    columnNumber := Floor(zeroBasedNumber / maxButtonsPerColumn)

    rowNumber := Mod(zeroBasedNumber, maxButtonsPerColumn)

    buttonX := 10 + (columnNumber * columnWidth)

    buttonY := 90 + (rowNumber * 40)

    ; Group parents use a narrower button so the group label sits beside it.
    if (buttonGroupNumbers[A_Index] && buttonGroupParents[A_Index])
    {
        Gui, Add, Button, x%buttonX% y%buttonY% w140 h30 gButtonPress v%buttonName%, %displayName%
        GuiControlGet, macroButtonHwnd, Hwnd, %buttonName%
        buttonTooltipMap[macroButtonHwnd] := "Right click to edit"
        btnIndexHwnd[A_Index] := macroButtonHwnd + 0
        groupLabel := "Group " . buttonGroupNumbers[A_Index]
        groupLabelX := buttonX + 145
        Gui, Add, Text, x%groupLabelX% y%buttonY% w60 h30 +0x200 hwndgroupLabelHwnd, %groupLabel%
        btnGroupLabelHwnd[macroButtonHwnd + 0] := groupLabelHwnd + 0
    }
    else
    {
        Gui, Add, Button, x%buttonX% y%buttonY% w200 h30 gButtonPress v%buttonName%, %displayName%
        GuiControlGet, macroButtonHwnd, Hwnd, %buttonName%
        buttonTooltipMap[macroButtonHwnd] := "Right click to edit"
        btnIndexHwnd[A_Index] := macroButtonHwnd + 0
    }
}


; ============================================================
; ADD BUTTON
; ============================================================

buttonNumber++

zeroBasedNumber := buttonNumber - 1

columnNumber := Floor(zeroBasedNumber / maxButtonsPerColumn)

rowNumber := Mod(zeroBasedNumber, maxButtonsPerColumn)

if (columnCount = 1)
    buttonX := Floor((mainGuiWidth - 40) / 2)
else if (Mod(buttonCount, maxButtonsPerColumn) = 0)
    buttonX := 10 + (columnNumber * columnWidth)
else
    buttonX := 10 + (columnNumber * columnWidth) + 85

buttonY := 90 + (rowNumber * 40)

Gui, Add, Button, x%buttonX% y%buttonY% w40 h30 gButtonPress vAddButton, +


; ============================================================
; INITIAL DROPDOWN SELECTION
; ============================================================

if (quickSelectCount > 0)
    GuiControl, Choose, QuickSelect, 1


; ============================================================
; HOTKEYS
; ============================================================

SetupHotkeys()

SetupButtonHotkeys()

return


; ============================================================
; BUTTON PRESS
; ============================================================

ButtonPress:

    ; The + button opens a blank editor.
    if (A_GuiControl = "AddButton")
    {
        OpenButtonSettings(0)
        return
    }

    buttonName := A_GuiControl

    buttonIndex := SubStr(buttonName, 9)

    if (buttonGroupNumbers[buttonIndex] && buttonGroupParents[buttonIndex])
        RunButtonGroup(buttonIndex)
    else
        ExecuteItem(buttonIndex)

return


; ============================================================
; RIGHT-CLICK BUTTON SETTINGS
; ============================================================

GuiContextMenu:

    ; Group-menu child buttons use the same global GuiContextMenu label.
    ; Handle them here before the main-menu button checks.
    if (A_Gui = "GroupMenu")
    {
        childIndex := groupChildHwndMap[A_GuiControlHwnd]

        if (childIndex)
            OpenButtonSettings(childIndex)

        return
    }

    if (A_GuiControl = "")
        return

    ; The + button has no right-click settings.
    if (SubStr(A_GuiControl, 1, 8) != "MyButton")
        return

    buttonIndex := SubStr(A_GuiControl, 9)

    OpenButtonSettings(buttonIndex)

    if (buttonGroupNumbers[buttonIndex] && buttonGroupParents[buttonIndex])
        OpenGroupMenu(buttonIndex)

return


; ============================================================
; GROUP MENU RIGHT-CLICK HANDLER
; ============================================================

HandleGroupMenuContextMenu(wParam, lParam, msg, hwnd)
{
    global groupChildHwndMap

    ; WM_CONTEXTMENU sends the clicked control's HWND in wParam.
    ; This is more reliable than A_GuiControlHwnd for dynamically
    ; created buttons in a secondary GUI.
    if (groupChildHwndMap.HasKey(wParam))
    {
        childIndex := groupChildHwndMap[wParam]
        if (childIndex)
            OpenButtonSettings(childIndex)

        ; Returning 0 prevents any default context menu from appearing.
        return 0
    }
}


; ============================================================
; GROUP RUNNER AND GROUP MENU
; ============================================================

RunButtonGroup(parentIndex)
{
    global buttonGroupNumbers
    global buttonGroupParents
    global buttonGroupBypass
    global lineArray
    global groupRunActive
    global groupRunCancel
    global advNavRunning
    global advShakeCount
    global advLastShakeDirection
    global advLastShakeTime
    global advLastCancelX
    global advLastCancelY
    global groupShakeCount
    global groupLastShakeDirection
    global groupLastShakeTime
    global groupLastShakeX
    global groupLastShakeY

    ; Resolve the parent's group directly from its saved line so execution
    ; does not depend on cached group metadata from the GUI/editor.
    parentLine := lineArray[parentIndex]
    ParseButtonLine(parentLine, parentText, parentDisplayName, parentSpeechText
        , parentHasCustomName, parentInDropdown, parentAlternateText
        , parentHotkey, groupNumber, parentIsParent, parentBypass)

    if (!groupNumber)
    {
        ExecuteItem(parentIndex)
        return
    }

    if (groupRunActive)
        return

    groupRunActive := true
    groupRunCancel := false
    advShakeCount := 0
    advLastShakeDirection := ""
    advLastShakeTime := 0
    advLastCancelX := 0
    advLastCancelY := 0
    groupShakeCount := 0
    groupLastShakeDirection := ""
    groupLastShakeTime := 0
    groupLastShakeX := 0
    groupLastShakeY := 0
    SetTimer, AdvCheckMouseCancelLabel, 10

    ; Always execute the parent first, followed by eligible children in file order.
    ; ExecuteItem is synchronous, but explicitly wait for any navigation state
    ; to clear before advancing the group. This prevents a stale/busy navigation
    ; flag from causing the next member's navigation routine to be rejected.
    ExecuteItem(parentIndex)
    while (advNavRunning && !groupRunCancel)
        Sleep, 10

    if (!groupRunCancel)
    {
        Loop % lineArray.MaxIndex()
        {
            idx := A_Index
            if (idx = parentIndex)
                continue

            ; Re-parse each saved line at execution time. This keeps group
            ; membership independent of QuickSelect, display names, and any
            ; stale arrays left behind by editing or moving buttons.
            childLine := lineArray[idx]
            if (Trim(childLine) = "" || InStr(Trim(childLine), "[hotkey settings]") = 1)
                continue

            ParseButtonLine(childLine, childText, childDisplayName, childSpeechText
                , childHasCustomName, childInDropdown, childAlternateText
                , childHotkey, childGroupNumber, childIsParent, childBypass)

            if (childGroupNumber != groupNumber || childIsParent)
                continue
            if (childBypass)
                continue

            ExecuteItem(idx)

            ; A command-only member has no navigation to wait for and advances
            ; immediately. A member with navigation must finish it before the
            ; next group member begins.
            while (advNavRunning && !groupRunCancel)
                Sleep, 10

            if (groupRunCancel)
                break
        }
    }

    SetTimer, AdvCheckMouseCancelLabel, Off
    groupRunActive := false
    groupRunCancel := false
}

OpenGroupMenu(parentIndex)
{
    global buttonGroupNumbers
    global buttonGroupParents
    global buttonDisplayNames
    global lineArray
    global groupChildHwndMap
    global groupChildLabelMap
    global GroupChildHwnd
    global mainGuiHwnd

    groupChildHwndMap := {}
    groupChildLabelMap := {}

    groupNumber := buttonGroupNumbers[parentIndex]
    if (!groupNumber)
        return

    Gui, GroupMenu:Destroy
    Gui, GroupMenu:New, +AlwaysOnTop, % "Group " . groupNumber
    Gui, GroupMenu:Margin, 10, 10

    childCount := 0

    ; Include the parent as a separate menu item. Clicking it executes only
    ; the parent's own command; it does not run the entire group.
    childCount++
    parentLabel := buttonDisplayNames[parentIndex]
    if (buttonHotkeys[parentIndex] != "")
        parentLabel .= " | " . FormatHotkeyForDisplay(buttonHotkeys[parentIndex])
    parentY := 10 + ((childCount - 1) * 35)
    Gui, GroupMenu:Add, Button, % "x10 y" . parentY . " w220 h28 gGroupMenuButton hwndGroupChildHwnd", %parentLabel%
    groupChildHwndMap[GroupChildHwnd] := parentIndex
    groupChildLabelMap[parentLabel] := parentIndex

    Loop % lineArray.MaxIndex()
    {
        idx := BtnContentAtSlot(A_Index)
        if (idx = parentIndex)
            continue
        if (buttonGroupNumbers[idx] != groupNumber || buttonGroupParents[idx])
            continue

        childCount++
        childLabel := buttonDisplayNames[idx]
        if (buttonHotkeys[idx] != "")
            childLabel .= " | " . FormatHotkeyForDisplay(buttonHotkeys[idx])
        childY := 10 + ((childCount - 1) * 35)
        Gui, GroupMenu:Add, Button, % "x10 y" . childY . " w220 h28 gGroupMenuButton hwndGroupChildHwnd", %childLabel%
        groupChildHwndMap[GroupChildHwnd] := idx
        groupChildLabelMap[childLabel] := idx
    }

    if (!childCount)
        Gui, GroupMenu:Add, Text, x10 y10 w220, This group has no child buttons yet.

    menuHeight := 25 + (childCount * 35)
    if (menuHeight < 60)
        menuHeight := 60

    Gui, GroupMenu:Show, % "w240 h" . menuHeight

    ; Keep the group pop-out on the same monitor as the main Multi-tool.
    Gui, GroupMenu:+LastFound
    groupMenuHwnd := WinExist()
    PositionGuiNextToWindow(groupMenuHwnd, mainGuiHwnd)
}

GroupMenuButton:
    global groupChildLabelMap
    ; Resolve the clicked child using its displayed button label.
    if (groupChildLabelMap.HasKey(A_GuiControl))
    {
        childIndex := groupChildLabelMap[A_GuiControl]
        ExecuteItem(childIndex)
    }
return

GroupMenuGuiClose:
    Gui, GroupMenu:Destroy
return


; ============================================================
; EXECUTE SELECTED DROPDOWN ITEM
; ============================================================

ExecuteSelectedItem:

    if (quickSelectCount <= 0)
        return

    buttonIndex := quickSelectIndexes[quickSelectPosition]

    if (buttonGroupNumbers[buttonIndex] && buttonGroupParents[buttonIndex])
        RunButtonGroup(buttonIndex)
    else
        ExecuteItem(buttonIndex)

return


; ============================================================
; EXECUTE ITEM
; ============================================================

ExecuteItem(buttonIndex)
{
    global buttonTexts
    global buttonAlternateTexts
    global buttonToggleStates
    global targetWindow
    global sendTilde
    global consoleKey
    global consoleKeyDelay
    global commandInput
    global closeConsoleWithEsc
    global closeConsoleKey
    global additionalSendEnabled
    global additionalSendText
    global holdAdditionalKeys
    global lastActiveHwnd
    global buttonNavSteps
    global buttonNavDelays

    fullText := buttonTexts[buttonIndex]

    navSteps := buttonNavSteps[buttonIndex]
    hasNav := (IsObject(navSteps) && navSteps.Length() > 0)

    ; A button with navigation but no primary command can still hold the
    ; configured additional keys throughout the navigation routine.
    if (hasNav && Trim(fullText) = "")
    {
        if (additionalSendEnabled && holdAdditionalKeys && additionalSendText != "")
            AdvRunNavOnly(navSteps, buttonNavDelays[buttonIndex], additionalSendText)
        else
            AdvRunNavOnly(navSteps, buttonNavDelays[buttonIndex])
        return
    }

    hasAlternate := (buttonAlternateTexts[buttonIndex] != "")
    heldAdditionalKeys := []

    if (hasAlternate)
    {
        if (buttonToggleStates[buttonIndex] = 0)
            fullText := buttonTexts[buttonIndex]
        else
            fullText := buttonAlternateTexts[buttonIndex]
    }
    ; Only prepare the clipboard when there is text to paste.
    if (commandInput != "Manual typing" && Trim(fullText) != "")
    {
        Clipboard := fullText
        Sleep, 50
    }

  

    SetTitleMatchMode, 2

    ; A configured target is authoritative. Never send to another window
    ; merely because the configured title cannot currently be found.
    targetSpec := ""

    if (Trim(targetWindow) != "")
    {
        if (!WinExist(targetWindow))
            return
        targetSpec := targetWindow
    }
    else if (lastActiveHwnd && WinExist("ahk_id " . lastActiveHwnd))
        targetSpec := "ahk_id " . lastActiveHwnd

    if (targetSpec = "")
        return

  if (!WinActive(targetSpec))
{
    WinActivate, %targetSpec%
    WinWaitActive, %targetSpec%,, 2
    if (!WinActive(targetSpec))
        return
}
    {
       

        ; Send the configured console-opening key as a physical down/up
        ; press. The default SC029 is the grave/backtick key (`), not tilde:
        ; do not hold Shift, because TF2 and many games bind the console to `.
        if (sendTilde)
        {
            SendConsoleOpenKey(consoleKey)

            Sleep, 300
            ; Optional extra wait after opening the console, before sending anything else.
            if (consoleKeyDelay > 0)
                Sleep, %consoleKeyDelay%
        }

        ; Choose how the command is entered.
        if (commandInput = "Manual typing")
        {
            ; In Manual typing mode, use the first character as a real keypress
            ; to open the game's chat/command input (e.g. "t hello" presses T),
            ; then type the remainder as literal text so it cannot trigger keybinds.
            if (StrLen(fullText) > 1 && SubStr(fullText, 1, 1) != " ")
            {
                openerKey := SubStr(fullText, 1, 1)
                remainingText := SubStr(fullText, 2)
                openerDown := "{" . openerKey . " down}"
                openerUp := "{" . openerKey . " up}"
                SendEvent, %openerDown%
                Sleep, 40
                SendEvent, %openerUp%
                ; Give the game a moment to open the input field before typing.
                Sleep, 200
                if (remainingText != "")
                    SendInput, {Text}%remainingText%
            }
            else
            {
                ; For a one-character command or text beginning with a space,
                ; there is no separate opener to split off.
                SendInput, {Text}%fullText%
            }
            Sleep, 150
            SendEvent, {Enter down}
            Sleep, 50
            SendEvent, {Enter up}
            Sleep, 100
        }
        else
        {
            ; Paste the command and submit it with Enter.
            SendEvent, {Ctrl down}
            Sleep, 40
            SendEvent, {v down}
            Sleep, 40
            SendEvent, {v up}
            Sleep, 40
            SendEvent, {Ctrl up}

            ; Give the game time to process the paste before pressing Enter.
            Sleep, 200

            SendEvent, {Enter down}
            Sleep, 50
            SendEvent, {Enter up}
            Sleep, 100
        }

        ; Optional additional command, sent after the primary command.
        if (additionalSendEnabled && additionalSendText != "")
        {
            if (holdAdditionalKeys)
            {
                ; Hold each character as a physical key until navigation ends.
                heldAdditionalKeys := SendAdditionalKeysDown(additionalSendText)
            }
            else if (commandInput = "Manual typing")
            {
                additionalText := additionalSendText

                if (StrLen(additionalText) > 1 && SubStr(additionalText, 1, 1) != " ")
                {
                    additionalOpener := SubStr(additionalText, 1, 1)
                    additionalRemainder := SubStr(additionalText, 2)
                    additionalDown := "{" . additionalOpener . " down}"
                    additionalUp := "{" . additionalOpener . " up}"
                    SendEvent, %additionalDown%
                    Sleep, 40
                    SendEvent, %additionalUp%
                    Sleep, 200
                    if (additionalRemainder != "")
                        SendInput, {Text}%additionalRemainder%
                }
                else
                    SendInput, {Text}%additionalText%

                Sleep, 150
                SendEvent, {Enter down}
                Sleep, 50
                SendEvent, {Enter up}
                Sleep, 100
            }
            else
            {
                additionalClipboard := ClipboardAll
                Clipboard := additionalSendText

                SendEvent, {Ctrl down}
                Sleep, 40
                SendEvent, {v down}
                Sleep, 40
                SendEvent, {v up}
                Sleep, 40
                SendEvent, {Ctrl up}
                Sleep, 200
                SendEvent, {Enter down}
                Sleep, 50
                SendEvent, {Enter up}
                Sleep, 100

                Clipboard := additionalClipboard
            }
        }

        if (hasAlternate)
        {
            if (buttonToggleStates[buttonIndex] = 0)
                buttonToggleStates[buttonIndex] := 1
            else
                buttonToggleStates[buttonIndex] := 0
        }
    }

    ; Advanced navigation runs after both commands have been sent.
    if (hasNav && targetSpec != "")
    {
        ; Do not silently lose this button's navigation if a previous routine
        ; has not yet cleared its running flag.
        while (advNavRunning)
            Sleep, 10

        Sleep, 300
        RunAdvancedNavigation(navSteps, buttonNavDelays[buttonIndex])
    }

    ; Release additional held keys only after navigation has completed.
    if (IsObject(heldAdditionalKeys) && heldAdditionalKeys.Length() > 0)
        ReleaseAdditionalKeys(heldAdditionalKeys)

    ; Closing the console is deliberately the final action.
    if (targetSpec != "" && closeConsoleWithEsc)
    {
        Sleep, 100
        keyNameToSend := Trim(closeConsoleKey)
        if (SubStr(keyNameToSend, 1, 1) = "{" && SubStr(keyNameToSend, 0) = "}")
            keyNameToSend := SubStr(keyNameToSend, 2, StrLen(keyNameToSend) - 2)

        keyDown := "{" . keyNameToSend . " down}"
        keyUp := "{" . keyNameToSend . " up}"
        SendEvent, %keyDown%
        Sleep, 40
        SendEvent, %keyUp%
    }
}


SendConsoleOpenKey(keyName)
{
    keyName := Trim(keyName)
    if (keyName = "")
        return

    ; Accept either the raw scan-code setting or a key name returned by
    ; the Hotkey control. SC029 is sent unshifted as the grave/backtick key.
    if (SubStr(keyName, 1, 1) = "{" && SubStr(keyName, 0) = "}")
        keyName := SubStr(keyName, 2, StrLen(keyName) - 2)

    if (RegExMatch(keyName, "i)^SC[0-9A-F]{3}$"))
        sendToken := keyName
    else
    {
        scanCode := GetKeySC(keyName)
        if (scanCode)
            sendToken := "sc" . Format("{:03X}", scanCode)
        else
            sendToken := keyName
    }

    keyDown := "{" . sendToken . " down}"
    keyUp := "{" . sendToken . " up}"
    SendEvent, %keyDown%
    Sleep, 40
    SendEvent, %keyUp%
}


SendAdditionalKeysDown(keyText)
{
    heldKeys := []

    ; Parse one character at a time, then send its physical keyboard scan code.
    ; All keys remain down together until ReleaseAdditionalKeys is called.
    Loop, Parse, keyText
    {
        keyName := A_LoopField

        if (keyName = " ")
            keyName := "Space"
        else if (keyName = "`t")
            keyName := "Tab"

        scanCode := GetKeySC(keyName)

        if (scanCode)
        {
            scanToken := "sc" . Format("{:03X}", scanCode)
            keyDown := "{" . scanToken . " down}"
            SendEvent, %keyDown%
            heldKeys.Push(scanToken)
        }
        else
        {
            ; Fallback for named keys that do not resolve to a scan code.
            keyDown := "{" . keyName . " down}"
            SendEvent, %keyDown%
            heldKeys.Push(keyName)
        }

        Sleep, 15
    }

    return heldKeys
}

ReleaseAdditionalKeys(heldKeys)
{
    ; Release each physical key only after the navigation routine returns.
    Loop, % heldKeys.Length()
    {
        keyIndex := heldKeys.Length() - A_Index + 1
        keyUp := "{" . heldKeys[keyIndex] . " up}"
        SendEvent, %keyUp%
        Sleep, 15
    }
}


; ============================================================
; CHANGE QUICKSELECT LIST
; ============================================================

ChangeQuickSelect(direction)
{
    global quickSelectCount
    global quickSelectPosition

    if (quickSelectCount <= 0)
        return

    quickSelectPosition += direction

    if (quickSelectPosition < 1)
        quickSelectPosition := quickSelectCount

    if (quickSelectPosition > quickSelectCount)
        quickSelectPosition := 1

    GuiControl, Choose, QuickSelect, %quickSelectPosition%

    SpeakSelection()
}


; ============================================================
; SPEAK SELECTION
; ============================================================

SpeakSelection()
{
    global quickSelectPosition
    global quickSelectIndexes
    global speechTexts
    global buttonDisplayNames
    global voice
    global disableQuickSelectVoiceover
    global quickSelectCount

    if (quickSelectCount <= 0)
        return

    originalIndex := quickSelectIndexes[quickSelectPosition]
    selectedName := buttonDisplayNames[originalIndex]

    ; Show the selected macro name regardless of whether voiceover is enabled.
    ToolTip, % "Selected: " . selectedName,,, 2
    SetTimer, HideQuickSelectSelectionTooltip, -1500

    if (disableQuickSelectVoiceover)
    {
        voice.Speak("", 2)
        return
    }

    textToSpeak := speechTexts[originalIndex]
    voice.Speak("", 2)
    voice.Speak(textToSpeak, 1)
}


HideQuickSelectSelectionTooltip:
    ToolTip,,,, 2
return


; ============================================================
; DROPDOWN CHANGED
; ============================================================

QuickSelectChanged:

    if (quickSelectCount <= 0)
        return

    GuiControlGet, selectedText,, QuickSelect

    Loop % quickSelectCount
    {
        originalIndex := quickSelectIndexes[A_Index]

        itemDisplayName := buttonDisplayNames[originalIndex]

        if (itemDisplayName = selectedText)
        {
            quickSelectPosition := A_Index
            break
        }
    }

    SpeakSelection()

return


; ============================================================
; PARSE BUTTON LINE
; ============================================================

ParseButtonLine(line, ByRef buttonText, ByRef displayName, ByRef speechText, ByRef hasCustomName, ByRef inDropdown, ByRef alternateText, ByRef buttonHotkey, ByRef groupNumber, ByRef groupIsParent, ByRef groupBypass)
{
    buttonText := ""
    displayName := ""
    speechText := ""
    hasCustomName := 0
    inDropdown := 0
    alternateText := ""
    buttonHotkey := ""
    groupNumber := 0
    groupIsParent := 0
    groupBypass := RegExMatch(line, "i)\[groupbypass\]")

    if RegExMatch(line, "i)\[group=(\d+)(?:\s*,\s*(parent))?\]", groupMatch)
    {
        groupNumber := groupMatch1 + 0
        if (groupMatch2 != "")
            groupIsParent := 1
    }

    if RegExMatch(line, "i)\[alternate=(.*?)\]", alternateMatch)
        alternateText := Trim(alternateMatch1)

    if RegExMatch(line, "i)\[hotkey=(.*?)\]", hotkeyMatch)
        buttonHotkey := Trim(hotkeyMatch1)

    cleanLine := line

    cleanLine := RegExReplace(cleanLine, "i)\s*\[alternate=.*?\]", "")

    cleanLine := RegExReplace(cleanLine, "i)\s*\[hotkey=.*?\]", "")
    cleanLine := RegExReplace(cleanLine, "i)\s*\[navdelay=\d+\]", "")
    ; Ignore the temporary [noquickselect] format used by an intermediate version.
    ; QuickSelect membership is determined by the original pipe convention.
    cleanLine := RegExReplace(cleanLine, "i)\s*\[noquickselect\]", "")

    cleanLine := RegExReplace(cleanLine, "i)\s*\[alternateName=.*?\]", "")
    cleanLine := RegExReplace(cleanLine, "i)\s*\[group=\d+(?:\s*,\s*parent)?\]", "")
    cleanLine := RegExReplace(cleanLine, "i)\s*\[groupbypass\]", "")

    cleanLine := Trim(cleanLine)

    firstSeparator := InStr(cleanLine, "|")


    if (firstSeparator)
    {
        buttonText := Trim(SubStr(cleanLine, 1, firstSeparator - 1))

        ; Double ||
        if (SubStr(cleanLine, firstSeparator + 1, 1) = "|")
        {
            ; Double || means included in QuickSelect. The name may be blank.
            inDropdown := 1
            displayName := Trim(SubStr(cleanLine, firstSeparator + 2))
        }
        else
        {
            ; Single | means excluded from QuickSelect. The name may be blank.
            inDropdown := 0
            displayName := Trim(SubStr(cleanLine, firstSeparator + 1))
        }

        ; An empty name means the command itself is displayed as the button name.
        ; Keep hasCustomName false so the editor leaves the name field empty.
        if (displayName = "")
        {
            hasCustomName := 0
            displayName := buttonText
            speechText := GetDefaultSpeechText(buttonText)
        }
        else
        {
            hasCustomName := 1
            speechText := displayName
        }
    }
    else
    {
        buttonText := cleanLine

        ; No custom name means the send command itself
        ; is the button name.
        displayName := buttonText

        hasCustomName := 0

        ; Commands without a custom name remain in QuickSelect by default.
        ; For custom names, the original single/double-pipe convention applies.
        inDropdown := 1

        speechText := GetDefaultSpeechText(buttonText)
    }
}


; ============================================================
; POSITION A SECONDARY WINDOW BESIDE THE MAIN MENU
; ============================================================

PositionGuiNextToMain(guiHwnd)
{
    global mainGuiHwnd

    if (!guiHwnd || !mainGuiHwnd)
        return

    WinGetPos, mainX, mainY, mainW, mainH, ahk_id %mainGuiHwnd%
    WinGetPos,,, guiW, guiH, ahk_id %guiHwnd%

    if (mainW <= 0 || mainH <= 0 || guiW <= 0 || guiH <= 0)
        return

    mainCenterX := mainX + (mainW // 2)
    mainCenterY := mainY + (mainH // 2)

    SysGet, monitorCount, MonitorCount
    monitorFound := false

    Loop, %monitorCount%
    {
        monitorIndex := A_Index
        SysGet, MonitorWorkArea, MonitorWorkArea, %monitorIndex%

        if (mainCenterX >= MonitorWorkAreaLeft && mainCenterX < MonitorWorkAreaRight
            && mainCenterY >= MonitorWorkAreaTop && mainCenterY < MonitorWorkAreaBottom)
        {
            monitorFound := true
            break
        }
    }

    if (!monitorFound)
        SysGet, MonitorWorkArea, MonitorWorkArea, 1

    gap := 10
    guiX := mainX + mainW + gap

    if (guiX + guiW > MonitorWorkAreaRight)
        guiX := mainX - guiW - gap

    if (guiX < MonitorWorkAreaLeft)
        guiX := MonitorWorkAreaLeft
    if (guiX + guiW > MonitorWorkAreaRight)
        guiX := MonitorWorkAreaRight - guiW

    guiY := mainY
    if (guiY + guiH > MonitorWorkAreaBottom)
        guiY := MonitorWorkAreaBottom - guiH
    if (guiY < MonitorWorkAreaTop)
        guiY := MonitorWorkAreaTop

    WinMove, ahk_id %guiHwnd%,, %guiX%, %guiY%
}


; ============================================================
; POSITION A SECONDARY WINDOW BESIDE ANOTHER WINDOW
; ============================================================

PositionGuiNextToWindow(guiHwnd, referenceHwnd)
{
    if (!guiHwnd || !referenceHwnd)
        return

    WinGetPos, refX, refY, refW, refH, ahk_id %referenceHwnd%
    WinGetPos,,, guiW, guiH, ahk_id %guiHwnd%

    if (refW <= 0 || refH <= 0 || guiW <= 0 || guiH <= 0)
        return

    refCenterX := refX + (refW // 2)
    refCenterY := refY + (refH // 2)

    SysGet, monitorCount, MonitorCount
    monitorFound := false

    Loop, %monitorCount%
    {
        monitorIndex := A_Index
        SysGet, MonitorWorkArea, MonitorWorkArea, %monitorIndex%

        if (refCenterX >= MonitorWorkAreaLeft && refCenterX < MonitorWorkAreaRight
            && refCenterY >= MonitorWorkAreaTop && refCenterY < MonitorWorkAreaBottom)
        {
            monitorFound := true
            break
        }
    }

    if (!monitorFound)
        SysGet, MonitorWorkArea, MonitorWorkArea, 1

    gap := 10
    guiX := refX + refW + gap

    if (guiX + guiW > MonitorWorkAreaRight)
        guiX := refX - guiW - gap

    if (guiX < MonitorWorkAreaLeft)
        guiX := MonitorWorkAreaLeft
    if (guiX + guiW > MonitorWorkAreaRight)
        guiX := MonitorWorkAreaRight - guiW

    guiY := refY
    if (guiY + guiH > MonitorWorkAreaBottom)
        guiY := MonitorWorkAreaBottom - guiH
    if (guiY < MonitorWorkAreaTop)
        guiY := MonitorWorkAreaTop

    WinMove, ahk_id %guiHwnd%,, %guiX%, %guiY%
}


; ============================================================
; OPEN BUTTON SETTINGS
; ============================================================

OpenButtonSettings(buttonIndex)
{
    global BSAdvNavBtn
    global BSGroupBypass
    global buttonTexts
    global buttonAlternateTexts
    global buttonHotkeys
    global buttonDisplayNames
    global buttonHasCustomNames
    global buttonInDropdown
    global buttonGroupNumbers
    global buttonGroupParents
    global buttonGroupBypass
    global lineArray
    global buttonSettingsEditingIndex
    global buttonNavSteps
    global buttonNavDelays
    global bsNavSteps
    global bsNavDelay
    global mainGuiHwnd

    buttonSettingsEditingIndex := buttonIndex

    ; close an advanced navigation editor left open from a previous settings window
    AdvNavCleanup()

    ; Working copies of this button's advanced navigation settings.
    bsNavSteps := []
    bsNavDelay := (buttonIndex > 0 && buttonNavDelays[buttonIndex] != "") ? buttonNavDelays[buttonIndex] : 150

    if (buttonIndex > 0 && IsObject(buttonNavSteps[buttonIndex]))
    {
        Loop, % buttonNavSteps[buttonIndex].Length()
            bsNavSteps.Push(buttonNavSteps[buttonIndex][A_Index])
    }

    Gui, ButtonSettings:Destroy

    Gui, ButtonSettings:New, +Owner +AlwaysOnTop, Button Settings

    Gui, ButtonSettings:Margin, 15, 15


    ; --------------------------------------------------------
    ; SEND COMMAND
    ; --------------------------------------------------------

    Gui, ButtonSettings:Add, Text, x15 y15 w130, Send command:

    navButtonLabel := "Advanced navigation"

    if (bsNavSteps.Length() > 0)
        navButtonLabel .= " (" . bsNavSteps.Length() . ")"

    Gui, ButtonSettings:Add, Button, x150 y9 w145 h26 vBSAdvNavBtn gOpenAdvancedNavigation, %navButtonLabel%

    baseText := ""

    if (buttonIndex > 0)
        baseText := buttonTexts[buttonIndex]

    Gui, ButtonSettings:Add, Edit, x15 y38 w280 h23 vBSBaseText, %baseText%


    ; --------------------------------------------------------
    ; BUTTON NAME
    ; --------------------------------------------------------

    Gui, ButtonSettings:Add, Text, x15 y76 w280, Button name:

    baseName := ""

    if (buttonIndex > 0 && buttonHasCustomNames[buttonIndex])
        baseName := buttonDisplayNames[buttonIndex]

    Gui, ButtonSettings:Add, Edit, x15 y99 w280 h23 vBSButtonName gButtonNameChanged, %baseName%


    ; --------------------------------------------------------
    ; QUICKSELECT LIST
    ; --------------------------------------------------------

    Gui, ButtonSettings:Add, Checkbox, x15 y128 w280 vBSQuickSelect, Add to QuickSelect List

    ; QuickSelect requires a custom button name. Keep the option disabled
    ; until the Button name field contains text.
    if (Trim(baseName) = "")
    {
        GuiControl, ButtonSettings:, BSQuickSelect, 0
        GuiControl, ButtonSettings:Disable, BSQuickSelect
    }
    else
    {
        GuiControl, ButtonSettings:Enable, BSQuickSelect
        if (buttonIndex > 0 && buttonInDropdown[buttonIndex])
            GuiControl, ButtonSettings:, BSQuickSelect, 1
        else
            GuiControl, ButtonSettings:, BSQuickSelect, 0
    }


    ; --------------------------------------------------------
    ; ALTERNATE SEND
    ; --------------------------------------------------------

    Gui, ButtonSettings:Add, Text, x15 y163 w280, Alternate send (Toggle Mode):

    alternateText := ""

    if (buttonIndex > 0)
        alternateText := buttonAlternateTexts[buttonIndex]

    Gui, ButtonSettings:Add, Edit, x15 y186 w280 h23 vBSAlternateText, %alternateText%


    ; --------------------------------------------------------
    ; BUTTON GROUPING
    ; --------------------------------------------------------

    Gui, ButtonSettings:Add, Text, x15 y224 w280, Button grouping:

    maxGroup := 0
    for idx, grp in buttonGroupNumbers
    {
        if (grp > maxGroup)
            maxGroup := grp
    }
    maxGroup++

    ; The first option explicitly means the button is not grouped.
    groupOptions := "Default - No group"
    Loop % maxGroup
    {
        groupOptions .= "|Group " . A_Index
    }

    Gui, ButtonSettings:Add, DropDownList, x15 y247 w280 vBSGroup, %groupOptions%

    if (buttonIndex > 0 && buttonGroupNumbers[buttonIndex])
        GuiControl, ButtonSettings:ChooseString, BSGroup, % "Group " . buttonGroupNumbers[buttonIndex]
    else
        GuiControl, ButtonSettings:ChooseString, BSGroup, Default - No group

    isGroupedChild := (buttonIndex > 0 && buttonGroupNumbers[buttonIndex] && !buttonGroupParents[buttonIndex])
    BSGroupBypass := 0
    if (isGroupedChild)
    {
        groupBypassChecked := buttonGroupBypass[buttonIndex] ? 1 : 0
        Gui, ButtonSettings:Add, Checkbox, x15 y273 w280 vBSGroupBypass, Bypass group action
        GuiControl, ButtonSettings:, BSGroupBypass, %groupBypassChecked%
    }


    ; --------------------------------------------------------
    ; INDIVIDUAL HOTKEY
    ; --------------------------------------------------------

    Gui, ButtonSettings:Add, Text, x15 y303 w280, Hotkey:

    buttonHotkey := ""

    if (buttonIndex > 0)
        buttonHotkey := buttonHotkeys[buttonIndex]

    Gui, ButtonSettings:Add, Hotkey, x15 y326 w280 vBSHotkey, %buttonHotkey%


    ; --------------------------------------------------------
    ; SAVE / CANCEL / DELETE
    ; --------------------------------------------------------

    Gui, ButtonSettings:Add, Button, x15 y370 w75 h30 gSaveButtonSettings, Save

    Gui, ButtonSettings:Add, Button, x100 y370 w75 h30 gCloseButtonSettings, Cancel

    if (buttonIndex > 0)
        Gui, ButtonSettings:Add, Button, x185 y370 w75 h30 gDeleteButton, Delete

    Gui, ButtonSettings:Add, Text, x15 y408 w280 h32, Tip: You can rearrange the buttons while this menu is open. Click and drag them. When finished, click save.

    ; Place Button Settings beside the main Multi-tool window, on the
    ; same monitor. Prefer the right side, then use the left if needed.
    WinGetPos, mainX, mainY, mainW, mainH, ahk_id %mainGuiHwnd%

    settingsW := 310
    settingsH := 448
    settingsGap := 10

    mainCenterX := mainX + (mainW // 2)
    mainCenterY := mainY + (mainH // 2)

    SysGet, monitorCount, MonitorCount
    monitorFound := false

    Loop, %monitorCount%
    {
        monitorIndex := A_Index
        SysGet, MonitorWorkArea, MonitorWorkArea, %monitorIndex%

        if (mainCenterX >= MonitorWorkAreaLeft && mainCenterX < MonitorWorkAreaRight
            && mainCenterY >= MonitorWorkAreaTop && mainCenterY < MonitorWorkAreaBottom)
        {
            monitorFound := true
            break
        }
    }

    if (!monitorFound)
        SysGet, MonitorWorkArea, MonitorWorkArea, 1

    settingsX := mainX + mainW + settingsGap
    if (settingsX + settingsW > MonitorWorkAreaRight)
        settingsX := mainX - settingsW - settingsGap

    ; Keep the editor fully on the same monitor even if neither side has
    ; enough room for the full preferred gap.
    if (settingsX < MonitorWorkAreaLeft)
        settingsX := MonitorWorkAreaLeft
    if (settingsX + settingsW > MonitorWorkAreaRight)
        settingsX := MonitorWorkAreaRight - settingsW

    settingsY := mainY
    if (settingsY + settingsH > MonitorWorkAreaBottom)
        settingsY := MonitorWorkAreaBottom - settingsH
    if (settingsY < MonitorWorkAreaTop)
        settingsY := MonitorWorkAreaTop

    Gui, ButtonSettings:Show, % "x" settingsX " y" settingsY " w" settingsW " h" settingsH
}


; ============================================================
; BUTTON NAME CHANGED
; ============================================================

ButtonNameChanged:
    Gui, ButtonSettings:Submit, NoHide

    if (Trim(BSButtonName) = "")
    {
        GuiControl, ButtonSettings:, BSQuickSelect, 0
        GuiControl, ButtonSettings:Disable, BSQuickSelect
    }
    else
    {
        GuiControl, ButtonSettings:Enable, BSQuickSelect
    }
return


; ============================================================
; SAVE BUTTON SETTINGS
; ============================================================

SaveButtonSettings:

    Gui, ButtonSettings:Submit, NoHide

    buttonIndex := buttonSettingsEditingIndex

    BSBaseText := Trim(BSBaseText)

    BSButtonName := Trim(BSButtonName)

    ; A button without a custom name cannot be added to QuickSelect.
    if (BSButtonName = "")
        BSQuickSelect := 0

    BSAlternateText := Trim(BSAlternateText)

    BSHotkey := Trim(BSHotkey)
    if (bsNavDelay = "" || bsNavDelay < 0 || bsNavDelay > 60000)
        bsNavDelay := 150
    newGroup := 0
    if RegExMatch(BSGroup, "i)^Group\s+(\d+)$", groupMatch)
        newGroup := groupMatch1 + 0
    ; Read the checkbox directly from this dialog instead of relying on a
    ; possibly stale global GUI variable from a previously opened editor.
    newGroupBypass := 0
    if (buttonIndex > 0 && buttonGroupNumbers[buttonIndex] && !buttonGroupParents[buttonIndex])
    {
        GuiControlGet, groupBypassValue, ButtonSettings:, BSGroupBypass
        newGroupBypass := (groupBypassValue = 1) ? 1 : 0
    }


    ; --------------------------------------------------------
    ; EXISTING BUTTON:
    ; ALL FIELDS BLANK = DELETE
    ; --------------------------------------------------------

    if (buttonIndex > 0)
    {
        if (BSBaseText = "" && BSButtonName = "" && BSAlternateText = "" && BSHotkey = "" && bsNavSteps.Length() = 0)
        {
            oldGroup := buttonGroupNumbers[buttonIndex]
            if (oldGroup && buttonGroupParents[buttonIndex])
            {
                Loop % lineArray.MaxIndex()
                {
                    idx := A_Index
                    if (idx != buttonIndex && buttonGroupNumbers[idx] = oldGroup)
                    {
                        buttonGroupParents[idx] := 1
                        buttonGroupBypass[idx] := 0
                        SaveButtonSettingsToFile(idx)
                        break
                    }
                }
            }
            RemoveButtonFromFile(buttonIndex)

            ApplyButtonOrderToFile(buttonIndex)

            Gui, ButtonSettings:Destroy

            ReloadMainMenu()

            return
        }
    }


    ; --------------------------------------------------------
    ; SEND COMMAND REQUIRED
    ; --------------------------------------------------------

    ; A button may have no send command only if it has advanced navigation and a name.
    if (BSBaseText = "" && (bsNavSteps.Length() = 0 || BSButtonName = ""))
    {
        if (bsNavSteps.Length() > 0)
            MsgBox, 48, Button Settings, A button with only advanced navigation needs a button name.
        else
            MsgBox, 48, Button Settings, Send command cannot be blank.
        return
    }


    ; --------------------------------------------------------
    ; CHECK DUPLICATE INDIVIDUAL HOTKEY
    ; --------------------------------------------------------

    if (BSHotkey != "")
    {
        Loop % buttonHotkeys.MaxIndex()
        {
            otherIndex := A_Index

            if (otherIndex = buttonIndex)
                continue

            if (buttonHotkeys[otherIndex] = BSHotkey)
            {
                MsgBox, 48, Button Settings, That hotkey is already assigned to another button.
                return
            }
        }
    }


    ; --------------------------------------------------------
    ; ADD NEW BUTTON
    ; --------------------------------------------------------

    if (buttonIndex = 0)
    {
        AddNewButtonToFile(BSBaseText, BSButtonName, BSQuickSelect, BSAlternateText, BSHotkey, newGroup, bsNavSteps, bsNavDelay, newGroupBypass)

        ApplyButtonOrderToFile(0)

        Gui, ButtonSettings:Destroy

        ReloadMainMenu()

        return
    }


    ; --------------------------------------------------------
    ; UPDATE EXISTING BUTTON
    ; --------------------------------------------------------

    buttonTexts[buttonIndex] := BSBaseText

    buttonAlternateTexts[buttonIndex] := BSAlternateText

    buttonHotkeys[buttonIndex] := BSHotkey
    buttonNavDelays[buttonIndex] := bsNavDelay

    buttonNavSteps[buttonIndex] := []

    Loop, % bsNavSteps.Length()
        buttonNavSteps[buttonIndex].Push(bsNavSteps[A_Index])


    ; --------------------------------------------------------
    ; BUTTON NAME / QUICKSELECT LIST
    ; --------------------------------------------------------

    if (BSButtonName = "")
    {
        buttonHasCustomNames[buttonIndex] := 0

        if (BSQuickSelect)
            buttonInDropdown[buttonIndex] := 1
        else
            buttonInDropdown[buttonIndex] := 0

        buttonDisplayNames[buttonIndex] := BSBaseText

        speechTexts[buttonIndex] := GetDefaultSpeechText(BSBaseText)
    }
    else
    {
        buttonHasCustomNames[buttonIndex] := 1

        if (BSQuickSelect)
            buttonInDropdown[buttonIndex] := 1
        else
            buttonInDropdown[buttonIndex] := 0

        buttonDisplayNames[buttonIndex] := BSButtonName

        speechTexts[buttonIndex] := BSButtonName
    }


    ; --------------------------------------------------------
    ; UPDATE GROUP ASSIGNMENT
    ; --------------------------------------------------------

    oldGroup := buttonGroupNumbers[buttonIndex]
    oldWasParent := buttonGroupParents[buttonIndex]
    newIsParent := 0
    parentUngroupedChildren := 0

    if (newGroup)
    {
        existingParent := 0
        Loop % lineArray.MaxIndex()
        {
            idx := A_Index
            if (idx = buttonIndex)
                continue
            if (buttonGroupNumbers[idx] = newGroup && buttonGroupParents[idx])
            {
                existingParent := idx
                break
            }
        }

        if (oldGroup = newGroup && oldWasParent)
            newIsParent := 1
        else if (!existingParent)
            newIsParent := 1
    }

    ; If a group parent is changed to "Default - No group", remove the
    ; group assignment from every child as well.  A group cannot remain
    ; as an orphaned collection of child buttons without its parent.
    if (oldGroup && oldWasParent && newGroup = 0)
    {
        Loop % lineArray.MaxIndex()
        {
            idx := A_Index
            if (idx != buttonIndex && buttonGroupNumbers[idx] = oldGroup)
            {
                buttonGroupNumbers[idx] := 0
                buttonGroupParents[idx] := 0
                buttonGroupBypass[idx] := 0
                SaveButtonSettingsToFile(idx)
            }
        }
        parentUngroupedChildren := 1
    }

    buttonGroupNumbers[buttonIndex] := newGroup
    buttonGroupParents[buttonIndex] := newIsParent
    buttonGroupBypass[buttonIndex] := (newGroup && !newIsParent) ? newGroupBypass : 0

    ; If this button was the parent of its old group and moved to a
    ; different group, promote the first remaining child so the old group
    ; still has a parent.
    if (oldGroup && oldWasParent && oldGroup != newGroup && newGroup != 0)
    {
        Loop % lineArray.MaxIndex()
        {
            idx := A_Index
            if (idx != buttonIndex && buttonGroupNumbers[idx] = oldGroup)
            {
                buttonGroupParents[idx] := 1
                buttonGroupBypass[idx] := 0
                break
            }
        }
    }

    ; Reset toggle state
    buttonToggleStates[buttonIndex] := 0


    ; --------------------------------------------------------
    ; UPDATE VISIBLE BUTTON
    ; --------------------------------------------------------

    buttonName := "MyButton" buttonIndex

    updatedButtonLabel := buttonDisplayNames[buttonIndex]
    if (buttonHotkeys[buttonIndex] != "")
        updatedButtonLabel .= " | " . FormatHotkeyForDisplay(buttonHotkeys[buttonIndex])
    GuiControl, 1:, %buttonName%, %updatedButtonLabel%


    ; --------------------------------------------------------
    ; SAVE TO FILE
    ; --------------------------------------------------------

    SaveButtonSettingsToFile(buttonIndex)

    if (oldGroup != newGroup || oldWasParent != newIsParent)
    {
        ; Save any promoted parent as well, then rebuild the main menu.
        if (oldGroup && oldWasParent && oldGroup != newGroup && newGroup != 0)
        {
            Loop % lineArray.MaxIndex()
            {
                idx := A_Index
                if (idx != buttonIndex && buttonGroupNumbers[idx] = oldGroup && buttonGroupParents[idx])
                    SaveButtonSettingsToFile(idx)
            }
        }
        ApplyButtonOrderToFile(0)
        Gui, ButtonSettings:Destroy
        ReloadMainMenu()
        return
    }


    ; --------------------------------------------------------
    ; APPLY BUTTONS DRAGGED INTO A NEW ORDER
    ; --------------------------------------------------------

    if (ApplyButtonOrderToFile(0))
    {
        Gui, ButtonSettings:Destroy
        ReloadMainMenu()
        return
    }


    ; --------------------------------------------------------
    ; UPDATE DROPDOWN
    ; --------------------------------------------------------

    RebuildDropdown(buttonIndex)


    ; --------------------------------------------------------
    ; UPDATE INDIVIDUAL HOTKEYS
    ; --------------------------------------------------------

    SetupButtonHotkeys()


    Gui, ButtonSettings:Destroy

return


; ============================================================
; CLOSE BUTTON SETTINGS
; ============================================================

CloseButtonSettings:

    BtnOrderRevert()

    Gui, ButtonSettings:Destroy

return


; ============================================================
; DELETE BUTTON
; ============================================================

DeleteButton:

    buttonIndex := buttonSettingsEditingIndex

    if (buttonIndex <= 0)
        return

    oldGroup := buttonGroupNumbers[buttonIndex]
    wasParent := buttonGroupParents[buttonIndex]
    if (oldGroup && wasParent)
    {
        Loop % lineArray.MaxIndex()
        {
            idx := A_Index
            if (idx != buttonIndex && buttonGroupNumbers[idx] = oldGroup)
            {
                buttonGroupParents[idx] := 1
                buttonGroupBypass[idx] := 0
                SaveButtonSettingsToFile(idx)
                break
            }
        }
    }

    RemoveButtonFromFile(buttonIndex)

    ApplyButtonOrderToFile(buttonIndex)

    Gui, ButtonSettings:Destroy

    ReloadMainMenu()

return


; ============================================================
; SAVE EXISTING BUTTON TO BUTTONS.TXT
; ============================================================

SaveButtonSettingsToFile(buttonIndex)
{
    global textFilePath
    global lineArray
    global buttonTexts
    global buttonDisplayNames
    global buttonHasCustomNames
    global buttonInDropdown
    global buttonAlternateTexts
    global buttonHotkeys
    global buttonGroupNumbers
    global buttonGroupParents
    global buttonGroupBypass
    global buttonNavSteps
    global buttonNavDelays

    newLine := buttonTexts[buttonIndex]


    ; The pipe convention stores QuickSelect membership even when the
    ; custom name is blank. A blank name falls back to the command as display text.
    if (buttonInDropdown[buttonIndex])
        newLine .= "||" (buttonHasCustomNames[buttonIndex] ? buttonDisplayNames[buttonIndex] : "")
    else
        newLine .= "|" (buttonHasCustomNames[buttonIndex] ? buttonDisplayNames[buttonIndex] : "")


    ; Alternate command
    if (buttonAlternateTexts[buttonIndex] != "")
        newLine .= " [alternate=" buttonAlternateTexts[buttonIndex] "]"


    ; Individual hotkey
    if (buttonHotkeys[buttonIndex] != "")
        newLine .= " [hotkey=" buttonHotkeys[buttonIndex] "]"

    ; Advanced navigation steps
    newLine .= BuildNavTag(buttonNavSteps[buttonIndex])
    newLine .= " [navdelay=" . buttonNavDelays[buttonIndex] . "]"

    ; Group membership metadata
    if (buttonGroupNumbers[buttonIndex])
    {
        if (buttonGroupParents[buttonIndex])
            newLine .= " [group=" buttonGroupNumbers[buttonIndex] ",parent]"
        else
        {
            newLine .= " [group=" buttonGroupNumbers[buttonIndex] "]"
            if (buttonGroupBypass[buttonIndex])
                newLine .= " [groupbypass]"
        }
    }

    lineArray[buttonIndex] := newLine

    WriteLineArrayToFile()
}

; ============================================================
; ADD NEW BUTTON TO BUTTONS.TXT
; ============================================================

AddNewButtonToFile(sendCommand, buttonName, quickSelect, alternateText, hotkeyText, groupNumber := 0, navSteps := "", baseDelay := 150, groupBypass := 0)
{
    global lineArray
    global sendSelectedHotkey
    global centerMenuHotkey
    global navigateUpHotkey
    global navigateDownHotkey
    global targetWindow
    global sendTilde
    global consoleKey
    global scrollWheelNavigation
    global commandInput
    global closeConsoleWithEsc
    global textFilePath
    global buttonGroupNumbers
    global buttonGroupParents

    ; Reload the latest file contents so recently saved settings are not lost.
    FileRead, currentContent, %textFilePath%
    if (ErrorLevel = 0)
        lineArray := StrSplit(currentContent, "`n")

    newLine := sendCommand


    ; Always write the original pipe-based QuickSelect marker.
    ; The name portion may be empty; the parser then displays the command itself.
    if (quickSelect)
        newLine .= "||" buttonName
    else
        newLine .= "|" buttonName


    ; Add alternate command
    if (alternateText != "")
        newLine .= " [alternate=" alternateText "]"


    ; Add individual hotkey
    if (hotkeyText != "")
        newLine .= " [hotkey=" hotkeyText "]"

    ; Add advanced navigation steps
    newLine .= BuildNavTag(navSteps)
    newLine .= " [navdelay=" . baseDelay . "]"

    ; Add group metadata. The first button in a group becomes its parent.
    if (groupNumber)
    {
        hasParent := 0
        for idx, grp in buttonGroupNumbers
        {
            if (grp = groupNumber && buttonGroupParents[idx])
            {
                hasParent := 1
                break
            }
        }

        if (hasParent)
        {
            newLine .= " [group=" groupNumber "]"
            if (groupBypass)
                newLine .= " [groupbypass]"
        }
        else
            newLine .= " [group=" groupNumber ",parent]"
    }


    ; Look for the hotkey settings section.
    insertIndex := 0

    Loop % lineArray.MaxIndex()
    {
        testLine := Trim(RTrim(lineArray[A_Index], "`r"))

        StringLower, lowerTestLine, testLine

        if (lowerTestLine = "[hotkey settings]")
        {
            insertIndex := A_Index
            break
        }
    }


    ; If [hotkey settings] exists, insert before it.
    if (insertIndex > 0)
    {
        lineArray.InsertAt(insertIndex, newLine)
    }
    else
    {
        ; No hotkey settings section exists.
        ; Add the new button first, then create the
        ; hotkey settings section using the CURRENT settings.

        if (lineArray.MaxIndex() = 1 && Trim(lineArray[1]) = "")
            lineArray[1] := newLine
        else
            lineArray.Push(newLine)

        lineArray.Push("")
        lineArray.Push("[hotkey settings]")
        lineArray.Push("SendSelected=" sendSelectedHotkey)
        lineArray.Push("CenterMenu=" centerMenuHotkey)
        lineArray.Push("NavigateUp=" navigateUpHotkey)
        lineArray.Push("NavigateDown=" navigateDownHotkey)
        lineArray.Push("TargetWindow=" targetWindow)
        lineArray.Push("SendTilde=" sendTilde)
        lineArray.Push("CommandInput=" commandInput)
        lineArray.Push("CloseConsoleWithEsc=" closeConsoleWithEsc)
        lineArray.Push("ScrollWheel=" scrollWheelNavigation)
        lineArray.Push("DisableVoiceover=" disableQuickSelectVoiceover)
    }


    WriteLineArrayToFile()
}

; ============================================================
; REMOVE BUTTON FROM BUTTONS.TXT
; ============================================================

RemoveButtonFromFile(buttonIndex)
{
    global lineArray

    if (buttonIndex <= 0)
        return

    if (buttonIndex > lineArray.MaxIndex())
        return

    lineArray.RemoveAt(buttonIndex)

    WriteLineArrayToFile()
}


; ============================================================
; WRITE LINE ARRAY TO BUTTONS.TXT
; ============================================================

WriteLineArrayToFile()
{
    global textFilePath
    global lineArray

    output := ""

    Loop % lineArray.MaxIndex()
    {
        if (A_Index > 1)
            output .= "`r`n"

        output .= RTrim(lineArray[A_Index], "`r")
    }

    FileDelete, %textFilePath%

    FileAppend, %output%, %textFilePath%
}


; ============================================================
; DEFAULT SPEECH TEXT
; ============================================================

GetDefaultSpeechText(buttonText)
{
    lastUnderscore := InStr(buttonText, "_", false, 0)

    if (lastUnderscore)
        return Trim(SubStr(buttonText, lastUnderscore + 1))

    return Trim(buttonText)
}


; ============================================================
; REBUILD DROPDOWN
; ============================================================

RebuildDropdown(selectedButtonIndex := 0)
{
    global buttonDisplayNames
    global buttonInDropdown
    global buttonGroupNumbers
    global buttonGroupParents
    global quickSelectIndexes
    global quickSelectCount
    global dropdownItems
    global quickSelectPosition

    dropdownItems := ""

    quickSelectCount := 0

    selectedPosition := 0


    for index, displayName in buttonDisplayNames
    {
        if (!buttonInDropdown[index])
            continue

        quickSelectCount++

        quickSelectIndexes[quickSelectCount] := index

        if (index = selectedButtonIndex)
            selectedPosition := quickSelectCount

        if (dropdownItems != "")
            dropdownItems .= "|"

        dropdownItems .= displayName
    }


    if (quickSelectCount > 0)
    {
        GuiControl, 1:, QuickSelect, % "|" . dropdownItems


        if (selectedPosition > 0)
        {
            quickSelectPosition := selectedPosition
        }
        else
        {
            if (quickSelectPosition > quickSelectCount)
                quickSelectPosition := quickSelectCount

            if (quickSelectPosition < 1)
                quickSelectPosition := 1
        }


        GuiControl, 1:Choose, QuickSelect, %quickSelectPosition%
    }
    else
    {
        quickSelectPosition := 1

        GuiControl, 1:, QuickSelect, |
    }
}


; ============================================================
; HELP MENU
; ============================================================

OpenHelpMenu:
    if (WinExist("Multi-tool Help"))
    {
        WinActivate, Multi-tool Help
        return
    }

    Gui, Help:New, +Owner +AlwaysOnTop +ToolWindow, Multi-tool Help
    Gui, Help:Margin, 12, 12
    Gui, Help:Font, s10, Segoe UI
    Gui, Help:Add, Tab2, x12 y12 w876 h475 vHelpTabs, Getting Started|Macro Buttons|Button Grouping|QuickSelect List|Advanced Navigation|Hotkeys|Troubleshooting

    Gui, Help:Tab, 1
    Gui, Help:Add, Text, x28 y52 w840 h400,
    (LTrim
    GETTING STARTED

    This tool runs saved macros and navigation sequences. You can launch a
    macro by clicking its button or assigning it a keyboard shortcut.

    New macro buttons are not in the QuickSelect List until you add them: give the
    button a name, then tick Add to QuickSelect List in its settings.
    The QuickSelect List is useful when you have more macros than you want to assign
    individual hotkeys to. You can browse the list and use one shared hotkey
    to run whichever item is currently selected. See the QuickSelect List tab.

    Settings lets you configure how the tool interacts with
    your target application on a global level. You can set the target window, choose the hotkey
    that runs the selected QuickSelect List item, and set a hotkey to open and center the
    main menu over the target window. You can also configure optional console
    opening/closing keys, including held keys which can run on top of your macro navigation.

    To get started, click the big + button at the bottom of the Multi-tool
    to create a new macro. Enter your command in the Send Command field if
    it is simply a string of text, or open Advanced Navigation if the macro
    requires multiple steps or actions. You can manually set each step, or use the record button, or both. 
    )

    Gui, Help:Tab, 2
    Gui, Help:Add, Text, x28 y52 w840 h400,
    (LTrim
    MACRO BUTTONS

    Each button represents a macro. Left click a button to run it, or right-click
    it to open its settings. You can assign a hotkey within that menu if you don't want to always have to click the button. You can also assign it to the QuickSelect List and use its hotkey (configurable in settings).

    Creating and editing
    • From the main menu, click + to create a new button.
    • Right-click an existing button to change its name, command, and other settings.

    Other button options
    • Alternate send (Toggle Mode) lets a button use an alternate command
      when clicked a second time. This can turn the button into a toggle rather than it sending the same command every time.
    • Advanced Navigation is for more complex sequences than a single
      command string. See the Advanced Navigation tab for details.

    Tip: Use clear, recognizable button names. Those names also make it
    easier to identify the right item when browsing QuickSelect List.
    )

    Gui, Help:Tab, 3
    Gui, Help:Add, Text, x28 y52 w840 h400,
    (LTrim
    BUTTON GROUPING

    Button grouping lets you activate multiple macros with a single press.
    It is useful for commands or cheats you often use together, such as
    God mode, super sprint, and super jump.

    Creating a group
    • Right-click the button you want to use as the parent button.
    • Find Button grouping in its settings and choose a group from the dropdown.
    • Click Save. This establishes the parent button for that group.
    • Right-click each button you want to add, choose the same group in
      Button grouping, and click Save. These become child buttons.

    Running a group
    • Left-click the parent button to run the parent and its child buttons.
    • Right-click the parent button to open its group menu. From there,
      you can run individual buttons in the group.
    • Child buttons marked Bypass group action remain visible in the group
      menu, but are skipped when the parent button runs the group.

    You can still run an individual child button from the group menu.
    )

    Gui, Help:Tab, 4
    Gui, Help:Add, Text, x28 y52 w840 h400,
    (LTrim
    QUICKSELECT LIST

    QuickSelect List lets you browse a list of macros and run the selected one
    with a single shared hotkey, so you don't need a separate hotkey for
    every macro.

    • New macro buttons are not included by default. Name a button, then tick
      Add to QuickSelect List in its settings.
    • Use the dropdown, Up/Down hotkeys, or (when enabled) the mouse wheel
      to change the selected item.
    • The tool speaks the selected item's name so you can identify it
      without looking at the menu.
    • Press Send Selected to run the highlighted macro.

    For example, scroll through your macros, listen for the one you want,
    then press your Send Selected hotkey. You can map these controls to a
    controller using your controller software.
    )

    Gui, Help:Tab, 5
    Gui, Help:Add, Text, x28 y52 w840 h400,
    (LTrim
    ADVANCED NAVIGATION

    Advanced Navigation is useful when a button needs to do more than send
    one simple string of text. It can run a sequence of navigation steps and recorded actions.

    • Open a button's settings and choose Advanced Navigation.
    • Each row is one step in the sequence. Use + to insert a step and - to
      remove one.
    • ⊙ (bullseye button) arms coordinate capture. Click the desired point
      on screen to insert its coordinates into that step.
    • 🔴 (big circle) arms navigation recording. Steps will be filled automatically upon saving, or 
	select cancel to scrap that recording. 
    • Press a key while a step field is active to enter that key.
    • Right-click inside a step field to open the preset-command list.
    • Example preset: slow 1000 applies a 1000 ms slow-navigation delay.
    • Base delay (ms) controls the delay between navigation steps.

    If the sequence spans multiple pages, use the page controls to move
    between pages. The Show All Coordinate Overlay Circles option is available
    when the sequence has circles spanning multiple pages. Normally, these only show up for a given page. 
    )

   

    Gui, Help:Tab, 6
    Gui, Help:Add, Text, x28 y52 w840 h400,
    (LTrim
    HOTKEYS & GLOBAL SETTINGS

    Open Global Settings/Hotkeys to configure global behavior and shortcuts.

    • Target window identifies the application that receives commands.
    • Send Selected runs the currently selected QuickSelect List item.
    • Navigation Up and Navigation Down move the selection up or down through
      the QuickSelect List items. They do not move the character or cursor
      inside the target application.
    • Individual macro buttons can also have their own hotkeys.
    • If a button hotkey conflicts with the Send Selected hotkey, Send Selected
      takes priority and the duplicate button hotkey is not registered.

    Some settings control which console key is sent before a command and which
    key closes the console afterward. Review the labels in Global Settings
    when changing these options.
    )

    Gui, Help:Tab, 7
    Gui, Help:Add, Text, x28 y52 w840 h400,
    (LTrim
    TROUBLESHOOTING

    A command does not work
    • Check the Send input method in settings. If it's set to paste, try simulated typing.
    • Confirm the target window in settings. Make sure it matches.
    • Check the step text and any delay values.
	
	Navigation skips a step or is inconsistent. 
    • Try increasing the base navigation delay or add a "slow 1000" in a separate step before the skipped step.

	The hotkey field keeps detecting the incorrect key.	
	• Try pressing the desired key repeatedly until it displays the correct one. 
	Sometimes it's a little finicky with certain keys like numpad keys. 

    Feel free to submit an issue on the github if an issue persists. 
    )

    Gui, Help:Tab
    Gui, Help:Add, Button, x768 y500 w120 h30 gCloseHelpMenu, Close
    Gui, Help:Show, w900 h545
return

CloseHelpMenu:
    Gui, Help:Destroy
return


; ============================================================
; OPEN HOTKEY SETTINGS
; ============================================================

OpenHotkeySettings:

    Gui, HotkeySettings:New, +Owner +AlwaysOnTop, Settings
    Gui, HotkeySettings:Margin, 15, 15

    ; Subtle outline grouping the general settings above QuickSelect List options.
    ; Create it first so the other controls render on top of it.
    Gui, HotkeySettings:Add, GroupBox, x10 y10 w270 h430 vHKGeneralOptionsGroup, Main settings

    ; --------------------------------------------------------
    ; TARGET / WINDOW BEHAVIOR
    ; --------------------------------------------------------

    Gui, HotkeySettings:Add, Text, x15 y35 w80 vHKTargetLabel, Target window:
    Gui, HotkeySettings:Add, Edit, x100 y32 w160 h23 vHKTarget, %targetWindow%

    Gui, HotkeySettings:Add, Text, x15 y68 w80 vHKCenterMenuLabel, Center menu:
    Gui, HotkeySettings:Add, Hotkey, x100 y65 w160 vHKCenterMenu, %centerMenuHotkey%

    ; --------------------------------------------------------
    ; CONSOLE AND COMMAND OPTIONS
    ; --------------------------------------------------------

    Gui, HotkeySettings:Add, Checkbox, x15 y140 w260 vHKSendTilde gToggleSendConsoleKey, Send console key before command

    Gui, HotkeySettings:Add, Text, x15 y164 w95 vHKConsoleKeyLabel, Console key:
    Gui, HotkeySettings:Add, Hotkey, x15 y187 w95 vHKConsoleKey, %consoleKey%
    Gui, HotkeySettings:Add, Text, x120 y164 w75 vHKConsoleDelayLabel, Delay (ms):
    Gui, HotkeySettings:Add, Edit, x120 y187 w75 h23 Number vHKConsoleKeyDelay, %consoleKeyDelay%

    Gui, HotkeySettings:Add, Checkbox, x15 y225 w190 vHKAdditionalSend gToggleAdditionalSend, Additional send
    Gui, HotkeySettings:Add, Text, x15 y248 w190 vHKAdditionalSendLabel, Additional command:
    Gui, HotkeySettings:Add, Edit, x15 y271 w125 h23 vHKAdditionalSendText, %additionalSendText%
    Gui, HotkeySettings:Add, Checkbox, x148 y274 w100 vHKHoldAdditionalKeys, Hold keys

    Gui, HotkeySettings:Add, Checkbox, x15 y310 w240 vHKCloseConsole gToggleCloseConsoleKey, Close console after send
    Gui, HotkeySettings:Add, Text, x15 y333 w250 vHKCloseConsoleKeyLabel, Key to close console (Esc by default):
    Gui, HotkeySettings:Add, Hotkey, x15 y356 w190 vHKCloseConsoleKey, %closeConsoleKey%

    Gui, HotkeySettings:Add, Text, x15 y395 w190 vHKInputModeLabel, Send input method:
    Gui, HotkeySettings:Add, DropDownList, x15 y418 w190 vHKInputMode, Paste|Simulated typing

    if (commandInput = "Manual typing")
        GuiControl, HotkeySettings:ChooseString, HKInputMode, Simulated typing
    else
        GuiControl, HotkeySettings:ChooseString, HKInputMode, Paste

    ; Initialize optional checkboxes.
    GuiControl, HotkeySettings:, HKSendTilde, %sendTilde%
    GuiControl, HotkeySettings:, HKAdditionalSend, %additionalSendEnabled%
    GuiControl, HotkeySettings:, HKHoldAdditionalKeys, %holdAdditionalKeys%
    GuiControl, HotkeySettings:, HKCloseConsole, %closeConsoleWithEsc%

    ; Hide optional fields unless their feature is enabled.
    if (!sendTilde)
    {
        GuiControl, HotkeySettings:Hide, HKConsoleKey
        GuiControl, HotkeySettings:Hide, HKConsoleKeyLabel
        GuiControl, HotkeySettings:Hide, HKConsoleDelayLabel
        GuiControl, HotkeySettings:Hide, HKConsoleKeyDelay
    }
    if (!additionalSendEnabled)
    {
        GuiControl, HotkeySettings:Hide, HKAdditionalSendLabel
        GuiControl, HotkeySettings:Hide, HKAdditionalSendText
        GuiControl, HotkeySettings:Hide, HKHoldAdditionalKeys
    }
    if (!closeConsoleWithEsc)
    {
        GuiControl, HotkeySettings:Hide, HKCloseConsoleKey
        GuiControl, HotkeySettings:Hide, HKCloseConsoleKeyLabel
    }

    ; --------------------------------------------------------
    ; QUICKSELECT LIST OPTIONS
    ; --------------------------------------------------------

    Gui, HotkeySettings:Add, GroupBox, x10 y460 w270 h185 vHKQuickOptionsGroup, QuickSelect List options

    Gui, HotkeySettings:Add, Text, x20 y488 w105 vHKSendLabel, Send selected item:
    Gui, HotkeySettings:Add, Hotkey, x130 y483 w130 vHKSend, %sendSelectedHotkey%

    Gui, HotkeySettings:Add, Text, x20 y522 w100 vHKNavigateListLabel, Navigate list:
    Gui, HotkeySettings:Add, Text, x20 y548 w25 vHKUpLabel, Up:
    Gui, HotkeySettings:Add, Hotkey, x45 y545 w80 vHKUp, %navigateUpHotkey%
    Gui, HotkeySettings:Add, Text, x135 y548 w35 vHKDownLabel, Down:
    Gui, HotkeySettings:Add, Hotkey, x172 y545 w80 vHKDown, %navigateDownHotkey%

    Gui, HotkeySettings:Add, Checkbox, x20 y565 w300 vHKScrollWheel, Scroll wheel navigation
    Gui, HotkeySettings:Add, Checkbox, x20 y590 w300 vHKDisableVoiceover, Disable voiceover
    GuiControl, HotkeySettings:, HKDisableVoiceover, %disableQuickSelectVoiceover%

    ; --------------------------------------------------------
    ; SAVE / REVERT / CANCEL
    ; --------------------------------------------------------

    Gui, HotkeySettings:Add, Button, x15 y620 w75 h30 vHKSaveButton gSaveHotkeySettings, Save
    Gui, HotkeySettings:Add, Button, x95 y620 w75 h30 vHKRevertButton gRevertHotkeySettings, Revert
    Gui, HotkeySettings:Add, Button, x175 y620 w75 h30 vHKCancelButton gCloseHotkeySettings, Cancel

    Gosub, LayoutHotkeySettings

return

; ============================================================
; SETTINGS WINDOW LAYOUT
; Optional fields are shown/hidden in place. Keep the section
; positions stable so the QuickSelect List options remain at the bottom.
; ============================================================

LayoutHotkeySettings:
    GuiControlGet, sendKeyEnabled, HotkeySettings:, HKSendTilde
    GuiControlGet, additionalEnabled, HotkeySettings:, HKAdditionalSend
    GuiControlGet, closeKeyEnabled, HotkeySettings:, HKCloseConsole

    ; Keep the controls naturally left-aligned, but group them within
    ; an outline that is the same width as the QuickSelect List options section.
    y := 35

    ; Keep the label and its field on the same row.
    GuiControl, HotkeySettings:Move, HKTargetLabel, % "x15 y" y " w80"
    GuiControl, HotkeySettings:Move, HKTarget, % "x100 y" (y - 3) " w160"
    y += 33

    GuiControl, HotkeySettings:Move, HKCenterMenuLabel, % "x15 y" y " w80"
    GuiControl, HotkeySettings:Move, HKCenterMenu, % "x100 y" (y - 3) " w160"
    y += 42

    GuiControl, HotkeySettings:Move, HKSendTilde, % "x15 y" y " w260"
    y += 24
    if (sendKeyEnabled)
    {
        GuiControl, HotkeySettings:Move, HKConsoleKeyLabel, % "x15 y" y " w95"
        GuiControl, HotkeySettings:Move, HKConsoleDelayLabel, % "x120 y" y " w75"
        y += 23
        GuiControl, HotkeySettings:Move, HKConsoleKey, % "x15 y" y " w95"
        GuiControl, HotkeySettings:Move, HKConsoleKeyDelay, % "x120 y" y " w75"
        y += 38
    }

    GuiControl, HotkeySettings:Move, HKAdditionalSend, % "x15 y" y " w190"
    y += 24
    if (additionalEnabled)
    {
        GuiControl, HotkeySettings:Move, HKAdditionalSendLabel, % "x15 y" y " w190"
        y += 23
        GuiControl, HotkeySettings:Move, HKAdditionalSendText, % "x15 y" y " w125"
        GuiControl, HotkeySettings:Move, HKHoldAdditionalKeys, % "x148 y" (y + 3) " w100"
        y += 38
    }

    GuiControl, HotkeySettings:Move, HKCloseConsole, % "x15 y" y " w240"
    y += 24
    if (closeKeyEnabled)
    {
        GuiControl, HotkeySettings:Move, HKCloseConsoleKeyLabel, % "x15 y" y " w250"
        y += 23
        GuiControl, HotkeySettings:Move, HKCloseConsoleKey, % "x15 y" y " w190"
        y += 38
    }

    GuiControl, HotkeySettings:Move, HKInputModeLabel, % "x15 y" y " w190"
    y += 23
    GuiControl, HotkeySettings:Move, HKInputMode, % "x15 y" y " w190"
    y += 48

    quickY := y
    generalHeight := quickY - 20
    if (generalHeight < 100)
        generalHeight := 100
    GuiControl, HotkeySettings:Move, HKGeneralOptionsGroup, % "x10 y10 w270 h" generalHeight

    GuiControl, HotkeySettings:Move, HKQuickOptionsGroup, % "x10 y" quickY " w270 h185"
    GuiControl, HotkeySettings:Move, HKSendLabel, % "x20 y" (quickY + 35) " w105"
    GuiControl, HotkeySettings:Move, HKSend, % "x130 y" (quickY + 30) " w130"
    GuiControl, HotkeySettings:Move, HKNavigateListLabel, % "x20 y" (quickY + 62) " w100"
    GuiControl, HotkeySettings:Move, HKUpLabel, % "x20 y" (quickY + 88)
    GuiControl, HotkeySettings:Move, HKUp, % "x45 y" (quickY + 85) " w80"
    GuiControl, HotkeySettings:Move, HKDownLabel, % "x135 y" (quickY + 88) " w35"
    GuiControl, HotkeySettings:Move, HKDown, % "x172 y" (quickY + 85) " w80"
    GuiControl, HotkeySettings:Move, HKScrollWheel, % "x20 y" (quickY + 130) " w240"
    GuiControl, HotkeySettings:Move, HKDisableVoiceover, % "x20 y" (quickY + 155) " w240"

    buttonsY := quickY + 195
    GuiControl, HotkeySettings:Move, HKSaveButton, % "x15 y" buttonsY " w75 h30"
    GuiControl, HotkeySettings:Move, HKRevertButton, % "x95 y" buttonsY " w75 h30"
    GuiControl, HotkeySettings:Move, HKCancelButton, % "x175 y" buttonsY " w75 h30"

    windowHeight := buttonsY + 50
    Gui, HotkeySettings:Show, % "w295 h" windowHeight

    ; Position Settings beside the main Multi-tool window, on the same
    ; monitor, just like the Button Settings editor.
    Gui, HotkeySettings:+LastFound
    hotkeySettingsHwnd := WinExist()
    PositionGuiNextToMain(hotkeySettingsHwnd)
return

ToggleSendConsoleKey:
    Gui, HotkeySettings:Submit, NoHide
    if (HKSendTilde)
    {
        GuiControl, HotkeySettings:Show, HKConsoleKeyLabel
        GuiControl, HotkeySettings:Show, HKConsoleKey
        GuiControl, HotkeySettings:Show, HKConsoleDelayLabel
        GuiControl, HotkeySettings:Show, HKConsoleKeyDelay
    }
    else
    {
        GuiControl, HotkeySettings:Hide, HKConsoleKeyLabel
        GuiControl, HotkeySettings:Hide, HKConsoleKey
        GuiControl, HotkeySettings:Hide, HKConsoleDelayLabel
        GuiControl, HotkeySettings:Hide, HKConsoleKeyDelay
    }
    Gosub, LayoutHotkeySettings
return

ToggleAdditionalSend:
    Gui, HotkeySettings:Submit, NoHide
    if (HKAdditionalSend)
    {
        GuiControl, HotkeySettings:Show, HKAdditionalSendLabel
        GuiControl, HotkeySettings:Show, HKAdditionalSendText
        GuiControl, HotkeySettings:Show, HKHoldAdditionalKeys
    }
    else
    {
        GuiControl, HotkeySettings:Hide, HKAdditionalSendLabel
        GuiControl, HotkeySettings:Hide, HKAdditionalSendText
        GuiControl, HotkeySettings:Hide, HKHoldAdditionalKeys
    }
    Gosub, LayoutHotkeySettings
return

ToggleCloseConsoleKey:
    Gui, HotkeySettings:Submit, NoHide
    if (HKCloseConsole)
    {
        GuiControl, HotkeySettings:Show, HKCloseConsoleKeyLabel
        GuiControl, HotkeySettings:Show, HKCloseConsoleKey
    }
    else
    {
        GuiControl, HotkeySettings:Hide, HKCloseConsoleKeyLabel
        GuiControl, HotkeySettings:Hide, HKCloseConsoleKey
    }
    Gosub, LayoutHotkeySettings
return

; ============================================================
; REVERT HOTKEY SETTINGS
; ============================================================

RevertHotkeySettings:

    GuiControl, HotkeySettings:, HKSend, %defaultSendSelectedHotkey%

    GuiControl, HotkeySettings:, HKUp, %defaultNavigateUpHotkey%

    GuiControl, HotkeySettings:, HKDown, %defaultNavigateDownHotkey%

    GuiControl, HotkeySettings:, HKTarget, %defaultTargetWindow%

    GuiControl, HotkeySettings:, HKCenterMenu, %defaultCenterMenuHotkey%

    GuiControl, HotkeySettings:, HKConsoleKey, %defaultConsoleKey%
    GuiControl, HotkeySettings:, HKConsoleKeyDelay, %defaultConsoleKeyDelay%

    GuiControl, HotkeySettings:, HKCloseConsoleKey, %defaultCloseConsoleKey%

    GuiControl, HotkeySettings:, HKSendTilde, 0

    GuiControl, HotkeySettings:ChooseString, HKInputMode, %defaultCommandInput%

    GuiControl, HotkeySettings:, HKCloseConsole, 0
    GuiControl, HotkeySettings:, HKAdditionalSend, 0
    GuiControl, HotkeySettings:, HKAdditionalSendText,
    GuiControl, HotkeySettings:, HKHoldAdditionalKeys, 0
    GuiControl, HotkeySettings:Hide, HKAdditionalSendLabel
    GuiControl, HotkeySettings:Hide, HKAdditionalSendText
    GuiControl, HotkeySettings:Hide, HKHoldAdditionalKeys

    GuiControl, HotkeySettings:, HKScrollWheel, 0
    GuiControl, HotkeySettings:, HKDisableVoiceover, %defaultDisableQuickSelectVoiceover%

    GuiControl, HotkeySettings:Hide, HKConsoleKeyLabel
    GuiControl, HotkeySettings:Hide, HKConsoleKey
    GuiControl, HotkeySettings:Hide, HKConsoleDelayLabel
    GuiControl, HotkeySettings:Hide, HKConsoleKeyDelay
    GuiControl, HotkeySettings:Hide, HKCloseConsoleKeyLabel
    GuiControl, HotkeySettings:Hide, HKCloseConsoleKey
    Gosub, LayoutHotkeySettings

return


; ============================================================
; SAVE HOTKEY SETTINGS
; ============================================================

SaveHotkeySettings:

    Gui, HotkeySettings:Submit, NoHide


    ; Only require optional console keys when their corresponding features are enabled.
    if (HKSend = "" || HKCenterMenu = "" || HKUp = "" || HKDown = "")
    {
        MsgBox, 48, Hotkey Settings, All required hotkeys must be assigned.
        return
    }

    if (HKSendTilde && HKConsoleKey = "")
    {
        MsgBox, 48, Hotkey Settings, Please assign the console-opening key.
        return
    }
    if (HKSendTilde && (HKConsoleKeyDelay = "" || HKConsoleKeyDelay < 0 || HKConsoleKeyDelay > 60000))
    {
        MsgBox, 48, Hotkey Settings, Enter an extra delay from 0 to 60000 milliseconds.
        return
    }

    if (HKCloseConsole && HKCloseConsoleKey = "")
    {
        MsgBox, 48, Hotkey Settings, Please assign the console-closing key.
        return
    }


    if (HKAdditionalSend && Trim(HKAdditionalSendText) = "")
    {
        MsgBox, 48, Hotkey Settings, Enter an additional command or turn off Additional send.
        return
    }

    sendSelectedHotkey := HKSend

    centerMenuHotkey := HKCenterMenu
    consoleKey := HKConsoleKey
    consoleKeyDelay := HKConsoleKeyDelay + 0
    closeConsoleKey := HKCloseConsoleKey
    additionalSendEnabled := HKAdditionalSend ? 1 : 0
    additionalSendText := HKAdditionalSendText
    holdAdditionalKeys := HKHoldAdditionalKeys ? 1 : 0

    navigateUpHotkey := HKUp

    navigateDownHotkey := HKDown

    targetWindow := HKTarget


    if (HKSendTilde)
        sendTilde := 1
    else
        sendTilde := 0


    if (HKScrollWheel)
        scrollWheelNavigation := 1
    else
        scrollWheelNavigation := 0

    disableQuickSelectVoiceover := HKDisableVoiceover ? 1 : 0

    if (HKInputMode = "Simulated typing" || HKInputMode = "Manual typing")
        commandInput := "Manual typing"
    else
        commandInput := "Paste"


    if (HKCloseConsole)
        closeConsoleWithEsc := 1
    else
        closeConsoleWithEsc := 0


    SaveHotkeySettingsToFile()

    SetupHotkeys()

    Gui, HotkeySettings:Destroy

return


; ============================================================
; CLOSE HOTKEY SETTINGS
; ============================================================

CloseHotkeySettings:

    Gui, HotkeySettings:Destroy

return


; ============================================================
; SAVE GLOBAL SETTINGS
; ============================================================

SaveHotkeySettingsToFile()
{
    global consoleKeyDelay
    global textFilePath
    global sendSelectedHotkey
    global centerMenuHotkey
    global navigateUpHotkey
    global navigateDownHotkey
    global targetWindow
    global sendTilde
    global consoleKey
    global scrollWheelNavigation
    global disableQuickSelectVoiceover
    global commandInput
    global closeConsoleWithEsc
    global closeConsoleKey
    global additionalSendEnabled
    global additionalSendText
    global holdAdditionalKeys
    global savedMenuX
    global savedMenuY
    global lineArray

    FileRead, currentContent, %textFilePath%

    lines := StrSplit(currentContent, "`n")

    output := ""


    Loop % lines.MaxIndex()
    {
        line := RTrim(lines[A_Index], "`r")

        StringLower, lowerLine, line

        if (Trim(lowerLine) = "[hotkey settings]")
            break

        if (output != "")
            output .= "`r`n"

        output .= line
    }


    output := RTrim(output, "`r`n")


    if (output != "")
        output .= "`r`n`r`n"


    output .= "[hotkey settings]`r`n"

    output .= "SendSelected=" sendSelectedHotkey "`r`n"

    output .= "CenterMenu=" centerMenuHotkey "`r`n"

    output .= "NavigateUp=" navigateUpHotkey "`r`n"

    output .= "NavigateDown=" navigateDownHotkey "`r`n"

    output .= "TargetWindow=" targetWindow "`r`n"

    output .= "SendTilde=" sendTilde "`r`n"

    output .= "ConsoleKey=" consoleKey "`r`n"
    output .= "ConsoleKeyDelay=" consoleKeyDelay "`r`n"

    output .= "CommandInput=" commandInput "`r`n"

    output .= "CloseConsoleWithEsc=" closeConsoleWithEsc "`r`n"

    output .= "CloseConsoleKey=" closeConsoleKey "`r`n"
    output .= "AdditionalSendEnabled=" additionalSendEnabled "`r`n"
    output .= "AdditionalSendText=" additionalSendText "`r`n"
    output .= "HoldAdditionalKeys=" holdAdditionalKeys "`r`n"
    output .= "ScrollWheel=" scrollWheelNavigation "`r`n"
    output .= "DisableVoiceover=" disableQuickSelectVoiceover "`r`n"
    output .= "LastX=" savedMenuX "`r`n"
    output .= "LastY=" savedMenuY


    FileDelete, %textFilePath%

    FileAppend, %output%, %textFilePath%

    ; Keep the in-memory line array synchronized with the file.
    lineArray := StrSplit(output, "`n")
}


; ============================================================
; SET UP GLOBAL HOTKEYS
; ============================================================

SetupHotkeys()
{
    global sendSelectedHotkey
    global centerMenuHotkey
    global navigateUpHotkey
    global navigateDownHotkey
    global activeGlobalHotkeys

    Hotkey, IfWinExist, Multi-tool

    ; Disable the actual previously registered hotkeys, not the newly
    ; edited settings. Otherwise an old shortcut can remain active.
    for index, oldHotkey in activeGlobalHotkeys
    {
        if (oldHotkey != "")
            Hotkey, %oldHotkey%, Off
    }

    activeGlobalHotkeys := []

    sendHotkeyName := "~" . sendSelectedHotkey
    Hotkey, %sendHotkeyName%, SendSelectedHotkey, On
    activeGlobalHotkeys.Push(sendHotkeyName)

    Hotkey, %centerMenuHotkey%, CenterMenuHotkey, On
    activeGlobalHotkeys.Push(centerMenuHotkey)

    Hotkey, %navigateUpHotkey%, NavigateUpHotkey, On
    activeGlobalHotkeys.Push(navigateUpHotkey)

    Hotkey, %navigateDownHotkey%, NavigateDownHotkey, On
    activeGlobalHotkeys.Push(navigateDownHotkey)

    Hotkey, IfWinExist
}


; ============================================================
; SET UP INDIVIDUAL BUTTON HOTKEYS
; ============================================================

SetupButtonHotkeys()
{
    global buttonHotkeys
    global activeButtonHotkeys
    global buttonHotkeyMap
    global sendSelectedHotkey

    Hotkey, IfWinExist, Multi-tool


    ; Disable old individual hotkeys. These are intentionally registered
    ; WITHOUT the ~ pass-through modifier so the physical key is not also
    ; typed into the target application's console.
    for index, oldHotkey in activeButtonHotkeys
    {
        if (oldHotkey != "")
            Hotkey, %oldHotkey%, ButtonIndividualHotkey, Off
    }


    activeButtonHotkeys := []

    buttonHotkeyMap := {}


    ; Enable current hotkeys
    for index, newHotkey in buttonHotkeys
    {
        if (newHotkey = "")
            continue

        ; The global "send selected QuickSelect List item" hotkey takes priority.
        ; Do not also register the same key as an individual button hotkey.
        StringLower, normalizedButtonHotkey, newHotkey
        StringLower, normalizedSendSelectedHotkey, sendSelectedHotkey
        if (normalizedButtonHotkey = normalizedSendSelectedHotkey)
            continue

        ; Do not prefix with ~: that would pass the physical keystroke
        ; through to the game as well as running the assigned macro.
        hotkeyName := newHotkey

        buttonHotkeyMap[hotkeyName] := index

        Hotkey, %hotkeyName%, ButtonIndividualHotkey, On

        activeButtonHotkeys[index] := newHotkey
    }


    Hotkey, IfWinExist
}


; ============================================================
; INDIVIDUAL BUTTON HOTKEY
; ============================================================

ButtonIndividualHotkey:

    pressedHotkey := A_ThisHotkey

    if (buttonHotkeyMap.HasKey(pressedHotkey))
    {
        buttonIndex := buttonHotkeyMap[pressedHotkey]

        if (buttonGroupNumbers[buttonIndex] && buttonGroupParents[buttonIndex])
            RunButtonGroup(buttonIndex)
        else
            ExecuteItem(buttonIndex)
    }

return


; ============================================================
; TRACK LAST ACTIVE NON-MENU WINDOW (timer)
; Ignores every window owned by this script (main menu, settings,
; group menus, taskbar proxy, message boxes) plus the taskbar/desktop.
; ============================================================

TrackLastActiveWindow:

    trackHwnd := WinExist("A")

    if (!trackHwnd)
        return

    WinGet, trackPid, PID, ahk_id %trackHwnd%

    if (trackPid = DllCall("GetCurrentProcessId"))
        return

    WinGetClass, trackClass, ahk_id %trackHwnd%

    if (trackClass = "Shell_TrayWnd" || trackClass = "Shell_SecondaryTrayWnd" || trackClass = "Progman" || trackClass = "WorkerW")
        return

    lastActiveHwnd := trackHwnd

return


; ============================================================
; SEND SELECTED ITEM HOTKEY
; ============================================================

SendSelectedHotkey:

    Gosub, ExecuteSelectedItem

return


; ============================================================
; CENTER MAIN MENU ON ACTIVE WINDOW
; ============================================================

CenterMenuHotkey:

    CenterMainMenuOnActiveWindow()

return


; ============================================================
; CENTER MAIN MENU FUNCTION
; ============================================================

CenterMainMenuOnActiveWindow()
{
    global mainGuiHwnd
    global mainGuiWidth
    global mainGuiHeight

    ; The overlay uses +E0x08000000 (NOACTIVATE), so the game/window
    ; that was active underneath remains the active window when this
    ; hotkey fires.
    WinGet, activeHwnd, ID, A

    if (!activeHwnd)
        return

    ; Don't try to center on one of our own windows.
    if (activeHwnd = mainGuiHwnd)
        return

    WinGetClass, activeClass, ahk_id %activeHwnd%
    if (activeClass = "AutoHotkeyGUI")
    {
        ; If a settings window happens to be active, don't move the menu
        ; based on the settings window.
        return
    }

    WinGetPos, activeX, activeY, activeW, activeH, ahk_id %activeHwnd%

    if (activeW <= 0 || activeH <= 0)
        return

    menuX := activeX + Floor((activeW - mainGuiWidth) / 2)
    menuY := activeY + Floor((activeH - mainGuiHeight) / 2)

    ; Move/show the main menu without activating it, preserving the
    ; current overlay behavior so the game keeps keyboard focus.
    Gui, Show, NA x%menuX% y%menuY% w%mainGuiWidth% h%mainGuiHeight%, Multi-tool

    ; Put the mouse in the exact center of the main menu.
    mouseX := menuX + Floor(mainGuiWidth / 2)
    mouseY := menuY + Floor(mainGuiHeight / 2)

    DllCall("SetCursorPos", "Int", mouseX, "Int", mouseY)
}


; ============================================================
; NAVIGATE UP
; ============================================================

NavigateUpHotkey:

    ChangeQuickSelect(-1)

return


; ============================================================
; NAVIGATE DOWN
; ============================================================

NavigateDownHotkey:

    ChangeQuickSelect(1)

return


; ============================================================
; MOUSE WHEEL NAVIGATION
; ============================================================

#If (WinExist("Multi-tool") && scrollWheelNavigation && !advNavOpen)

WheelUp::

    ChangeQuickSelect(-1)

return


WheelDown::

    ChangeQuickSelect(1)

return

#If



; ============================================================
; HANDLE MAIN GUI SYSTEM COMMANDS
; ============================================================

HandleMainGuiMouseActivate(wParam, lParam, msg, hwnd)
{
    global mainGuiHwnd

    ; MA_NOACTIVATE = 3.  Prevent clicks on the overlay title bar,
    ; including the minimize button, from activating the overlay first.
    if (hwnd = mainGuiHwnd)
        return 3
}


HandleMainGuiSysCommand(wParam, lParam, msg, hwnd)
{
    global taskbarProxyActive
    global mainGuiHwnd

    ; SC_MINIMIZE = 0xF020.
    ; Catch the minimize command before Windows activates the overlay.
    ; This lets the overlay disappear without briefly taking focus from
    ; the fullscreen game.
    if ((wParam & 0xFFF0) = 0xF020)
    {
        if (hwnd = mainGuiHwnd)
        {
            Gui, Hide
            ShowTaskbarProxy()
            return 0
        }
    }
}


; ============================================================
; TASKBAR MINIMIZE / RESTORE
; ============================================================

taskbarProxyHwnd := 0
taskbarProxyActive := 0


; ============================================================
; MAIN GUI MINIMIZE
; ============================================================

GuiSize:

    ; A_EventInfo = 1 means the main GUI was minimized.
    if (A_EventInfo = 1)
    {
        ; Hide the special fullscreen overlay.
        Gui, Hide

        ; Create/show a completely normal Windows window and minimize it.
        ; This gives Windows a normal taskbar button.
        ShowTaskbarProxy()
    }

return


; ============================================================
; CREATE TASKBAR PROXY
; ============================================================

ShowTaskbarProxy()
{
    global taskbarProxyHwnd
    global taskbarProxyActive

    taskbarProxyActive := 1

    if (!taskbarProxyHwnd)
    {
        ; APPWINDOW gives the proxy its own taskbar button.
        ; NOACTIVATE prevents creating that button from stealing the
        ; fullscreen game's focus.
        Gui, TaskbarProxy:New, +HwndtaskbarProxyHwnd +E0x08040000, Multi-tool
        Gui, TaskbarProxy:Add, Text, x0 y0 w1 h1
    }

    ; Show the proxy already minimized and explicitly do not activate it.
    ; This avoids the brief activation that was interrupting fullscreen.
    Gui, TaskbarProxy:Show, NA Minimize x100 y100 w220 h100, Multi-tool

    ; Start watching for the user clicking the taskbar button.
    SetTimer, CheckTaskbarProxy, 100
}


; ============================================================
; CHECK FOR TASKBAR RESTORE
; ============================================================

CheckTaskbarProxy:

    if (!taskbarProxyActive)
    {
        SetTimer, CheckTaskbarProxy, Off
        return
    }

    if (!taskbarProxyHwnd || !WinExist("ahk_id " . taskbarProxyHwnd))
        return

    WinGet, proxyState, MinMax, ahk_id %taskbarProxyHwnd%

    ; -1 = minimized. 0 = restored.
    ; When the user clicks the taskbar button, Windows restores
    ; the proxy and this code brings the real overlay back.
    if (proxyState = 0)
    {
        SetTimer, CheckTaskbarProxy, Off

        taskbarProxyActive := 0

        WinHide, ahk_id %taskbarProxyHwnd%

        ; Restore the real overlay.
        Gui, Show, % "x" . savedMenuX . " y" . savedMenuY . " w" . mainGuiWidth . " h" . mainGuiHeight, Multi-tool
    }

return


; ============================================================
; TASKBAR PROXY CLOSE
; ============================================================

TaskbarProxyGuiClose:

    ; Never allow the proxy's close button to terminate the script.
    ; Treat it as a request to restore the real menu.
    taskbarProxyActive := 0

    SetTimer, CheckTaskbarProxy, Off

    Gui, TaskbarProxy:Hide

    Gui, Show, % "x" . savedMenuX . " y" . savedMenuY . " w" . mainGuiWidth . " h" . mainGuiHeight, Multi-tool

return


QuickSelectTooltipText()
{
    global sendSelectedHotkey, navigateUpHotkey, navigateDownHotkey

    runKey := FormatHotkeyForDisplay(sendSelectedHotkey)
    upKey := FormatHotkeyForDisplay(navigateUpHotkey)
    downKey := FormatHotkeyForDisplay(navigateDownHotkey)
    if (runKey = "")
        runKey := "Not assigned"
    if (upKey = "")
        upKey := "Not assigned"
    if (downKey = "")
        downKey := "Not assigned"

    return "QuickSelect List`nRun selected button: " . runKey
        . "`nPrevious: " . upKey . "    Next: " . downKey
}

QuickSelectTooltipCheck:
    ; Mouse movement outside the GUI doesn't send WM_MOUSEMOVE to this script.
    ; Poll only while this tooltip is active so it disappears on mouse exit.
    MouseGetPos,,,, hoveredHwnd, 2
    if (hoveredHwnd != quickSelectDropdownHwnd)
    {
        ToolTip
        quickSelectTooltipActive := false
        activeButtonTooltipHwnd := 0
        SetTimer, QuickSelectTooltipCheck, Off
    }
return

HideButtonHoverTooltip:
    ; Keep the hovered HWND recorded so mouse movement within the same
    ; button does not immediately make the tooltip reappear.
    ToolTip
return

MainGuiMouseMove(wParam, lParam, msg, hwnd)
{
    global buttonTooltipMap, activeButtonTooltipHwnd, btnDragSrc
    global quickSelectDropdownHwnd, quickSelectTooltipActive

    ; While a button is being dragged, the drag overlay shows its own hint.
    if (IsObject(btnDragSrc))
        return

    MouseGetPos,,,, controlHwnd, 2

    if (controlHwnd = quickSelectDropdownHwnd)
    {
        ; The dropdown tooltip should remain until the pointer leaves it.
        SetTimer, HideButtonHoverTooltip, Off
        if (!quickSelectTooltipActive)
        {
            ToolTip, % QuickSelectTooltipText()
            quickSelectTooltipActive := true
            activeButtonTooltipHwnd := 0
            SetTimer, QuickSelectTooltipCheck, 100
        }
    }
    else if (buttonTooltipMap.HasKey(controlHwnd))
    {
        if (quickSelectTooltipActive)
        {
            quickSelectTooltipActive := false
            SetTimer, QuickSelectTooltipCheck, Off
        }
        if (activeButtonTooltipHwnd != controlHwnd)
        {
            activeButtonTooltipHwnd := controlHwnd
            if (BtnDragModeActive())
                ToolTip, Drag onto another button to swap places
            else
                ToolTip, Left click to activate`nRight click to edit macro
            SetTimer, HideButtonHoverTooltip, -2000
        }
    }
    else if (activeButtonTooltipHwnd || quickSelectTooltipActive)
    {
        ToolTip
        activeButtonTooltipHwnd := 0
        quickSelectTooltipActive := false
        SetTimer, HideButtonHoverTooltip, Off
        SetTimer, QuickSelectTooltipCheck, Off
    }
}

MainGuiRightButtonUp(wParam, lParam, msg, hwnd)
{
    global globalSettingsButtonHwnd

    ; WM_RBUTTONUP is delivered to the child button itself.
    if (hwnd = globalSettingsButtonHwnd)
        Gosub, OpenHotkeySettings
}


; ============================================================
; MAIN GUI CLOSE
; ============================================================

GuiClose:

    ExitApp



; ============================================================
; ALLOW ESC TO BE CAPTURED IN CONSOLE KEY FIELDS
; The settings window is titled "Settings". The native AHK Hotkey
; control ignores Esc, so intercept it while either console-key field
; has focus and explicitly assign "Esc".
; ============================================================
#IfWinActive Settings
~Esc::
    GuiControlGet, focusedHotkeyField, HotkeySettings:FocusV
    if (focusedHotkeyField = "HKConsoleKey")
    {
        GuiControl, HotkeySettings:, HKConsoleKey, Esc
        return
    }
    if (focusedHotkeyField = "HKCloseConsoleKey")
    {
        GuiControl, HotkeySettings:, HKCloseConsoleKey, Esc
        return
    }
return

; Allow Backspace to be assigned to the close-console key field.
; The native Hotkey control normally interprets Backspace as clearing the field.
Backspace::
    GuiControlGet, focusedHotkeyField, HotkeySettings:FocusV
    if (focusedHotkeyField = "HKCloseConsoleKey")
    {
        GuiControl, HotkeySettings:, HKCloseConsoleKey, Backspace
        return
    }

    ; Preserve normal Backspace behavior elsewhere in Settings.
    SendEvent, {Backspace}
return
#IfWinActive

; ============================================================
; HOTKEY SETTINGS CLOSE
; ============================================================

HotkeySettingsGuiClose:

    Gui, HotkeySettings:Destroy

return


; ============================================================
; BUTTON SETTINGS CLOSE
; ============================================================

ButtonSettingsGuiClose:

    BtnOrderRevert()

    Gui, ButtonSettings:Destroy

return


; ############################################################
; ADVANCED NAVIGATION
; Recordable multi-step routines (clicks, keys, typed text, delays)
; stored per button in buttons.txt as a  [nav=...]  tag.
; Ported from the navigation editor in Shaun's Desktop Automator.
; ############################################################


; ============================================================
; [nav=...] TAG ENCODING
; A button is still one line in buttons.txt, so the steps are
; joined with ";" and special characters are %-escaped.
; ============================================================

NavEscapeStep(text)
{
    text := StrReplace(text, "%", "%25")
    text := StrReplace(text, ";", "%3B")
    text := StrReplace(text, "[", "%5B")
    text := StrReplace(text, "]", "%5D")
    text := StrReplace(text, "|", "%7C")
    text := StrReplace(text, "`r", "%0D")
    text := StrReplace(text, "`n", "%0A")
    return text
}

NavUnescapeStep(text)
{
    text := StrReplace(text, "%0A", "`n")
    text := StrReplace(text, "%0D", "`r")
    text := StrReplace(text, "%7C", "|")
    text := StrReplace(text, "%5D", "]")
    text := StrReplace(text, "%5B", "[")
    text := StrReplace(text, "%3B", ";")
    text := StrReplace(text, "%25", "%")
    return text
}

BuildNavTag(steps)
{
    if (!IsObject(steps))
        return ""

    encoded := ""

    for index, stepText in steps
    {
        stepText := Trim(stepText)

        if (stepText = "")
            continue

        if (encoded != "")
            encoded .= ";"

        encoded .= NavEscapeStep(stepText)
    }

    if (encoded = "")
        return ""

    return " [nav=" . encoded . "]"
}

ExtractNavSteps(line)
{
    steps := []

    if (RegExMatch(line, "i)\[nav=([^\]]*)\]", navMatch))
    {
        parts := StrSplit(navMatch1, ";")

        for index, part in parts
        {
            decoded := Trim(NavUnescapeStep(part))

            if (decoded != "")
                steps.Push(decoded)
        }
    }

    return steps
}

RemoveNavTag(line)
{
    return RegExReplace(line, "i)\s*\[nav=[^\]]*\]", "")
}

ExtractNavDelay(line)
{
    if (RegExMatch(line, "i)\[navdelay=(\d+)\]", delayMatch))
        return delayMatch1 + 0

    return 150
}

RemoveNavDelayTag(line)
{
    return RegExReplace(line, "i)\s*\[navdelay=\d+\]", "")
}


; ============================================================
; RUNNING A ROUTINE  Hello there! Just wanted to randomly say thanks for trying out my tool. This was created by Shaunre AKA CJ_Productions with help from Chat GPT and Claude
; ============================================================

; Used when a button has advanced navigation but no send command.
AdvRunNavOnly(steps, baseDelay := 150, holdKeyText := "")
{
    global targetWindow
    global lastActiveHwnd
    global sendTilde
    global consoleKey
    global consoleKeyDelay
    global closeConsoleWithEsc
    global closeConsoleKey

    SetTitleMatchMode, 2

    targetSpec := ""

    ; Only use last-active fallback when no target window was configured.
    if (Trim(targetWindow) != "")
    {
        if (!WinExist(targetWindow))
            return
        targetSpec := targetWindow
    }
    else if (lastActiveHwnd && WinExist("ahk_id " . lastActiveHwnd))
        targetSpec := "ahk_id " . lastActiveHwnd

    if (targetSpec = "")
        return

 if (!WinActive(targetSpec))
{
    WinActivate, %targetSpec%
    WinWaitActive, %targetSpec%,, 2
    if (!WinActive(targetSpec))
        return
}

    ; Follow the same order as a normal command button:
    ; open console, wait for the configured delay, then press additional keys.
    if (sendTilde)
    {
        SendConsoleOpenKey(consoleKey)

        Sleep, 300
        if (consoleKeyDelay > 0)
            Sleep, %consoleKeyDelay%
    }

    ; Press and hold the additional keys only after the console delay has elapsed.
    heldKeys := []
    if (holdKeyText != "")
        heldKeys := SendAdditionalKeysDown(holdKeyText)

    RunAdvancedNavigation(steps, baseDelay)

    ; Release held keys after navigation, then close the console last.
    if (IsObject(heldKeys) && heldKeys.Length() > 0)
        ReleaseAdditionalKeys(heldKeys)

    if (closeConsoleWithEsc)
    {
        Sleep, 100
        keyNameToSend := Trim(closeConsoleKey)
        if (SubStr(keyNameToSend, 1, 1) = "{" && SubStr(keyNameToSend, 0) = "}")
            keyNameToSend := SubStr(keyNameToSend, 2, StrLen(keyNameToSend) - 2)

        keyDown := "{" . keyNameToSend . " down}"
        keyUp := "{" . keyNameToSend . " up}"
        SendEvent, %keyDown%
        Sleep, 40
        SendEvent, %keyUp%
    }
}

RunAdvancedNavigation(steps, baseDelay := 150)
{
    global advNavRunning
    global advCancel
    global advDragHolding
    global advDragButton
    global advStepDelay
    global advShakeCount
    global advLastShakeDirection
    global advLastShakeTime
    global advLastCancelX
    global advLastCancelY
    global groupRunActive
    global groupRunCancel

    if (advNavRunning)
        return

    if (groupRunActive && groupRunCancel)
        return

    if (!IsObject(steps) || steps.Length() = 0)
        return

    advStepDelay := baseDelay

    advNavRunning := true
    advCancel := false
    advDragHolding := false
    advDragButton := ""
    if (!groupRunActive)
    {
        advShakeCount := 0
        advLastShakeDirection := ""
        advLastShakeTime := 0
        advLastCancelX := 0
        advLastCancelY := 0
    }

    SetTimer, AdvCheckMouseCancelLabel, 25

    total := steps.Length()

    Loop, %total%
    {
        if (advCancel)
            break

        stepNumber := A_Index
        item := Trim(steps[stepNumber])

        if (item = "")
            continue

        ; 0 = normal step, 1 = step handled its own timing, 2 = abort routine
        result := AdvRunStep(item)

        if (result = 2)
            break

        if (result = 1)
            continue

        if (stepNumber < total && !advCancel)
            Sleep, % advStepDelay + RandomDelay(100)
    }

    ; auto-release any held drag at the end of the routine
    AdvReleaseDrag()

    advNavRunning := false
    if (!groupRunActive)
        SetTimer, AdvCheckMouseCancelLabel, Off
}

AdvRunStep(item)
{
    global advCancel
    global advStepDelay
    global advDragHolding
    global advDragButton

    ; pause: wait here until F2 is pressed
    if (item = "pause")
    {
        AdvWaitForResume()
        return 1
    }

    ; note / comment field
    if (RegExMatch(item, "^\*"))
        return 1

    ; clipboard filter
    if (RegExMatch(item, "i)^filter:\s*(.*)$", fm))
    {
        if (fm1 != "")
        {
            clipText := Clipboard
            clipText := RegExReplace(clipText, "i)\Q" . fm1 . "\E", "", 1)
            Clipboard := clipText
        }

        return 1
    }

    ; window activation: [window title]
    if (RegExMatch(item, "^\[(.+)\]$", wm))
    {
        if (!AdvActivateWindowByTitle(wm1))
        {
            ToolTip, Window Not Found:`n%wm1%
            SetTimer, AdvRemoveToolTipLabel, -2000
            return 2
        }

        return 1
    }

    ; slow / slow 2000
    normalized := RegExReplace(item, "\s")

    if (RegExMatch(normalized, "i)s(l|1)?[eoa]?w+\D*(\d+)", sm))
    {
        Sleep, % sm2 + RandomDelay(100)
        return 1
    }

    if (RegExMatch(normalized, "i)s(l|1)?[eoa]?w+$"))
    {
        Sleep, % 4000 + RandomDelay(100)
        return 1
    }

    ; coordinates, with an optional action
    if (RegExMatch(item, "^\s*(\d{2,4})\s*,\s*(-?\d{2,4})(?:\s+(nc|dc|rc|drag|dragend|dragleft click|no click|double click))?\s*$", cm))
    {
        cx := cm1
        cy := cm2
        coordAction := Trim(cm3)

        if (coordAction = "nc" || coordAction = "no click")
        {
            AdvReleaseDrag()
            SmoothMouseMove(cx, cy)
        }
        else if (coordAction = "drag" || coordAction = "dragleft click")
        {
            SmoothMouseMove(cx, cy)

            if (!(advDragHolding && advDragButton = "left"))
            {
                SendEvent, {LButton Down}
                advDragHolding := true
                advDragButton := "left"
            }
        }
        else if (coordAction = "dragend")
        {
            SmoothMouseMove(cx, cy)

            if (advDragHolding && advDragButton = "left")
            {
                SendEvent, {LButton Up}
                advDragHolding := false
                advDragButton := ""
            }
        }
        else if (coordAction = "rc")
        {
            AdvReleaseDrag()
            SmoothMouseMove(cx, cy)
            Click, Right
        }
        else if (coordAction = "dc" || coordAction = "double click")
        {
            AdvReleaseDrag()
            ClickWithFuzz(cx, cy, 2)
        }
        else
        {
            AdvReleaseDrag()
            ClickWithFuzz(cx, cy)
        }

        return 0
    }

    ; scroll 10 / scroll -10
    if (RegExMatch(item, "^scroll\s+(-?\d+)$", sc))
    {
        scrollAmount := sc1 + 0

        Sleep, % advStepDelay + RandomDelay(100)

        if (scrollAmount > 0)
        {
            Loop, % scrollAmount
            {
                if (advCancel)
                    break

                SendEvent, {WheelDown}
                Sleep, % 35 + RandomDelay(15)
            }
        }
        else
        {
            Loop, % Abs(scrollAmount)
            {
                if (advCancel)
                    break

                SendEvent, {WheelUp}
                Sleep, % 35 + RandomDelay(15)
            }
        }

        return 1
    }

    if (item = "no click")
    {
        AdvReleaseDrag()
        return 0
    }

    if (item = "dc" || item = "double click")
    {
        Click, 2
        return 0
    }

    if (item = "left click")
    {
        if (advDragHolding && advDragButton = "left")
        {
            SendEvent, {LButton Up}
            advDragHolding := false
            advDragButton := ""
        }
        else
            Click, Left

        return 0
    }

    if (item = "right click")
    {
        if (advDragHolding && advDragButton = "right")
        {
            SendEvent, {RButton Up}
            advDragHolding := false
            advDragButton := ""
        }
        else
            Click, Right

        return 0
    }

    if (item = "dragleft click")
    {
        if (!(advDragHolding && advDragButton = "left"))
        {
            SendEvent, {LButton Down}
            advDragHolding := true
            advDragButton := "left"
        }

        return 0
    }

    if (item = "dragright click")
    {
        SendEvent, {RButton Down}
        advDragHolding := true
        advDragButton := "right"
        return 0
    }

    if (item = "enter")
    {
        SendEvent, {Enter}
        return 0
    }

    if (item = "spacebar")
    {
        SendEvent, {Space}
        return 0
    }

    if (item = "page up")
    {
        SendEvent, {PgUp}
        return 0
    }

    if (item = "page down")
    {
        SendEvent, {PgDn}
        return 0
    }

    if (item = "arrow up")
    {
        SendAutomatorCombo("Up")
        return 0
    }

    if (item = "arrow down")
    {
        SendAutomatorCombo("Down")
        return 0
    }

    if (item = "arrow left")
    {
        SendAutomatorCombo("Left")
        return 0
    }

    if (item = "arrow right")
    {
        SendAutomatorCombo("Right")
        return 0
    }

    if (IsAutomatorKey(item))
    {
        SendAutomatorCombo(item)
        return 0
    }

    ; modifier combinations: ctrl+c, alt+tab, shift+left click ...
    if (RegExMatch(item, "i)(ctrl|shift|alt)\+.+"))
    {
        ; modifier + click
        if (RegExMatch(item, "i)^(.*)\+(left click|lc|right click|rc)$", mc))
        {
            modifierPart := mc1
            clickType := mc2

            if InStr(modifierPart, "ctrl")
                SendEvent, {Ctrl Down}

            if InStr(modifierPart, "shift")
                SendEvent, {Shift Down}

            if InStr(modifierPart, "alt")
                SendEvent, {Alt Down}

            Sleep, 20

            if (clickType = "right click" || clickType = "rc")
                Click, Right
            else
                Click, Left

            Sleep, 20

            if InStr(modifierPart, "ctrl")
                SendEvent, {Ctrl Up}

            if InStr(modifierPart, "shift")
                SendEvent, {Shift Up}

            if InStr(modifierPart, "alt")
                SendEvent, {Alt Up}

            return 1
        }

        modifiers := ""
        keyPart := ""

        parts := StrSplit(item, "+")

        for partIndex, part in parts
        {
            p := Trim(part)

            if (p = "")
                continue

            if (RegExMatch(p, "i)^ctrl$"))
                modifiers .= "^"
            else if (RegExMatch(p, "i)^shift$"))
                modifiers .= "+"
            else if (RegExMatch(p, "i)^alt$"))
                modifiers .= "!"
            else
                keyPart := p
        }

        if (keyPart != "")
            SendAutomatorCombo(keyPart, modifiers)

        return 0
    }

    ; anything else is typed as plain text
    SendInput, {Raw}%item%

    return 0
}

AdvWaitForResume()
{
    global advCancel

    ToolTip, Navigation Paused`nPress F2 To Continue

    Loop
    {
        if (advCancel)
            break

        if (GetKeyState("F2", "P"))
        {
            KeyWait, F2
            break
        }

        Sleep, 30
    }

    ToolTip
}

AdvActivateWindowByTitle(targetTitle)
{
    WinGet, idList, List

    Loop, %idList%
    {
        hwnd := idList%A_Index%

        WinGetTitle, thisTitle, ahk_id %hwnd%

        if (thisTitle = "")
            continue

        if (InStr(" " . thisTitle . " ", " " . targetTitle . " "))
        {
            WinGet, mmState, MinMax, ahk_id %hwnd%

            if (mmState = -1)
                WinRestore, ahk_id %hwnd%

            WinShow, ahk_id %hwnd%
            WinActivate, ahk_id %hwnd%

            Loop, 30
            {
                if (WinActive("ahk_id " . hwnd))
                    break

                Sleep, 50
            }

            if (!WinActive("ahk_id " . hwnd))
                continue

            return true
        }
    }

    return false
}

AdvReleaseDrag()
{
    global advDragHolding
    global advDragButton

    if (advDragHolding)
    {
        if (advDragButton = "left")
            SendEvent, {LButton Up}
        else if (advDragButton = "right")
            SendEvent, {RButton Up}
    }

    advDragHolding := false
    advDragButton := ""
}

AdvReleaseAllInputs()
{
    global advDragHolding
    global advDragButton

    if GetKeyState("LButton", "P")
        SendEvent, {LButton Up}

    if GetKeyState("RButton", "P")
        SendEvent, {RButton Up}

    if GetKeyState("MButton", "P")
        SendEvent, {MButton Up}

    SendEvent, {Ctrl Up}
    SendEvent, {Shift Up}
    SendEvent, {Alt Up}
    SendEvent, {LWin Up}
    SendEvent, {RWin Up}

    advDragHolding := false
    advDragButton := ""
}

; Stop a running routine (F3, or shaking the mouse).
AdvCancelRun(reasonText)
{
    global advCancel
    global advNavRunning
    global groupRunActive
    global groupRunCancel

    if (!advNavRunning && !groupRunActive)
        return

    if (advNavRunning)
        advCancel := true
    if (groupRunActive)
        groupRunCancel := true

    AdvReleaseAllInputs()

    ToolTip, %reasonText%
    SetTimer, AdvRemoveToolTipLabel, -1500
}

; Cancel by shaking the mouse left-right / up-down (same as the desktop automator).
AdvCheckMouseCancel()
{
    global advNavRunning
    global groupRunActive
    global ignoreMouseDetection
    global advLastCancelX
    global advLastCancelY
    global advLastShakeDirection
    global advShakeCount
    global advLastShakeTime
    global groupShakeCount
    global groupLastShakeDirection
    global groupLastShakeTime
    global groupLastShakeX
    global groupLastShakeY
    global groupRunCancel

    if (!advNavRunning && !groupRunActive)
        return

    if (ignoreMouseDetection)
        return

    MouseGetPos, mx, my

    ; Command-only groups do not enter the Advanced Navigation runner.
    ; Give them their own shake detector so cancellation works regardless
    ; of whether any child has navigation steps.
    if (groupRunActive && !advNavRunning)
    {
        if (groupLastShakeX = 0 && groupLastShakeY = 0)
        {
            groupLastShakeX := mx
            groupLastShakeY := my
            return
        }

        dxGroup := mx - groupLastShakeX
        dyGroup := my - groupLastShakeY
        absDxGroup := Abs(dxGroup)
        absDyGroup := Abs(dyGroup)

        if (absDxGroup > 28 || absDyGroup > 28)
        {
            if (absDxGroup > 350 || absDyGroup > 350)
            {
                groupLastShakeX := mx
                groupLastShakeY := my
                return
            }

            if (absDxGroup > absDyGroup)
                groupDirection := (dxGroup > 0) ? "right" : "left"
            else
                groupDirection := (dyGroup > 0) ? "down" : "up"

            groupReversed := ((groupLastShakeDirection = "left" && groupDirection = "right")
                || (groupLastShakeDirection = "right" && groupDirection = "left")
                || (groupLastShakeDirection = "up" && groupDirection = "down")
                || (groupLastShakeDirection = "down" && groupDirection = "up"))

            if (groupReversed)
            {
                groupNow := A_TickCount
                if (groupLastShakeTime && groupNow - groupLastShakeTime > 500)
                    groupShakeCount := 0
                groupShakeCount++
                groupLastShakeTime := groupNow
            }
            else if (groupShakeCount > 0)
                groupShakeCount--

            groupLastShakeDirection := groupDirection

            if (groupShakeCount >= 3)
            {
                groupShakeCount := 0
                groupRunCancel := true
                AdvCancelRun("Action Cancelled By Mouse Shake")
            }
        }

        groupLastShakeX := mx
        groupLastShakeY := my
        return
    }

    if (advLastCancelX = 0)
    {
        advLastCancelX := mx
        advLastCancelY := my
        return
    }

    dx := mx - advLastCancelX
    dy := my - advLastCancelY

    absDx := Abs(dx)
    absDy := Abs(dy)

    if (absDx > 55 || absDy > 55)
    {
        ; ignore giant normal mouse travel
        if (absDx > 260 || absDy > 260)
        {
            advLastCancelX := mx
            advLastCancelY := my
            return
        }

        if (absDx > absDy)
        {
            if (dx > 0)
                direction := "right"
            else
                direction := "left"
        }
        else
        {
            if (dy > 0)
                direction := "down"
            else
                direction := "up"
        }

        reversed := false

        if (advLastShakeDirection = "left" && direction = "right")
            reversed := true
        else if (advLastShakeDirection = "right" && direction = "left")
            reversed := true
        else if (advLastShakeDirection = "up" && direction = "down")
            reversed := true
        else if (advLastShakeDirection = "down" && direction = "up")
            reversed := true

        if (reversed)
        {
            now := A_TickCount

            if (advLastShakeTime != 0 && now - advLastShakeTime > 100)
                advShakeCount := 0

            advShakeCount++

            advLastShakeTime := now
        }
        else
        {
            if (advShakeCount > 0)
                advShakeCount--
        }

        advLastShakeDirection := direction

        if (advShakeCount >= 3)
        {
            advShakeCount := 0
            AdvCancelRun("Action Cancelled By Mouse Shake")
        }
    }

    advLastCancelX := mx
    advLastCancelY := my
}


; ============================================================
; INPUT HELPERS (shared with the recorder)
; ============================================================

IsAutomatorKey(keyName)
{
    static names := "i)^(F([1-9]|1[0-9]|2[0-4])|Numpad(0|1|2|3|4|5|6|7|8|9|Add|Sub|Mult|Div|Dot|Enter)|[a-z0-9]|Up|Down|Left|Right|Tab|Enter|Esc|Backspace|Delete|Insert|Home|End|PgUp|PgDn|Space|PrintScreen|Pause|Media_Play_Pause|Media_Stop|Media_Prev|Media_Next|Volume_Mute|Volume_Down|Volume_Up|Browser_Back|Browser_Forward|vkB3|vkB2|vkB1|vkB0|vkAD|vkAE|vkAF|vkA4|vkA6|vkA7|MButton|XButton1|XButton2|middle click|back button|forward button)$"
    return RegExMatch(keyName, names)
}

; Send keys with a deliberate key-down hold, which some games need.
SendAutomatorCombo(keyName, modifiers := "")
{
    keyName := Trim(keyName)

    if (keyName = "")
        return

    if InStr(modifiers, "^")
        SendInput, {Ctrl Down}
    if InStr(modifiers, "!")
        SendInput, {Alt Down}
    if InStr(modifiers, "+")
        SendInput, {Shift Down}

    if (keyName = "MButton" || keyName = "middle click")
        Click, Middle
    else if (keyName = "XButton1" || keyName = "back button")
        Click, X1
    else if (keyName = "XButton2" || keyName = "forward button")
        Click, X2
    else if (RegExMatch(keyName, "i)^(Up|Down|Left|Right)$"))
    {
        SendInput, {%keyName% Down}
        Sleep, 60
        SendInput, {%keyName% Up}
    }
    else if (RegExMatch(keyName, "i)^(F([1-9]|1[0-9]|2[0-4])|Numpad(0|1|2|3|4|5|6|7|8|9|Add|Sub|Mult|Div|Dot|Enter)|Backspace)$")
        || RegExMatch(keyName, "i)^[a-z0-9]$"))
    {
        SendInput, {%keyName% Down}
        Sleep, 25
        SendInput, {%keyName% Up}
    }
    else
        SendInput, {%keyName%}

    if InStr(modifiers, "+")
        SendInput, {Shift Up}
    if InStr(modifiers, "!")
        SendInput, {Alt Up}
    if InStr(modifiers, "^")
        SendInput, {Ctrl Up}
}

; Convert a physical key name to the exact text stored in a step.
FormatRecordedKey(keyName, ctrl, alt, shift)
{
    combo := ""

    if (ctrl)
        combo .= "ctrl+"
    if (alt)
        combo .= "alt+"
    if (shift)
        combo .= "shift+"

    if (RegExMatch(keyName, "^[A-Z]$"))
        StringLower, keyName, keyName

    return combo . keyName
}

RandomDelay(range)
{
    Random, fuzz, -%range%, %range%
    return fuzz
}

ClickWithFuzz(x, y, clickCount := 1)
{
    global clickFuzzEnabled

    if (clickFuzzEnabled)
    {
        Random, xo, -3, 3
        Random, yo, -3, 3
    }
    else
    {
        xo := 0
        yo := 0
    }

    SmoothMouseMove(x + xo, y + yo)

    if (clickCount = 2)
        Click, 2
    else
        Click
}

SmoothMouseMove(x, y)
{
    global ignoreMouseDetection
    global movementFuzzEnabled

    ignoreMouseDetection := true

    MouseGetPos, sx, sy

    if (!movementFuzzEnabled)
    {
        MouseMove, %x%, %y%, 0

        ignoreMouseDetection := false
        return
    }

    dx := x - sx
    dy := y - sy

    steps := Sqrt(dx*dx + dy*dy) / 120

    Loop, % steps
    {
        f := A_Index / steps

        MouseMove, sx + dx*f, sy + dy*f, 0

        Sleep, 15
    }

    MouseMove, %x%, %y%, 0

    ignoreMouseDetection := false
}


; ============================================================
; TIMER / GUI LABEL STUBS
; These only call functions, so they never touch global
; variables that other label threads might be using.
; ============================================================

AdvMonitorKeysLabel:
    AdvMonitorKeys()
return

AdvMonitorTypingLabel:
    AdvMonitorTyping()
return

AdvUpdateMarkersLabel:
    AdvUpdateMarkers()
return

AdvDelayedFocusLabel:
    AdvDelayedFocus()
return

AdvCheckMouseCancelLabel:
    AdvCheckMouseCancel()
return

AdvRemoveToolTipLabel:
    ToolTip
return

OpenAdvancedNavigation:
    AdvNavOpenFromSettings()
return

AdvArmFieldLabel:
    AdvArmField()
return

AdvAddFieldLabel:
    AdvAddStepFromClick()
return

AdvAddTopLabel:
    AdvAddStep(0)
return

AdvRemoveFieldLabel:
    AdvRemoveStepFromClick()
return

AdvStartRecordingLabel:
    AdvStartRecording()
return

AdvRecordPromptSaveLabel:
    AdvFinishRecording()
return

AdvRecordPromptCancelLabel:
    AdvCancelRecording()
return

AdvRecordPromptGuiClose:
    AdvCancelRecording()
return

AdvPrevPageLabel:
    AdvPrevPage()
return

AdvNextPageLabel:
    AdvNextPage()
return

AdvToggleAllLabel:
    AdvToggleShowAll()
return

AdvSaveLabel:
    AdvNavSave()
return

AdvCancelLabel:
    AdvNavCancel()
return

AdvNavGuiClose:
    AdvNavCancel()
return

AdvInsertPresetLabel:
    AdvInsertPreset(A_ThisMenuItem)
return


; ============================================================
; OPEN / CLOSE THE EDITOR
; ============================================================

AdvNavOpenFromSettings()
{
    global bsNavSteps
    global advNavSteps
    global advNavPage
    global advActiveIndex
    global advNavOpen
    global bsNavDelay
    global advNavDelay

    AdvNavCleanup()

    advNavSteps := []
    advNavDelay := bsNavDelay

    if (IsObject(bsNavSteps))
    {
        Loop, % bsNavSteps.Length()
            advNavSteps.Push(bsNavSteps[A_Index])
    }

    if (advNavSteps.Length() = 0)
        advNavSteps.Push("")

    advNavPage := 1
    advActiveIndex := 1

    advNavOpen := true

    ; The main menu's navigation hotkeys would swallow keys such as Up/Down
    ; while editing or recording, so turn them off until the editor closes.
    AdvSetMainHotkeys(false)

    Gui, ButtonSettings:+Disabled

    AdvNavBuild()

    SetTimer, AdvMonitorKeysLabel, 100
}

; Close the editor if it is open (used before Button Settings is rebuilt).
AdvNavCleanup()
{
    global advNavOpen

    if (advNavOpen)
        AdvNavClose()
}

AdvNavClose()
{
    global advNavOpen
    global advRecordingActive
    global advArmedField

    advRecordingActive := false
    advArmedField := ""

    SetTimer, AdvMonitorKeysLabel, Off
    SetTimer, AdvMonitorTypingLabel, Off
    SetTimer, AdvUpdateMarkersLabel, Off
    SetTimer, AdvDelayedFocusLabel, Off

    AdvDestroyMarkers()
    AdvCloseRecordingPrompt()

    Gui, ButtonSettings:-Disabled
    Gui, AdvNav:Destroy

    advNavOpen := false

    AdvSetMainHotkeys(true)

    ToolTip
}

AdvNavCancel()
{
    AdvNavClose()
}

AdvSetMainHotkeys(enable)
{
    global activeButtonHotkeys
    global sendSelectedHotkey
    global centerMenuHotkey
    global navigateUpHotkey
    global navigateDownHotkey

    if (enable)
    {
        SetupHotkeys()
        SetupButtonHotkeys()
        return
    }

    Hotkey, IfWinExist, Multi-tool

    Hotkey, % "~" . sendSelectedHotkey, SendSelectedHotkey, Off
    Hotkey, % centerMenuHotkey, CenterMenuHotkey, Off
    Hotkey, % navigateUpHotkey, NavigateUpHotkey, Off
    Hotkey, % navigateDownHotkey, NavigateDownHotkey, Off

    for index, oldHotkey in activeButtonHotkeys
    {
        if (oldHotkey != "")
            Hotkey, %oldHotkey%, ButtonIndividualHotkey, Off
    }

    Hotkey, IfWinExist
}

AdvUpdateSettingsButtonLabel()
{
    global bsNavSteps

    buttonLabel := "Advanced navigation"

    if (IsObject(bsNavSteps) && bsNavSteps.Length() > 0)
        buttonLabel .= " (" . bsNavSteps.Length() . ")"

    GuiControl, ButtonSettings:, BSAdvNavBtn, %buttonLabel%
}


; ============================================================
; BUILD THE EDITOR WINDOW
; ============================================================

AdvNavBuild()
{
    global advNavSteps
    global advNavPage
    global advFieldsPerPage
    global advActiveIndex
    global advShowAllCoords
    global advNavControls
    global advRecordButtons
    global advPlusButtons
    global advMinusButtons
    global advArmButtons
    global advNavHwnd
    global advNavDelay
    global AdvBaseDelay
    global AdvShowAllToggle

    ; Keep a typed delay when the editor rebuilds after paging or editing steps.
    if (WinExist("Advanced Navigation"))
    {
        GuiControlGet, currentBaseDelay, AdvNav:, AdvBaseDelay
        if (currentBaseDelay != "" && currentBaseDelay >= 0 && currentBaseDelay <= 60000)
            advNavDelay := currentBaseDelay + 0
    }

    advNavControls := []
    advRecordButtons := {}
    advPlusButtons := {}
    advMinusButtons := {}
    advArmButtons := {}

    WinGetPos, posX, posY,,, Advanced Navigation

    SetTimer, AdvUpdateMarkersLabel, Off

    if (advNavSteps.Length() = 0)
        advNavSteps.Push("")

    totalPages := Ceil(advNavSteps.Length() / advFieldsPerPage)

    if (totalPages < 1)
        totalPages := 1

    if (advNavPage > totalPages)
        advNavPage := totalPages

    if (advNavPage < 1)
        advNavPage := 1

    startIndex := ((advNavPage - 1) * advFieldsPerPage) + 1
    endIndex := startIndex + advFieldsPerPage - 1

    if (endIndex > advNavSteps.Length())
        endIndex := advNavSteps.Length()

    if (advActiveIndex < startIndex || advActiveIndex > endIndex)
        advActiveIndex := startIndex

    Gui, AdvNav:Destroy
    Gui, AdvNav:New, +AlwaysOnTop +ToolWindow +OwnerButtonSettings +HwndadvNavHwnd, Advanced Navigation
    Gui, AdvNav:Font, s10

    Gui, AdvNav:Add, Button, x10 y10 w495 h26 gAdvAddTopLabel, + Add a step at the top
    Gui, AdvNav:Add, Text, x10 y42 w495, Right-click a step for presets. Press a key in a step to fill it in.

    yPos := 68

    Loop, % endIndex - startIndex + 1
    {
        rowIndex := startIndex + A_Index - 1

        Gui, AdvNav:Font, s16
        Gui, AdvNav:Add, Button, x10 y%yPos% w23 h25 hwndhArm gAdvArmFieldLabel, % Chr(8857)
        Gui, AdvNav:Font, s10

        Gui, AdvNav:Add, Edit, x38 y%yPos% w394 h25 hwndhEdit, % advNavSteps[rowIndex]

        advNavControls.Push(hEdit)

        Gui, AdvNav:Add, Button, x436 y%yPos% w24 h25 hwndhPlus gAdvAddFieldLabel, +
        Gui, AdvNav:Add, Button, x459 y%yPos% w24 h25 hwndhMinus gAdvRemoveFieldLabel, -

        
        ; action. This keeps the icon visible during hover and ensures the
        ; button HWND is the one mapped to this row for recording.
        Gui, AdvNav:Font, s10, Segoe UI Emoji
        Gui, AdvNav:Add, Button, x482 y%yPos% w24 h25 Center hwndhRecord gAdvStartRecordingLabel, % Chr(128308)
        Gui, AdvNav:Font, cBlack s10, Segoe UI

        advRecordButtons[hRecord] := rowIndex
        advPlusButtons[hPlus] := rowIndex
        advMinusButtons[hMinus] := rowIndex
        advArmButtons[hArm] := rowIndex

        yPos += 35
    }

    ; only show pagination if there is more than one page
    if (totalPages > 1)
    {
        Gui, AdvNav:Add, Button, x10 y%yPos% w120 h30 gAdvPrevPageLabel, < Prev Page
        Gui, AdvNav:Add, Text, x145 y%yPos% w240 Center, % "Page " . advNavPage . " / " . totalPages
        Gui, AdvNav:Add, Button, x385 y%yPos% w120 h30 gAdvNextPageLabel, Next Page >

        yPos += 35

        checkedAll := advShowAllCoords ? "Checked" : ""

        Gui, AdvNav:Add, Checkbox, x10 y%yPos% vAdvShowAllToggle gAdvToggleAllLabel %checkedAll%, Show All Coordinate Overlay Circles

        yPos += 30
    }

    Gui, AdvNav:Add, Text, x10 y%yPos% w210 h23, Base delay between steps (ms):
    Gui, AdvNav:Add, Edit, x225 y%yPos% w80 h23 Number vAdvBaseDelay, %advNavDelay%

    yPos += 32

    Gui, AdvNav:Add, Button, x10 y%yPos% w245 h35 gAdvSaveLabel, Save
    Gui, AdvNav:Add, Button, x260 y%yPos% w245 h35 gAdvCancelLabel, Cancel

    windowHeight := yPos + 50

    if (posX != "")
        Gui, AdvNav:Show, x%posX% y%posY% w530 h%windowHeight%, Advanced Navigation
    else
    {
        Gui, AdvNav:Show, w530 h%windowHeight%, Advanced Navigation
        Gui, ButtonSettings:+LastFound
        buttonSettingsHwnd := WinExist()
        PositionGuiNextToWindow(advNavHwnd, buttonSettingsHwnd)
    }

    SetTimer, AdvDelayedFocusLabel, -10

    AdvRefreshMarkers()

    SetTimer, AdvUpdateMarkersLabel, 150
}

AdvDelayedFocus()
{
    global advNavControls
    global advActiveEdit
    global advActiveIndex
    global advNavPage
    global advFieldsPerPage

    localIndex := advActiveIndex - ((advNavPage - 1) * advFieldsPerPage)

    if (localIndex < 1)
        localIndex := 1

    if (localIndex > advNavControls.Length())
        localIndex := advNavControls.Length()

    focusHwnd := advNavControls[localIndex]

    if (!focusHwnd)
        return

    advActiveEdit := focusHwnd

    ControlFocus,, ahk_id %focusHwnd%
}

; Copy whatever is typed in the visible fields back into the step list.
AdvNavSyncFromFields()
{
    global advNavControls
    global advNavSteps
    global advNavPage
    global advFieldsPerPage

    startIndex := ((advNavPage - 1) * advFieldsPerPage) + 1

    Loop, % advNavControls.Length()
    {
        fieldHwnd := advNavControls[A_Index]

        ControlGetText, fieldValue,, ahk_id %fieldHwnd%

        realIndex := startIndex + A_Index - 1

        advNavSteps[realIndex] := fieldValue
    }
}


; ============================================================
; ADD / REMOVE STEPS, PAGING
; ============================================================

AdvAddStepFromClick()
{
    global advPlusButtons

    MouseGetPos,,,, clickedHwnd, 2

    rowIndex := advPlusButtons[clickedHwnd]

    if (rowIndex = "")
        rowIndex := 1

    AdvAddStep(rowIndex)
}

; afterIndex = 0 inserts a new step at the very top.
AdvAddStep(afterIndex)
{
    global advNavSteps
    global advActiveIndex
    global advNavPage
    global advFieldsPerPage

    AdvNavSyncFromFields()

    newSteps := []

    if (afterIndex = 0)
        newSteps.Push("")

    Loop, % advNavSteps.Length()
    {
        newSteps.Push(advNavSteps[A_Index])

        if (A_Index = afterIndex)
            newSteps.Push("")
    }

    advNavSteps := newSteps

    advActiveIndex := afterIndex + 1

    advNavPage := Ceil(advActiveIndex / advFieldsPerPage)

    AdvNavBuild()
}

AdvRemoveStepFromClick()
{
    global advMinusButtons
    global advNavSteps
    global advActiveIndex

    MouseGetPos,,,, clickedHwnd, 2

    removeIndex := advMinusButtons[clickedHwnd]

    if (removeIndex < 1)
        removeIndex := 1

    AdvNavSyncFromFields()

    newSteps := []

    Loop, % advNavSteps.Length()
    {
        if (A_Index = removeIndex)
            continue

        newSteps.Push(advNavSteps[A_Index])
    }

    if (newSteps.Length() = 0)
        newSteps.Push("")

    advNavSteps := newSteps

    advActiveIndex := removeIndex

    if (advActiveIndex > advNavSteps.Length())
        advActiveIndex := advNavSteps.Length()

    if (advActiveIndex < 1)
        advActiveIndex := 1

    AdvNavBuild()
}

AdvPrevPage()
{
    global advNavPage
    global advActiveIndex
    global advFieldsPerPage

    AdvNavSyncFromFields()

    if (advNavPage > 1)
    {
        advNavPage--
        advActiveIndex := ((advNavPage - 1) * advFieldsPerPage) + 1
    }

    AdvNavBuild()
}

AdvNextPage()
{
    global advNavPage
    global advActiveIndex
    global advFieldsPerPage
    global advNavSteps

    AdvNavSyncFromFields()

    totalPages := Ceil(advNavSteps.Length() / advFieldsPerPage)

    if (advNavPage < totalPages)
    {
        advNavPage++
        advActiveIndex := ((advNavPage - 1) * advFieldsPerPage) + 1
    }

    AdvNavBuild()
}

AdvToggleShowAll()
{
    global advShowAllCoords

    GuiControlGet, toggleValue, AdvNav:, AdvShowAllToggle

    advShowAllCoords := toggleValue

    AdvRefreshMarkers()
}


; ============================================================
; SAVE
; ============================================================

AdvNavSave()
{
    global advRecordingActive
    global advRecordedActions
    global advNavSteps
    global bsNavSteps
    global buttonSettingsEditingIndex
    global buttonNavSteps
    global buttonNavDelays
    global advNavDelay
    global bsNavDelay

    ; Saving while recording: the click on Save was itself recorded, so
    ; drop it, then insert what was recorded before saving.
    if (advRecordingActive)
    {
        if (advRecordedActions.Length() > 0)
            advRecordedActions.Pop()

        AdvFinishRecording()
    }

    AdvNavSyncFromFields()
    GuiControlGet, enteredDelay, AdvNav:, AdvBaseDelay
    enteredDelay := Trim(enteredDelay)
    if (enteredDelay = "" || enteredDelay < 0 || enteredDelay > 60000)
    {
        MsgBox, 48, Advanced Navigation, Enter a delay from 0 to 60000 milliseconds.
        return
    }
    advNavDelay := enteredDelay + 0
    bsNavDelay := advNavDelay

    cleaned := []

    Loop, % advNavSteps.Length()
    {
        stepText := Trim(advNavSteps[A_Index])

        if (stepText != "")
            cleaned.Push(stepText)
    }

    bsNavSteps := cleaned

    ; An existing button is written to buttons.txt right away. A brand new
    ; button is written when it is created with Save in Button Settings.
    if (buttonSettingsEditingIndex > 0)
    {
        savedSteps := []

        Loop, % cleaned.Length()
            savedSteps.Push(cleaned[A_Index])

        buttonNavSteps[buttonSettingsEditingIndex] := savedSteps
        buttonNavDelays[buttonSettingsEditingIndex] := advNavDelay

        SaveButtonSettingsToFile(buttonSettingsEditingIndex)

        savedMessage := "Advanced navigation saved"
    }
    else
        savedMessage := "Advanced navigation kept`nClick Save in Button Settings to create the button"

    AdvNavClose()

    AdvUpdateSettingsButtonLabel()

    ToolTip, %savedMessage%
    SetTimer, AdvRemoveToolTipLabel, -2500
}


; ============================================================
; RIGHT-CLICK PRESETS
; ============================================================

AdvShowFieldMenu()
{
    global advNavControls
    global advActiveEdit
    global advActiveIndex
    global advNavPage
    global advFieldsPerPage

    MouseGetPos,,,, clickedHwnd, 2

    found := false

    for index, controlHwnd in advNavControls
    {
        if (controlHwnd = clickedHwnd)
        {
            advActiveEdit := clickedHwnd
            advActiveIndex := ((advNavPage - 1) * advFieldsPerPage) + index
            found := true
            break
        }
    }

    if (!found)
        return

    Menu, AdvNavFieldMenu, UseErrorLevel
    Menu, AdvNavFieldMenu, DeleteAll

       Menu, AdvNavFieldMenu, Add, slow 2000, AdvInsertPresetLabel
    Menu, AdvNavFieldMenu, Add, enter, AdvInsertPresetLabel
    Menu, AdvNavFieldMenu, Add, ctrl+c, AdvInsertPresetLabel
    Menu, AdvNavFieldMenu, Add, ctrl+v, AdvInsertPresetLabel
    Menu, AdvNavFieldMenu, Add, scroll 10, AdvInsertPresetLabel
    Menu, AdvNavFieldMenu, Add, scroll -10, AdvInsertPresetLabel
    Menu, AdvNavFieldMenu, Add, double click, AdvInsertPresetLabel
    Menu, AdvNavFieldMenu, Add, left click, AdvInsertPresetLabel
    Menu, AdvNavFieldMenu, Add, right click, AdvInsertPresetLabel
    Menu, AdvNavFieldMenu, Add, spacebar, AdvInsertPresetLabel
    Menu, AdvNavFieldMenu, Add, backspace, AdvInsertPresetLabel
    Menu, AdvNavFieldMenu, Add, tab, AdvInsertPresetLabel
    Menu, AdvNavFieldMenu, Add, escape, AdvInsertPresetLabel
    Menu, AdvNavFieldMenu, Add, delete, AdvInsertPresetLabel
    Menu, AdvNavFieldMenu, Add, page up, AdvInsertPresetLabel
    Menu, AdvNavFieldMenu, Add, page down, AdvInsertPresetLabel
    Menu, AdvNavFieldMenu, Add, no click, AdvInsertPresetLabel

    Menu, AdvNavFieldMenu, Show
}

AdvInsertPreset(presetText)
{
    global advActiveEdit

    if (!advActiveEdit)
        return

    ControlFocus,, ahk_id %advActiveEdit%

    ControlSetText,, %presetText%, ahk_id %advActiveEdit%
}


; ============================================================
; COORDINATE CAPTURE (the circle button next to each step)
; ============================================================

AdvArmField()
{
    global advArmButtons
    global advNavControls
    global advArmedField
    global advActiveEdit
    global advActiveIndex
    global advNavPage
    global advFieldsPerPage

    MouseGetPos,,,, clickedHwnd, 2

    rowIndex := advArmButtons[clickedHwnd]

    if (!rowIndex)
        return

    advActiveIndex := rowIndex

    localIndex := rowIndex - ((advNavPage - 1) * advFieldsPerPage)

    advActiveEdit := advNavControls[localIndex]

    advArmedField := advActiveEdit

    ToolTip, Coordinate Capture Armed`nClick anywhere...
    SetTimer, AdvRemoveToolTipLabel, -2500
}

AdvCaptureCoordinate()
{
    global advArmedField
    global advNavHwnd

    MouseGetPos, mx, my, underHwnd

    ; clicks inside the editor itself behave normally
    if (underHwnd + 0 = advNavHwnd + 0)
    {
        Click
        return
    }

    coordText := mx . ", " . my

    targetField := advArmedField
    advArmedField := ""

    ControlFocus,, ahk_id %targetField%
    ControlSetText,, %coordText%, ahk_id %targetField%

    ToolTip, Coordinate Captured
    SetTimer, AdvRemoveToolTipLabel, -1000
}

AdvOnLButtonDown()
{
    global advNavControls
    global advActiveEdit
    global advActiveIndex
    global advNavPage
    global advFieldsPerPage
    global advRecordingActive
    global advDragRecordActive
    global advDragRecordStartX
    global advDragRecordStartY

    ; The floating Save/Cancel window is UI, not part of the recorded routine.
    if (WinActive("Recording Controls"))
        return

    if (WinActive("Advanced Navigation"))
    {
        MouseGetPos,,,, clickedHwnd, 2

        for index, controlHwnd in advNavControls
        {
            if (controlHwnd = clickedHwnd)
            {
                advActiveEdit := clickedHwnd
                advActiveIndex := ((advNavPage - 1) * advFieldsPerPage) + index

                AdvRefreshMarkers()
                break
            }
        }
    }

    if (advRecordingActive)
    {
        MouseGetPos, advDragRecordStartX, advDragRecordStartY

        advDragRecordActive := true
    }
}


; ============================================================
; COORDINATE OVERLAY CIRCLES
; ============================================================

AdvUpdateMarkers()
{
    global advNavRunning

    if (!WinExist("Advanced Navigation"))
        return

    ; don't refresh overlays during a routine
    if (advNavRunning)
        return

    AdvRefreshMarkers()
}

AdvRefreshMarkers()
{
    global advCoordMarkers
    global advNavControls
    global advActiveIndex
    global advShowAllCoords
    global advNavSteps
    global advNavPage
    global advFieldsPerPage

    startIndex := ((advNavPage - 1) * advFieldsPerPage) + 1

    if (advShowAllCoords)
        loopCount := advNavSteps.Length()
    else
        loopCount := advNavControls.Length()

    ; remove markers beyond the current count
    removeList := []

    for markerName, markerInfo in advCoordMarkers
    {
        if (RegExMatch(markerName, "^AdvMarker(\d+)$", mm))
        {
            if (mm1 + 0 > loopCount)
                removeList.Push(markerName)
        }
    }

    for removeIdx, markerName in removeList
    {
        Gui, %markerName%:Destroy
        advCoordMarkers.Delete(markerName)
    }

    Loop, % loopCount
    {
        if (advShowAllCoords)
        {
            realIndex := A_Index
            markerValue := advNavSteps[A_Index]
        }
        else
        {
            realIndex := startIndex + A_Index - 1
            fieldHwnd := advNavControls[A_Index]
            ControlGetText, markerValue,, ahk_id %fieldHwnd%
        }

        markerName := "AdvMarker" . A_Index

        if (!RegExMatch(markerValue, "^\s*(-?\d+)\s*,\s*(-?\d+)", cm))
        {
            if (advCoordMarkers.HasKey(markerName))
            {
                Gui, %markerName%:Destroy
                advCoordMarkers.Delete(markerName)
            }

            continue
        }

        desiredColor := (realIndex = advActiveIndex) ? "44FF44" : "3399FF"

        needNew := true

        if (advCoordMarkers.HasKey(markerName))
        {
            if (advCoordMarkers[markerName].color = desiredColor)
                needNew := false
        }

        if (needNew)
        {
            Gui, %markerName%:Destroy
            Gui, %markerName%:New, +LastFound -Caption +ToolWindow +AlwaysOnTop +E0x20 +E0x08000000
            Gui, %markerName%:Color, %desiredColor%
            WinSet, Transparent, 200
            WinSet, Region, 0-0 W10 H10 R5-5

            advCoordMarkers[markerName] := {color: desiredColor, pos: ""}
        }

        ; slightly offset so the marker centers on the coordinate
        markerX := cm1 - 6
        markerY := cm2 - 6

        newPos := markerX . "," . markerY

        if (advCoordMarkers[markerName].pos != newPos)
        {
            Gui, %markerName%:Show, x%markerX% y%markerY% w12 h12 NA

            advCoordMarkers[markerName].pos := newPos
        }
    }

    ; The Advanced Navigation GUI is already topmost; avoid repeatedly raising it.
}

AdvDestroyMarkers()
{
    global advCoordMarkers

    for markerName, markerInfo in advCoordMarkers
        Gui, %markerName%:Destroy

    advCoordMarkers := {}
}


; ============================================================
; RECORDING
; ============================================================

AdvStartRecording()
{
    global advRecordButtons
    global advRecordInsertIndex
    global advRecordingActive
    global advRecordedActions
    global advRecordedTextBuffer

    MouseGetPos,,,, clickedHwnd, 2

    insertIndex := 0

    for recordHwnd, rowIndex in advRecordButtons
    {
        if (recordHwnd = clickedHwnd)
        {
            insertIndex := rowIndex
            break
        }
    }

    if (!insertIndex)
        return

    advRecordInsertIndex := insertIndex
    advRecordingActive := true
    advRecordedActions := []
    advRecordedTextBuffer := ""

    SetTimer, AdvMonitorKeysLabel, 25
    SetTimer, AdvMonitorTypingLabel, 25

    AdvShowRecordingPrompt()
    ToolTip, Recording Actions...`nUse the recording window to Save or Cancel
}

AdvShowRecordingPrompt()
{
    global advRecordPromptHwnd

    ; Recreate the compact floating control window for each recording session.
    Gui, AdvRecordPrompt:Destroy
    Gui, AdvRecordPrompt:New, +AlwaysOnTop +ToolWindow +HwndadvRecordPromptHwnd, Recording Controls
    Gui, AdvRecordPrompt:Margin, 10, 8
    Gui, AdvRecordPrompt:Font, s9
    Gui, AdvRecordPrompt:Add, Text, w190 Center, Recording actions...
    Gui, AdvRecordPrompt:Add, Button, x10 y35 w90 h28 gAdvRecordPromptSaveLabel Default, Save
    Gui, AdvRecordPrompt:Add, Button, x110 y35 w90 h28 gAdvRecordPromptCancelLabel, Cancel
    Gui, AdvRecordPrompt:Show, AutoSize, Recording Controls
    ; Keep the recording controls on the same monitor as Advanced Navigation.
    global advNavHwnd
    PositionGuiNextToWindow(advRecordPromptHwnd, advNavHwnd)

    ; Raise it after positioning, then keep it above the game and other tool windows.
    WinSet, AlwaysOnTop, On, ahk_id %advRecordPromptHwnd%
}

AdvCloseRecordingPrompt()
{
    global advRecordPromptHwnd

    Gui, AdvRecordPrompt:Destroy
    advRecordPromptHwnd := 0
}

AdvCancelRecording()
{
    global advRecordingActive
    global advRecordedActions
    global advRecordedTextBuffer
    global advDragRecordActive

    advRecordingActive := false
    advRecordedActions := []
    advRecordedTextBuffer := ""
    advDragRecordActive := false

    SetTimer, AdvMonitorKeysLabel, 100
    SetTimer, AdvMonitorTypingLabel, Off

    AdvCloseRecordingPrompt()
    ToolTip, Recording Cancelled
    SetTimer, AdvRemoveToolTipLabel, -1200
}

AdvFlushRecordedText()
{
    global advRecordedTextBuffer
    global advRecordedActions

    if (Trim(advRecordedTextBuffer) = "")
        return

    advRecordedActions.Push(advRecordedTextBuffer)

    advRecordedTextBuffer := ""
}

AdvFinishRecording()
{
    global advRecordingActive
    global advRecordedActions
    global advRecordInsertIndex
    global advNavSteps

    AdvFlushRecordedText()

    advRecordingActive := false
    AdvCloseRecordingPrompt()

    SetTimer, AdvMonitorKeysLabel, 100
    SetTimer, AdvMonitorTypingLabel, Off

    AdvNavSyncFromFields()

    newSteps := []

    Loop, % advNavSteps.Length()
    {
        currentValue := Trim(advNavSteps[A_Index])

        ; blank armed step -> replace it
        if (A_Index = advRecordInsertIndex && currentValue = "")
        {
            for actionIdx, action in advRecordedActions
                newSteps.Push(action)

            continue
        }

        newSteps.Push(advNavSteps[A_Index])

        ; populated step -> insert after it
        if (A_Index = advRecordInsertIndex)
        {
            for actionIdx, action in advRecordedActions
                newSteps.Push(action)
        }
    }

    advNavSteps := newSteps

    AdvNavBuild()

    ToolTip, Recording Inserted
    SetTimer, AdvRemoveToolTipLabel, -1500
}

AdvOnLButtonUp()
{
    global advRecordingActive
    global advRecordedActions
    global advDragRecordActive
    global advDragRecordStartX
    global advDragRecordStartY
    global advLastRecordClickTime

    ; Do not record either button clicks or title-bar dragging on the prompt.
    if (WinActive("Recording Controls"))
        return

    if (!advRecordingActive)
        return

    MouseGetPos, mx, my

    if (advDragRecordActive)
    {
        distance := Abs(mx - advDragRecordStartX) + Abs(my - advDragRecordStartY)

        if (distance > 15)
        {
            ; commit any text typed before the drag so the order stays correct
            AdvFlushRecordedText()

            advRecordedActions.Push(advDragRecordStartX . "," . advDragRecordStartY . " drag")
            advRecordedActions.Push(mx . "," . my . " dragend")

            advDragRecordActive := false
            return
        }

        advDragRecordActive := false
    }

    now := A_TickCount

    if (advLastRecordClickTime != "" && now - advLastRecordClickTime < 350)
    {
        advRecordedActions.Pop()
        advRecordedActions.Push(mx . "," . my . " dc")

        advLastRecordClickTime := 0
    }
    else
    {
        AdvFlushRecordedText()

        advRecordedActions.Push(mx . "," . my)

        advLastRecordClickTime := now
    }
}

AdvOnEnter()
{
    global advRecordingActive
    global advRecordedActions

    if (!advRecordingActive)
        return

    AdvFlushRecordedText()

    advRecordedActions.Push("enter")
}

AdvOnWheel(direction)
{
    global advRecordingActive
    global advRecordedActions

    if (!advRecordingActive)
        return

    AdvFlushRecordedText()

    lastIndex := advRecordedActions.Length()

    if (direction > 0)
    {
        if (lastIndex > 0 && RegExMatch(advRecordedActions[lastIndex], "^scroll\s+(\d+)$", wm))
            advRecordedActions[lastIndex] := "scroll " . (wm1 + 1)
        else
            advRecordedActions.Push("scroll 1")
    }
    else
    {
        if (lastIndex > 0 && RegExMatch(advRecordedActions[lastIndex], "^scroll\s+(-\d+)$", wm))
            advRecordedActions[lastIndex] := "scroll " . (wm1 - 1)
        else
            advRecordedActions.Push("scroll -1")
    }
}

AdvMonitorTyping()
{
    global advRecordingActive
    global advRecordedTextBuffer
    global advTypingState

    if (!advRecordingActive)
        return

    ; don't treat Ctrl/Alt combos as text
    if (GetKeyState("Ctrl", "P") || GetKeyState("Alt", "P"))
        return

    Loop, 26
    {
        letterKey := Chr(64 + A_Index)

        if (GetKeyState(letterKey, "P"))
        {
            if (!advTypingState[letterKey])
            {
                isUpper := GetKeyState("Shift", "P")

                if (GetKeyState("CapsLock", "T"))
                    isUpper := !isUpper

                if (isUpper)
                    advRecordedTextBuffer .= letterKey
                else
                {
                    StringLower, lowerKey, letterKey
                    advRecordedTextBuffer .= lowerKey
                }

                advTypingState[letterKey] := true
            }
        }
        else
            advTypingState[letterKey] := false
    }

    Loop, 10
    {
        digitKey := Mod(A_Index, 10)
        stateKey := "num" . digitKey

        if (GetKeyState(digitKey, "P"))
        {
            if (!advTypingState[stateKey])
            {
                advRecordedTextBuffer .= digitKey
                advTypingState[stateKey] := true
            }
        }
        else
            advTypingState[stateKey] := false
    }

    ; spacebar
    if (GetKeyState("Space", "P"))
    {
        if (!advTypingState["space"])
        {
            advRecordedTextBuffer .= " "
            advTypingState["space"] := true
        }
    }
    else
        advTypingState["space"] := false

    ; slash
    if (GetKeyState("/", "P"))
    {
        if (!advTypingState["slash"])
        {
            if (GetKeyState("Shift", "P"))
                advRecordedTextBuffer .= "?"
            else
                advRecordedTextBuffer .= "/"

            advTypingState["slash"] := true
        }
    }
    else
        advTypingState["slash"] := false
}

; Watches physical keys. While recording, key presses become steps.
; While a step field has focus, a key press fills that field in.
AdvMonitorKeys()
{
    global advNavControls
    global advRecordingActive
    global advRecordedActions
    global advKeyWatchList
    global advKeyWatchState

    ControlGetFocus, focusedControl, A
    ControlGet, focusedHwnd, Hwnd,, %focusedControl%, A

    isNavField := false
    activeFieldHwnd := 0

    for index, navHwnd in advNavControls
    {
        if (focusedHwnd = navHwnd)
        {
            isNavField := true
            activeFieldHwnd := navHwnd
            break
        }
    }

    captureFieldActive := (!advRecordingActive && isNavField)

    if (!advRecordingActive && !captureFieldActive)
    {
        for watchIndex, watchKey in advKeyWatchList
            advKeyWatchState[watchKey] := GetKeyState(watchKey, "P")

        return
    }

    hasCtrl := GetKeyState("Ctrl", "P")
    hasAlt := GetKeyState("Alt", "P")
    hasShift := GetKeyState("Shift", "P")

    for watchIndex, keyName in advKeyWatchList
    {
        isDown := GetKeyState(keyName, "P")

        if (!isDown)
        {
            advKeyWatchState[keyName] := false
            continue
        }

        if (advKeyWatchState[keyName])
            continue

        advKeyWatchState[keyName] := true

        ; normal editing keys behave like ordinary text-field editing
        if (captureFieldActive)
        {
            if (keyName = "Backspace" || keyName = "Delete"
                || keyName = "Home" || keyName = "End"
                || keyName = "Tab" || keyName = "Esc"
                || keyName = "Enter")
                continue

            ; Ctrl+A/C/V/X/Z/Y are standard edit operations
            if (hasCtrl && RegExMatch(keyName, "i)^[ACVXYZ]$"))
                continue
        }

        ; a bare Space press is ordinary text entry
        if (captureFieldActive && keyName = "Space"
            && !(hasCtrl || hasAlt || hasShift))
            continue

        ; ordinary letters/digits are normal typing
        isPlainTextKey := RegExMatch(keyName, "i)^[A-Z0-9]$")

        if (captureFieldActive && isPlainTextKey && !(hasCtrl || hasAlt))
            continue

        ; bare modifier presses are not actions
        if (keyName = "Ctrl" || keyName = "Alt" || keyName = "Shift"
            || keyName = "LWin" || keyName = "RWin")
            continue

        combo := FormatRecordedKey(keyName, hasCtrl, hasAlt, hasShift)

        if (isNavField && !advRecordingActive)
        {
            ControlSetText,, %combo%, ahk_id %activeFieldHwnd%
            ControlSend,, {End}, ahk_id %activeFieldHwnd%
        }
        else if (advRecordingActive)
        {
            ; Plain letters and digits (with or without Shift) are already captured
            ; as typed text. Ctrl/Alt combinations remain actions.
            if (RegExMatch(keyName, "i)^[A-Z0-9]$") && !(hasCtrl || hasAlt))
                continue

            ; Tab is only recorded here (there is no separate Tab hotkey).
            AdvFlushRecordedText()
            advRecordedActions.Push(combo)
        }
    }
}

; Media keys arrive as WM_APPCOMMAND rather than as ordinary key states.
AdvHandleMediaAppCommand(wParam, lParam, msg, hwnd)
{
    command := (lParam >> 16) & 0x7FF

    static commands := {1:"Browser_Back", 2:"Browser_Forward"
        , 8:"Volume_Mute", 9:"Volume_Down", 10:"Volume_Up"
        , 11:"Media_Next", 12:"Media_Prev", 13:"Media_Stop"
        , 14:"Media_Play_Pause"}

    if (!commands.HasKey(command))
        return

    if (AdvCaptureSpecialKey(commands[command]))
        return 1
}

AdvCaptureSpecialKey(keyName)
{
    global advNavControls
    global advRecordingActive
    global advRecordedActions

    ControlGetFocus, focusedControl, A
    ControlGet, focusedHwnd, Hwnd,, %focusedControl%, A

    isNavField := false
    activeFieldHwnd := 0

    for index, navHwnd in advNavControls
    {
        if (focusedHwnd = navHwnd)
        {
            isNavField := true
            activeFieldHwnd := navHwnd
            break
        }
    }

    if (!advRecordingActive && !isNavField)
        return false

    hasCtrl := GetKeyState("Ctrl", "P")
    hasAlt := GetKeyState("Alt", "P")
    hasShift := GetKeyState("Shift", "P")

    combo := FormatRecordedKey(keyName, hasCtrl, hasAlt, hasShift)

    if (advRecordingActive)
    {
        AdvFlushRecordedText()
        advRecordedActions.Push(combo)
    }
    else
    {
        ControlSetText,, %combo%, ahk_id %activeFieldHwnd%
        ControlSend,, {End}, ahk_id %activeFieldHwnd%
    }

    return true
}


; ============================================================
; HOTKEYS FOR THE EDITOR AND THE RECORDER
; Each one is only active in the situation it is for, so the
; rest of the time the keyboard and mouse behave normally.
; ============================================================

; Armed coordinate capture: the next click anywhere fills the field.
#If (advArmedField != "")

LButton::
    AdvCaptureCoordinate()
return

; Right-click on a step field in the editor shows the presets menu.
#If WinActive("Advanced Navigation")

RButton::
    AdvShowFieldMenu()
return

; While the editor is open: track which step was clicked / start drag detection.
#If (advNavOpen)

~LButton::
    AdvOnLButtonDown()
return

#If (advRecordingActive)

~LButton Up::
    AdvOnLButtonUp()
return

~Enter::
    AdvOnEnter()
return

~WheelDown::
    AdvOnWheel(1)
return

~WheelUp::
    AdvOnWheel(-1)
return

; While a routine is running, F3 cancels it.
#If (advNavRunning)

F3::
    AdvCancelRun("Navigation Cancelled")
return

#If


; ############################################################
; REARRANGE BUTTONS BY DRAGGING
; While a Button Settings window is open, drag one button in the
; main menu (or one child button in a group pop-out) onto another.
; Dropping in the center swaps; dropping near the top/bottom edge or
; in the gap before/after a button inserts the dragged button there.
; The change is shown right away, but is only written to buttons.txt
; when Save is clicked in Button Settings. Cancel puts everything back.
; ############################################################

; The mouse hotkeys below are only active while a Button Settings window
; is open (and not while the Advanced Navigation editor has the mouse).
BtnDragModeActive()
{
    global advNavOpen

    if (advNavOpen)
        return false

    if (WinExist("Button Settings"))
        return true

    return false
}


; ============================================================
; PENDING ORDER
; buttonOrderPerm[slot] = which button (by its original line number in
; buttons.txt) currently sits in that slot. Empty = nothing moved yet.
; ============================================================

BtnOrderInit()
{
    global buttonOrderPerm
    global lineArray

    if (IsObject(buttonOrderPerm) && buttonOrderPerm.Length() > 0)
        return

    buttonOrderPerm := []

    Loop % lineArray.MaxIndex()
        buttonOrderPerm.Push(A_Index)
}

BtnOrderDirty()
{
    global buttonOrderPerm

    if (!IsObject(buttonOrderPerm))
        return false

    Loop % buttonOrderPerm.Length()
    {
        if (buttonOrderPerm[A_Index] != A_Index)
            return true
    }

    return false
}

; Which button is in this slot (used so a freshly opened group pop-out
; already shows any order that has not been saved yet).
BtnContentAtSlot(slot)
{
    global buttonOrderPerm

    if (IsObject(buttonOrderPerm) && slot <= buttonOrderPerm.Length() && buttonOrderPerm[slot])
        return buttonOrderPerm[slot]

    return slot
}

; Swap two buttons (by original line number): update the pending order and
; move the two controls on screen.
BtnSwapContents(a, b)
{
    global buttonOrderPerm

    BtnOrderInit()

    slotA := 0
    slotB := 0

    Loop % buttonOrderPerm.Length()
    {
        if (buttonOrderPerm[A_Index] = a)
            slotA := A_Index
        else if (buttonOrderPerm[A_Index] = b)
            slotB := A_Index
    }

    if (!slotA || !slotB)
        return

    buttonOrderPerm[slotA] := b
    buttonOrderPerm[slotB] := a

    hwndA := BtnFindHwnd(a)
    hwndB := BtnFindHwnd(b)

    if (hwndA && hwndB)
        BtnSwapVisual(hwndA, hwndB)
}

; Put every button back where it was (Cancel / closing Button Settings).
; Move a button to an insertion point rather than swapping it.
; beforeTarget=true inserts immediately before target; false inserts after.
BtnMoveContents(sourceIndex, targetIndex, beforeTarget := true, context := "main")
{
    global buttonOrderPerm
    global btnIndexHwnd
    global groupChildHwndMap
    global buttonGroupParents

    BtnOrderInit()

    ; Build the currently visible sequence for this menu only. This is
    ; important because group children are not displayed in the main menu,
    ; and ordinary buttons are not displayed in a group pop-out.
    visible := []

    Loop % buttonOrderPerm.Length()
    {
        idx := buttonOrderPerm[A_Index]
        hwnd := 0

        if (context = "main" && btnIndexHwnd.HasKey(idx))
            hwnd := btnIndexHwnd[idx]
        else if (context = "group")
        {
            for childHwnd, childIndex in groupChildHwndMap
            {
                if (childIndex = idx && !buttonGroupParents[idx])
                {
                    hwnd := childHwnd + 0
                    break
                }
            }
        }

        if (hwnd && DllCall("IsWindowVisible", "ptr", hwnd))
            visible.Push(idx)
    }

    sourcePosition := 0
    targetPosition := 0

    Loop % visible.Length()
    {
        if (visible[A_Index] = sourceIndex)
            sourcePosition := A_Index
        if (visible[A_Index] = targetIndex)
            targetPosition := A_Index
    }

    if (!sourcePosition || !targetPosition || sourcePosition = targetPosition)
        return

    destinationPosition := targetPosition
    if (!beforeTarget)
        destinationPosition++

    if (sourcePosition < destinationPosition)
        destinationPosition--

    if (sourcePosition = destinationPosition)
        return

    ; Adjacent swaps preserve hidden buttons in their own file slots while
    ; shifting only the buttons visible in the menu being rearranged.
    while (sourcePosition < destinationPosition)
    {
        a := visible[sourcePosition]
        b := visible[sourcePosition + 1]
        BtnSwapContents(a, b)
        visible[sourcePosition] := b
        visible[sourcePosition + 1] := a
        sourcePosition++
    }

    while (sourcePosition > destinationPosition)
    {
        a := visible[sourcePosition]
        b := visible[sourcePosition - 1]
        BtnSwapContents(a, b)
        visible[sourcePosition] := b
        visible[sourcePosition - 1] := a
        sourcePosition--
    }
}

BtnOrderRevert()
{
    global buttonOrderPerm

    BtnDragReset()

    if (!BtnOrderDirty())
    {
        buttonOrderPerm := []
        return
    }

    Loop % buttonOrderPerm.Length()
    {
        slot := A_Index
        content := buttonOrderPerm[slot]

        if (content != slot)
            BtnSwapContents(content, slot)
    }

    buttonOrderPerm := []
}

; Find the on-screen control for a button.
BtnFindHwnd(idx)
{
    global btnIndexHwnd
    global groupChildHwndMap

    if (btnIndexHwnd.HasKey(idx))
        return btnIndexHwnd[idx]

    for childHwnd, childIndex in groupChildHwndMap
    {
        if (childIndex = idx && DllCall("IsWindow", "ptr", childHwnd))
            return childHwnd + 0
    }

    return 0
}


; ============================================================
; WRITE THE NEW ORDER TO buttons.txt
; Call this after the normal Save has written the file and just before
; reloading. deletedContent is the original line number of a button that
; was just removed from the file (0 if none). Returns true if the order
; was changed.
; ============================================================

ApplyButtonOrderToFile(deletedContent := 0)
{
    global textFilePath
    global lineArray
    global buttonOrderPerm

    if (!BtnOrderDirty())
        return false

    FileRead, fileText, %textFilePath%

    if (ErrorLevel)
        return false

    lines := StrSplit(fileText, "`n")

    Loop % lines.Length()
        lines[A_Index] := RTrim(lines[A_Index], "`r")

    domain := buttonOrderPerm.Length()

    newLines := []

    Loop % lines.Length()
        newLines.Push(lines[A_Index])

    if (deletedContent > 0 && deletedContent <= domain)
    {
        ; The file no longer has the deleted button's line, so every line
        ; after it has moved up by one.
        deletedSlot := 0

        Loop % domain
        {
            if (buttonOrderPerm[A_Index] = deletedContent)
            {
                deletedSlot := A_Index
                break
            }
        }

        Loop % domain - 1
        {
            position := A_Index

            sourceSlot := position
            if (position >= deletedSlot)
                sourceSlot := position + 1

            sourceContent := buttonOrderPerm[sourceSlot]

            if (sourceContent > deletedContent)
                sourceContent--

            newLines[position] := lines[sourceContent]
        }
    }
    else
    {
        Loop % domain
            newLines[A_Index] := lines[buttonOrderPerm[A_Index]]
    }

    lineArray := newLines

    WriteLineArrayToFile()

    buttonOrderPerm := []

    return true
}


; ============================================================
; MOVING THE CONTROLS
; ============================================================

; A control's position inside its parent window.
BtnGetRectInParent(hwnd, ByRef x, ByRef y, ByRef w, ByRef h)
{
    parent := DllCall("GetParent", "ptr", hwnd, "ptr")

    VarSetCapacity(rect, 16, 0)
    DllCall("GetWindowRect", "ptr", hwnd, "ptr", &rect)

    left := NumGet(rect, 0, "int")
    top := NumGet(rect, 4, "int")
    right := NumGet(rect, 8, "int")
    bottom := NumGet(rect, 12, "int")

    VarSetCapacity(pt, 8, 0)
    NumPut(left, pt, 0, "int")
    NumPut(top, pt, 4, "int")
    DllCall("ScreenToClient", "ptr", parent, "ptr", &pt)

    x := NumGet(pt, 0, "int")
    y := NumGet(pt, 4, "int")
    w := right - left
    h := bottom - top
}

BtnSetRectInParent(hwnd, x, y, w, h)
{
    ; SWP_NOZORDER (0x4) | SWP_NOACTIVATE (0x10)
    DllCall("SetWindowPos", "ptr", hwnd, "ptr", 0, "int", x, "int", y, "int", w, "int", h, "uint", 0x14)
}

; Exchange the on-screen places of two controls. Each keeps its own size, and
; a group parent's "Group N" label travels with it.
BtnSwapVisual(hwndA, hwndB)
{
    global btnGroupLabelHwnd

    BtnGetRectInParent(hwndA, ax, ay, aw, ah)
    BtnGetRectInParent(hwndB, bx, by, bw, bh)

    BtnSetRectInParent(hwndA, bx, by, aw, ah)
    BtnSetRectInParent(hwndB, ax, ay, bw, bh)

    keyA := hwndA + 0
    keyB := hwndB + 0

    if (btnGroupLabelHwnd.HasKey(keyA))
    {
        labelHwnd := btnGroupLabelHwnd[keyA]
        BtnGetRectInParent(labelHwnd, lx, ly, lw, lh)
        BtnSetRectInParent(labelHwnd, bx + 145, by, lw, lh)
    }

    if (btnGroupLabelHwnd.HasKey(keyB))
    {
        labelHwnd := btnGroupLabelHwnd[keyB]
        BtnGetRectInParent(labelHwnd, lx, ly, lw, lh)
        BtnSetRectInParent(labelHwnd, ax + 145, ay, lw, lh)
    }

    parent := DllCall("GetParent", "ptr", hwndA, "ptr")
    DllCall("InvalidateRect", "ptr", parent, "ptr", 0, "int", 1)
}


; ============================================================
; FINDING THE BUTTON UNDER THE MOUSE
; Uses the buttons' screen rectangles rather than "the window under
; the mouse", so the highlight overlays can never get in the way.
; strict = also require that the button's window is the one on top at
; that point (so a window covering the menu is respected).
; ============================================================

BtnHitTest(mx, my, strict)
{
    global btnIndexHwnd
    global groupChildHwndMap
    global buttonGroupParents

    underWin := 0

    if (strict)
    {
        MouseGetPos,,, underWinText
        underWin := underWinText + 0
    }

    for idx, controlHwnd in btnIndexHwnd
    {
        if (BtnPointInControl(controlHwnd, mx, my, underWin, strict))
            return {idx: idx, hwnd: controlHwnd, ctx: "main"}
    }

    for childHwnd, childIndex in groupChildHwndMap
    {
        ; the group's parent button is not movable inside its own pop-out
        if (buttonGroupParents[childIndex])
            continue

        if (BtnPointInControl(childHwnd, mx, my, underWin, strict))
            return {idx: childIndex, hwnd: childHwnd + 0, ctx: "group"}
    }

    return ""
}

BtnPointInControl(controlHwnd, mx, my, underWin, strict)
{
    if (!DllCall("IsWindowVisible", "ptr", controlHwnd))
        return false

    if (strict)
    {
        rootWin := DllCall("GetAncestor", "ptr", controlHwnd, "uint", 2, "ptr")

        if (rootWin != underWin)
            return false
    }

    VarSetCapacity(rect, 16, 0)

    if (!DllCall("GetWindowRect", "ptr", controlHwnd, "ptr", &rect))
        return false

    left := NumGet(rect, 0, "int")
    top := NumGet(rect, 4, "int")
    right := NumGet(rect, 8, "int")
    bottom := NumGet(rect, 12, "int")

    return (mx >= left && mx < right && my >= top && my < bottom)
}

; Pick the nearest same-context button as the drop target. Center drops swap;
; top/bottom edge drops and whitespace drops insert before/after.
BtnGetDropTarget(mx, my, context, sourceIndex)
{
    global btnIndexHwnd
    global groupChildHwndMap
    global buttonGroupParents

    best := ""
    bestDistance := ""
    bestInside := false

    if (context = "main")
    {
        for idx, hwnd in btnIndexHwnd
        {
            if (idx = sourceIndex || !DllCall("IsWindowVisible", "ptr", hwnd))
                continue
            candidate := BtnDropCandidate(hwnd, idx, mx, my)
            if (!IsObject(candidate))
                continue
            if (candidate.inside)
            {
                if (!bestInside || candidate.distance < bestDistance)
                {
                    best := candidate
                    bestDistance := candidate.distance
                    bestInside := true
                }
            }
            else if (!bestInside && (bestDistance = "" || candidate.distance < bestDistance))
            {
                best := candidate
                bestDistance := candidate.distance
            }
        }
    }
    else if (context = "group")
    {
        for hwnd, idx in groupChildHwndMap
        {
            if (idx = sourceIndex || buttonGroupParents[idx] || !DllCall("IsWindowVisible", "ptr", hwnd))
                continue
            candidate := BtnDropCandidate(hwnd + 0, idx, mx, my)
            if (!IsObject(candidate))
                continue
            if (candidate.inside)
            {
                if (!bestInside || candidate.distance < bestDistance)
                {
                    best := candidate
                    bestDistance := candidate.distance
                    bestInside := true
                }
            }
            else if (!bestInside && (bestDistance = "" || candidate.distance < bestDistance))
            {
                best := candidate
                bestDistance := candidate.distance
            }
        }
    }

    if (!IsObject(best))
        return ""

    ; In the blank area immediately below the final menu button, append.
    lastIdx := BtnLastVisibleIndex(context)
    if (lastIdx)
    {
        lastHwnd := BtnFindHwnd(lastIdx)
        if (lastHwnd)
        {
            VarSetCapacity(lastRect, 16, 0)
            if (DllCall("GetWindowRect", "ptr", lastHwnd, "ptr", &lastRect))
            {
                lastBottom := NumGet(lastRect, 12, "int")
                lastLeft := NumGet(lastRect, 0, "int")
                lastRight := NumGet(lastRect, 8, "int")
                if (my > lastBottom && mx >= lastLeft - 30 && mx <= lastRight + 30)
                    return {idx: lastIdx, hwnd: lastHwnd, distance: 0
                        , inside: false, mode: "insert", before: 0}
            }
        }
    }

    return best
}


BtnLastVisibleIndex(context)
{
    global buttonOrderPerm
    global btnIndexHwnd
    global groupChildHwndMap
    global buttonGroupParents

    BtnOrderInit()
    lastIndex := 0

    Loop % buttonOrderPerm.Length()
    {
        idx := buttonOrderPerm[A_Index]
        hwnd := 0

        if (context = "main" && btnIndexHwnd.HasKey(idx))
            hwnd := btnIndexHwnd[idx]
        else if (context = "group")
        {
            for childHwnd, childIndex in groupChildHwndMap
            {
                if (childIndex = idx && !buttonGroupParents[idx])
                {
                    hwnd := childHwnd + 0
                    break
                }
            }
        }

        if (hwnd && DllCall("IsWindowVisible", "ptr", hwnd))
            lastIndex := idx
    }

    return lastIndex
}


BtnDropCandidate(hwnd, idx, mx, my)
{
    VarSetCapacity(rect, 16, 0)
    if (!DllCall("GetWindowRect", "ptr", hwnd, "ptr", &rect))
        return ""

    left := NumGet(rect, 0, "int")
    top := NumGet(rect, 4, "int")
    right := NumGet(rect, 8, "int")
    bottom := NumGet(rect, 12, "int")
    centerY := (top + bottom) / 2

    dx := (mx < left) ? left - mx : ((mx > right) ? mx - right : 0)
    dy := (my < top) ? top - my : ((my > bottom) ? my - bottom : 0)
    distance := (dx * dx) + (dy * dy)
    inside := (dx = 0 && dy = 0)
    relativeY := (my - top) / (bottom - top)

    if (inside && relativeY >= 0.25 && relativeY <= 0.75)
        mode := "swap"
    else
    {
        mode := "insert"
        before := (my < centerY) ? 1 : 0
    }

    if (!inside)
    {
        mode := "insert"
        before := (my < centerY) ? 1 : 0
    }

    return {idx: idx, hwnd: hwnd, distance: distance, inside: inside
        , mode: mode, before: before}
}


BtnNameFor(idx)
{
    global buttonDisplayNames

    nameText := buttonDisplayNames[idx]

    if (nameText = "")
        nameText := "button " . idx

    return nameText
}


; ============================================================
; DRAGGING
; ============================================================

BtnDragStart()
{
    global btnDragSrc
    global btnDragActive
    global btnDragStartX
    global btnDragStartY

    btnDragSrc := ""
    btnDragActive := false

    MouseGetPos, mx, my

    hit := BtnHitTest(mx, my, true)

    if (!IsObject(hit))
        return

    btnDragSrc := hit
    btnDragStartX := mx
    btnDragStartY := my

    SetTimer, BtnDragTimerLabel, 30
}

; Runs while the left button is held after pressing on a button.
BtnDragTick()
{
    global btnDragSrc
    global btnDragActive
    global btnDragStartX
    global btnDragStartY

    if (!IsObject(btnDragSrc))
    {
        SetTimer, BtnDragTimerLabel, Off
        return
    }

    if (!GetKeyState("LButton", "P"))
    {
        BtnDragReset()
        return
    }

    MouseGetPos, mx, my

    if (!btnDragActive)
    {
        if (Abs(mx - btnDragStartX) + Abs(my - btnDragStartY) < 10)
            return

        btnDragActive := true
        BtnOverlayShow("BtnDragSrc", "FFAA00", btnDragSrc.hwnd)
    }

    drop := BtnGetDropTarget(mx, my, btnDragSrc.ctx, btnDragSrc.idx)

    if (IsObject(drop))
    {
        if (drop.mode = "swap")
        {
            BtnOverlayShow("BtnDragDst", "44FF44", drop.hwnd)
            tipText := "Swap  " . BtnNameFor(btnDragSrc.idx) . "  <->  " . BtnNameFor(drop.idx)
        }
        else
        {
            BtnOverlayShow("BtnDragDst", "44AAFF", drop.hwnd)
            actionText := drop.before ? "Insert after " : "Insert before "
            tipText := actionText . BtnNameFor(drop.idx)
        }
    }
    else
    {
        BtnOverlayHide("BtnDragDst")
        tipText := "Moving  " . BtnNameFor(btnDragSrc.idx) . "`nDrop on a button to swap or insert"
    }

    CoordMode, ToolTip, Screen
    ToolTip, %tipText%, % mx + 18, % my + 18, 3
}


BtnDragEnd()
{
    global btnDragSrc
    global btnDragActive
    global btnPendingA
    global btnPendingB
    global btnPendingMode
    global btnPendingBefore
    global btnPendingContext

    if (!IsObject(btnDragSrc))
        return

    src := btnDragSrc
    wasDragging := btnDragActive
    BtnDragReset()

    if (!wasDragging)
        return

    MouseGetPos, mx, my
    drop := BtnGetDropTarget(mx, my, src.ctx, src.idx)

    if (!IsObject(drop))
        return

    btnPendingA := src.idx
    btnPendingB := drop.idx
    btnPendingMode := drop.mode
    btnPendingBefore := drop.before ? 1 : 0
    btnPendingContext := src.ctx

    SetTimer, BtnDragApplyLabel, -80
}


BtnApplyPendingSwap()
{
    global btnPendingA
    global btnPendingB
    global btnPendingMode
    global btnPendingBefore
    global btnPendingContext

    if (!btnPendingA || !btnPendingB)
        return

    a := btnPendingA
    b := btnPendingB
    mode := btnPendingMode
    before := btnPendingBefore
    context := btnPendingContext

    btnPendingA := 0
    btnPendingB := 0
    btnPendingMode := ""
    btnPendingBefore := 0
    btnPendingContext := ""

    if (!BtnDragModeActive())
        return

    if (mode = "insert")
        BtnMoveContents(a, b, before, context)
    else if (a != b)
        BtnSwapContents(a, b)
}


BtnDragReset()
{
    global btnDragSrc
    global btnDragActive

    SetTimer, BtnDragTimerLabel, Off

    btnDragSrc := ""
    btnDragActive := false

    BtnOverlayHide("BtnDragSrc")
    BtnOverlayHide("BtnDragDst")

    ToolTip,,,, 3
}


; ============================================================
; HIGHLIGHT OVERLAYS (click-through, never take focus)
; ============================================================

BtnOverlayShow(overlayName, colorHex, controlHwnd)
{
    global btnOverlayCreated

    VarSetCapacity(rect, 16, 0)

    if (!DllCall("GetWindowRect", "ptr", controlHwnd, "ptr", &rect))
        return

    x := NumGet(rect, 0, "int")
    y := NumGet(rect, 4, "int")
    w := NumGet(rect, 8, "int") - x
    h := NumGet(rect, 12, "int") - y

    if (!btnOverlayCreated.HasKey(overlayName))
    {
        Gui, %overlayName%:New, +AlwaysOnTop -Caption +ToolWindow +E0x20 +E0x08000000 +LastFound
        Gui, %overlayName%:Color, %colorHex%
        WinSet, Transparent, 110

        btnOverlayCreated[overlayName] := true
    }

    Gui, %overlayName%:Show, x%x% y%y% w%w% h%h% NA
}

BtnOverlayHide(overlayName)
{
    global btnOverlayCreated

    if (btnOverlayCreated.HasKey(overlayName))
        Gui, %overlayName%:Hide
}


; ============================================================
; LABEL STUBS (timers only call functions)
; ============================================================

BtnDragTimerLabel:
    BtnDragTick()
return

BtnDragApplyLabel:
    BtnApplyPendingSwap()
return


; ============================================================
; HOTKEYS: only active while Button Settings is open
; ============================================================

#If BtnDragModeActive()

~LButton::
    BtnDragStart()
return

~LButton Up::
    BtnDragEnd()
return

#If


; ############################################################
; MENU POSITION
; ############################################################

; Where should the menu open? Where it was last left, if that spot is still
; on a connected monitor. Otherwise near the top-left of the primary monitor.
ResolveMenuStartPosition(ByRef x, ByRef y, w, h)
{
    if (RegExMatch(x, "^-?\d+$") && RegExMatch(y, "^-?\d+$"))
    {
        centerX := x + (w // 2)
        centerY := y + (h // 2)

        SysGet, monitorCount, MonitorCount

        Loop, %monitorCount%
        {
            SysGet, area, MonitorWorkArea, %A_Index%

            if (centerX >= areaLeft && centerX < areaRight && centerY >= areaTop && centerY < areaBottom)
            {
                ; keep the whole menu on that monitor
                if (x + w > areaRight)
                    x := areaRight - w
                if (x < areaLeft)
                    x := areaLeft
                if (y + h > areaBottom)
                    y := areaBottom - h
                if (y < areaTop)
                    y := areaTop

                return
            }
        }
    }

    SysGet, primaryMonitor, MonitorPrimary
    SysGet, area, MonitorWorkArea, %primaryMonitor%

    x := areaLeft + 100
    y := areaTop + 100

    if (x + w > areaRight)
        x := areaRight - w
    if (x < areaLeft)
        x := areaLeft
    if (y + h > areaBottom)
        y := areaBottom - h
    if (y < areaTop)
        y := areaTop
}

SaveMenuPosition()
{
    global mainGuiHwnd
    global textFilePath
    global savedMenuX
    global savedMenuY
    global lineArray

    if (!mainGuiHwnd || !WinExist("ahk_id " . mainGuiHwnd))
        return

    WinGet, menuState, MinMax, ahk_id %mainGuiHwnd%
    if (menuState = -1)
        return

    WinGetPos, menuX, menuY,,, ahk_id %mainGuiHwnd%
    if (menuX = "" || menuY = "" || menuX < -30000 || menuY < -30000)
        return

    if (menuX = savedMenuX && menuY = savedMenuY)
        return

    FileRead, currentContent, %textFilePath%
    if (ErrorLevel)
        return

    lines := StrSplit(currentContent, "`n")
    output := ""
    inSettings := false
    foundSettings := false
    foundX := false
    foundY := false

    Loop % lines.MaxIndex()
    {
        line := RTrim(lines[A_Index], "`r")
        trimmed := Trim(line)
        StringLower, lowerLine, trimmed

        if (lowerLine = "[hotkey settings]")
        {
            inSettings := true
            foundSettings := true
        }
        else if (SubStr(trimmed, 1, 1) = "[")
            inSettings := false

        ; Remove stale coordinate entries outside the settings section.
        if (!inSettings && RegExMatch(trimmed, "i)^Last[XY]\s*="))
            continue

        if (inSettings)
        {
            if (RegExMatch(trimmed, "i)^LastX\s*="))
            {
                line := "LastX=" menuX
                foundX := true
            }
            else if (RegExMatch(trimmed, "i)^LastY\s*="))
            {
                line := "LastY=" menuY
                foundY := true
            }
        }

        if (output != "")
            output .= "`r`n"
        output .= line
    }

    if (!foundSettings)
    {
        if (output != "")
            output .= "`r`n`r`n"
        output .= "[Hotkey Settings]"
    }

    if (!foundX)
    {
        if (output != "")
            output .= "`r`n"
        output .= "LastX=" menuX
    }
    if (!foundY)
    {
        if (output != "")
            output .= "`r`n"
        output .= "LastY=" menuY
    }

    FileDelete, %textFilePath%
    FileAppend, %output%, %textFilePath%
    if (ErrorLevel)
        return

    savedMenuX := menuX
    savedMenuY := menuY
    lineArray := StrSplit(output, "`n")
}

SaveMenuPositionOnExit(exitReason, exitCode)
{
    SaveMenuPosition()
}

SaveMenuPositionTimerLabel:
    SaveMenuPosition()
return
