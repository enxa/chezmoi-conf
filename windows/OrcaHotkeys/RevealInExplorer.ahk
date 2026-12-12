#Requires AutoHotkey v2.0
#SingleInstance Force

#HotIf WinActive("ahk_exe Orca.exe")
$!+r:: {
    orca := WinExist("A")
    ; Release the physical keys so sending Orca's shortcut is independent of timing.
    KeyWait "r"
    KeyWait "Alt"
    KeyWait "Shift"
    if !WinActive("ahk_id " orca)
        return

    try {
        saved := ClipboardAll()
        A_Clipboard := ""
        try {
            SendEvent "!+c"  ; Orca: Copy file path (Windows default).
            if !ClipWait(1) {
                Hint("Select a file in Orca's file tree first.")
                return
            }
            path := Trim(A_Clipboard, '"`r`n')
        } finally {
            A_Clipboard := saved
        }

        if InStr(path, "`n") || InStr(path, "`r") {
            Hint("Select just one file or folder.")
            return
        }
        if !RegExMatch(path, "i)^(?:[a-z]:\\|\\\\)") || !FileExist(path) {
            Hint("That path is not available in Windows Explorer.")
            return
        }
        Run('"' A_WinDir '\explorer.exe" /select,"' path '"')
    } catch Error as err {
        Hint("Could not reveal the file: " err.Message)
    }
}
#HotIf

Hint(message) {
    ToolTip(message)
    SetTimer(ToolTip, -2200)
}
