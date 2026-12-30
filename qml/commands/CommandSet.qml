// Every command, by the name the menus use.
import QtQuick 2.6

Item {
    id: all
    property var host: null

    readonly property var byName: ({
        "SYS": sysCommand,
        "HELP": helpCommand,
        "RETURN": returnCommand,
        "CANCEL": cancelCommand,
        "NO": noCommand,
        "YES": yesCommand,
        "BACKUP": backupCommand,
        "RESTORE": restoreCommand,
        "CONFIG YES": configYesCommand,
        "CONFIG NO": configNoCommand,
        "PHONE ONLY": phoneOnlyCommand,
        "FIND": findCommand,
        "NEW": newCommand,
        "IMPORT": importCommand,
        "EDIT": editCommand,
        "FAVORITE": favoriteCommand,
        "SYNC": syncCommand,
        "SETUP": setupCommand,
        "SAVE": saveCommand,
        "ADD": addCommand,
        "LOAD": loadCommand,
        "MARK ALL": chooseAllCommand,
        "MARK NONE": chooseNoneCommand,
        "EXPORT": exportCommand,
        "EXPORT ONE": exportOneCommand,
        "ALL": exportAllCommand,
        "SELECT": selectCommand,
        "EXPORT SELECTED": exportSelectedCommand,
        "REMOVE": removeCommand,
        "SAVE THEME": saveThemeCommand,
        "DROP THEME": dropThemeCommand,
        "RESET": resetCommand,
        "DELETE": deleteCommand,
        "SHOW ALL": showAllCommand,
        "LOG": logCommand,
        "BUG": bugCommand,
        "QR": qrCommand,
        "DIAG": diagCommand,
        "ABOUT": aboutCommand
    })

    SysCommand { id: sysCommand; host: all.host }
    HelpCommand { id: helpCommand; host: all.host }
    ReturnCommand { id: returnCommand; host: all.host }
    CancelCommand { id: cancelCommand; host: all.host }
    NoCommand { id: noCommand; host: all.host }
    YesCommand { id: yesCommand; host: all.host }
    BackupCommand { id: backupCommand; host: all.host }
    RestoreCommand { id: restoreCommand; host: all.host }
    ConfigYesCommand { id: configYesCommand; host: all.host }
    ConfigNoCommand { id: configNoCommand; host: all.host }
    PhoneOnlyCommand { id: phoneOnlyCommand; host: all.host }
    FindCommand { id: findCommand; host: all.host }
    NewCommand { id: newCommand; host: all.host }
    ImportCommand { id: importCommand; host: all.host }
    EditCommand { id: editCommand; host: all.host }
    FavoriteCommand { id: favoriteCommand; host: all.host }
    SyncCommand { id: syncCommand; host: all.host }
    SetupCommand { id: setupCommand; host: all.host }
    SaveCommand { id: saveCommand; host: all.host }
    AddCommand { id: addCommand; host: all.host }
    LoadCommand { id: loadCommand; host: all.host }
    ChooseAllCommand { id: chooseAllCommand; host: all.host }
    ChooseNoneCommand { id: chooseNoneCommand; host: all.host }
    ExportCommand { id: exportCommand; host: all.host }
    ExportOneCommand { id: exportOneCommand; host: all.host }
    ExportAllCommand { id: exportAllCommand; host: all.host }
    SelectCommand { id: selectCommand; host: all.host }
    ExportSelectedCommand { id: exportSelectedCommand; host: all.host }
    RemoveCommand { id: removeCommand; host: all.host }
    SaveThemeCommand { id: saveThemeCommand; host: all.host }
    DropThemeCommand { id: dropThemeCommand; host: all.host }
    ResetCommand { id: resetCommand; host: all.host }
    DeleteCommand { id: deleteCommand; host: all.host }
    ShowAllCommand { id: showAllCommand; host: all.host }
    LogCommand { id: logCommand; host: all.host }
    BugCommand { id: bugCommand; host: all.host }
    QrCommand { id: qrCommand; host: all.host }
    DiagCommand { id: diagCommand; host: all.host }
    AboutCommand { id: aboutCommand; host: all.host }
}
