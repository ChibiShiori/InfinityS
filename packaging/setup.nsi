Unicode true
RequestExecutionLevel user
SetCompressor /SOLID lzma
SetCompressorDictSize 32
!include "MUI2.nsh"
!include "FileFunc.nsh"
!include "LogicLib.nsh"
!include "WinVer.nsh"
!include "x64.nsh"
!define KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\InfinityS"
!define MUI_ICON "${ICON}"
!define MUI_UNICON "${ICON}"
Name "InfinityS"
OutFile "${TARGET}"
InstallDir "$LOCALAPPDATA\Programs\InfinityS"
InstallDirRegKey HKCU "${KEY}" "InstallLocation"
VIProductVersion "${VERSION}.0"
VIAddVersionKey "ProductName" "InfinityS"
VIAddVersionKey "ProductVersion" "${VERSION}"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "FileDescription" "InfinityS — Windows network profiles and proxy client"
VIAddVersionKey "LegalCopyright" "InfinityS Contributors; see LICENSE and NOTICE.md"
ShowInstDetails show
ShowUninstDetails show
!insertmacro MUI_PAGE_WELCOME
!define MUI_DIRECTORYPAGE_TEXT_TOP "$(DirectoryHelp)"
!define MUI_PAGE_CUSTOMFUNCTION_LEAVE CheckInstallDirectory
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "SimpChinese"
!insertmacro MUI_LANGUAGE "English"
LangString DirectoryHelp ${LANG_SIMPCHINESE} "输入完整路径，或点击“浏览”选择可写的安装文件夹。$\r$\n升级时请保留原目录。选择新目录不会迁移已有配置。"
LangString DirectoryHelp ${LANG_ENGLISH} "Enter a full path or click Browse to choose a writable folder.$\r$\nKeep the existing folder to upgrade. Settings are not copied to a new folder."
LangString InvalidDirectory ${LANG_SIMPCHINESE} "安装路径无效或无法写入。请选择有写入权限的子文件夹。"
LangString InvalidDirectory ${LANG_ENGLISH} "The installation path is invalid or not writable. Choose a writable subfolder."
Var LocalOnly

!macro RejectDirectory code
  ; The interactive check runs on leaving the directory page. Allow a retry there.
  !ifndef __UNINSTALL__
    ${IfNot} ${Silent}
      Abort
    ${EndIf}
  !endif
  SetErrorLevel ${code}
  Quit
!macroend

!macro RequireClosed file
  ${If} ${FileExists} "$INSTDIR\${file}"
    ClearErrors
    FileOpen $0 "$INSTDIR\${file}" a
    ${If} ${Errors}
      MessageBox MB_ICONSTOP|MB_OK "请先从托盘完全退出 InfinityS，等待内核停止后再试。$\r$\nPlease exit InfinityS before continuing." /SD IDOK
      !insertmacro RejectDirectory 32
    ${EndIf}
    FileClose $0
  ${EndIf}
!macroend

!macro CheckSession
  SetShellVarContext current
  !insertmacro RequireClosed "v2rayN.exe"
  !insertmacro RequireClosed "TrafficGuard.exe"
  !insertmacro RequireClosed "AmazTool.exe"
  !insertmacro RequireClosed "bin\xray\xray.exe"
  !insertmacro RequireClosed "bin\sing_box\sing-box.exe"
  !insertmacro RequireClosed "bin\mihomo\mihomo.exe"
!macroend

Function .onInit
  ${IfNot} ${RunningX64}
  ${OrIfNot} ${AtLeastWin10}
    MessageBox MB_ICONSTOP|MB_OK "Windows 10 / 11 x64 required." /SD IDOK
    SetErrorLevel 50
    Quit
  ${EndIf}
  ${GetParameters} $R0
  ClearErrors
  ${GetOptions} $R0 "/NOINTEGRATION" $R1
  ${IfNot} ${Errors}
    StrCpy $LocalOnly 1
  ${EndIf}

  ; NSIS removes /D from $CMDLINE and silently substitutes a default for invalid paths.
  ; Check the original request before allowing any writes to that default.
  System::Call 'kernel32::GetCommandLineW() w .r0'
  ${GetOptions} $0 "/D=" $1
  ${IfNot} ${Errors}
    ${If} $1 != $INSTDIR
    ${AndIf} $1 != "$INSTDIR\"
      MessageBox MB_ICONSTOP|MB_OK "$(InvalidDirectory)" /SD IDOK
      SetErrorLevel 32
      Quit
    ${EndIf}
  ${ElseIf} $LocalOnly == 1
  ${AndIf} ${Silent}
    SetErrorLevel 32
    Quit
  ${EndIf}
FunctionEnd

Function CheckInstallDirectory
  ; Normalize .. before checking the root, including for folders that do not yet exist.
  StrCpy $0 $INSTDIR
  System::Call 'kernel32::GetFullPathNameW(w r0, i ${NSIS_MAX_STRLEN}, w .r1, p 0) i .r2'
  StrCpy $INSTDIR $1
  ${GetRoot} "$INSTDIR" $0
  ${If} $2 == 0
  ${OrIf} $2 >= ${NSIS_MAX_STRLEN}
  ${OrIf} $0 == ""
  ${OrIf} $INSTDIR == $0
  ${OrIf} $INSTDIR == "$0\"
    MessageBox MB_ICONSTOP|MB_OK "$(InvalidDirectory)" /SD IDOK
    !insertmacro RejectDirectory 32
  ${EndIf}
  ${IfNot} ${FileExists} "$INSTDIR\InfinityS.manifest.json"
    ${If} ${FileExists} "$INSTDIR\v2rayN.exe"
    ${OrIf} ${FileExists} "$INSTDIR\Uninstall.exe"
      MessageBox MB_ICONSTOP|MB_OK "请勿覆盖其他客户端。Choose a separate installation directory." /SD IDOK
      !insertmacro RejectDirectory 80
    ${EndIf}
  ${EndIf}
  !insertmacro CheckSession
  ClearErrors
  CreateDirectory "$INSTDIR"
  GetTempFileName $0 "$INSTDIR"
  ${If} ${Errors}
    MessageBox MB_ICONSTOP|MB_OK "$(InvalidDirectory)" /SD IDOK
    !insertmacro RejectDirectory 32
  ${EndIf}
  Delete "$0"
FunctionEnd

Section "InfinityS"
  ; Silent installs skip the directory page. NSIS has already applied /D here.
  ${If} ${Silent}
    Call CheckInstallDirectory
  ${EndIf}
  SetOverwrite on
  !include "${STAGE}\install.nsh"
  SetOutPath "$INSTDIR"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  ${If} $LocalOnly != 1
    CreateShortcut "$DESKTOP\InfinityS.lnk" "$INSTDIR\v2rayN.exe" "" "$INSTDIR\InfinityS-Desktop.ico"
    CreateShortcut "$SMPROGRAMS\InfinityS.lnk" "$INSTDIR\v2rayN.exe"
    WriteRegStr HKCU "${KEY}" "DisplayName" "InfinityS"
    WriteRegStr HKCU "${KEY}" "Publisher" "InfinityS Contributors"
    WriteRegStr HKCU "${KEY}" "DisplayVersion" "${VERSION}"
    WriteRegStr HKCU "${KEY}" "DisplayIcon" "$INSTDIR\v2rayN.exe"
    WriteRegStr HKCU "${KEY}" "InstallLocation" "$INSTDIR"
    WriteRegStr HKCU "${KEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
    WriteRegStr HKCU "${KEY}" "QuietUninstallString" '"$INSTDIR\Uninstall.exe" /S'
    WriteRegDWORD HKCU "${KEY}" "NoModify" 1
    WriteRegDWORD HKCU "${KEY}" "NoRepair" 1
  ${EndIf}
SectionEnd

Function un.onInit
  ${IfNot} ${FileExists} "$INSTDIR\InfinityS.manifest.json"
    SetErrorLevel 2
    Quit
  ${EndIf}
  !insertmacro CheckSession
FunctionEnd

Section "Uninstall"
  !include "${STAGE}\uninstall.nsh"
  ReadRegStr $0 HKCU "${KEY}" "InstallLocation"
  ${If} $0 == $INSTDIR
    Delete "$DESKTOP\InfinityS.lnk"
    Delete "$SMPROGRAMS\InfinityS.lnk"
    DeleteRegKey HKCU "${KEY}"
  ${EndIf}
  Delete "$INSTDIR\Uninstall.exe"
  ; Never recursively delete the application directory: it may contain profiles and recovery data.
  RMDir "$INSTDIR"
SectionEnd
