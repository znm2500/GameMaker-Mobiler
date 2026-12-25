; Run build-release.ps1 to publish the app and generate the two file lists.
!ifndef STAGE
  !error "Use build-release.ps1 to build this installer."
!endif
Unicode True
SetCompressor /SOLID lzma
SetCompressorDictSize 64
RequestExecutionLevel admin

!include "MUI2.nsh"
!include "x64.nsh"
!define PRODUCT_NAME "GameMaker Mobiler"
!define PRODUCT_VERSION "1.1"
!define PRODUCT_PUBLISHER "早泥玛"
!define PRODUCT_WEB_SITE "https://github.com/znm2500/GameMaker-Mobiler"
!define PRODUCT_DIR_REGKEY "Software\Microsoft\Windows\CurrentVersion\App Paths\GameMaker-Mobiler.exe"
!define PRODUCT_UNINST_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\${PRODUCT_NAME}"

Name "${PRODUCT_NAME} ${PRODUCT_VERSION}"
OutFile "${STAGE}\GameMaker-Mobiler-Setup.exe"
InstallDir "$PROGRAMFILES64\${PRODUCT_NAME}"
; Keep the original registry view so upgrades find existing installations.
InstallDirRegKey HKLM "${PRODUCT_DIR_REGKEY}" ""
ShowInstDetails show
ShowUnInstDetails show

Var ICONS_GROUP
!define MUI_ABORTWARNING
!define MUI_ICON "GameMaker-Mobiler\Assets\AppIcon.ico"
!define MUI_LANGDLL_REGISTRY_ROOT HKLM
!define MUI_LANGDLL_REGISTRY_KEY "${PRODUCT_UNINST_KEY}"
!define MUI_LANGDLL_REGISTRY_VALUENAME "NSIS:Language"
!define MUI_STARTMENUPAGE_NODISABLE
!define MUI_STARTMENUPAGE_DEFAULTFOLDER "${PRODUCT_NAME}"
!define MUI_STARTMENUPAGE_REGISTRY_ROOT HKLM
!define MUI_STARTMENUPAGE_REGISTRY_KEY "${PRODUCT_UNINST_KEY}"
!define MUI_STARTMENUPAGE_REGISTRY_VALUENAME "NSIS:StartMenuDir"

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_STARTMENU Application $ICONS_GROUP
!insertmacro MUI_PAGE_INSTFILES
!define MUI_FINISHPAGE_RUN "$INSTDIR\GameMaker-Mobiler.exe"
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_UNPAGE_FINISH
!insertmacro MUI_LANGUAGE "English"
!insertmacro MUI_LANGUAGE "SimpChinese"

LangString NeedsX64 ${LANG_ENGLISH} "This version requires 64-bit Windows."
LangString NeedsX64 ${LANG_SIMPCHINESE} "此版本需要 64 位 Windows。"
LangString NeedsRuntime ${LANG_ENGLISH} "GameMaker Mobiler needs the .NET 10 Desktop Runtime (x64). Open the Microsoft download page now? You can continue setup and install the runtime later."
LangString NeedsRuntime ${LANG_SIMPCHINESE} "运行本软件需要 .NET 10 桌面运行时 (x64)。是否打开微软下载页面？你也可以先完成安装，稍后再安装运行时。"

Function .onInit
  !insertmacro MUI_LANGDLL_DISPLAY
  ${IfNot} ${RunningX64}
    MessageBox MB_ICONSTOP|MB_OK "$(NeedsX64)" /SD IDOK
    Abort
  ${EndIf}
  ; The x64 .NET installer records versions in the 32-bit registry view.
  StrCpy $0 0
  checkRuntime:
    ClearErrors
    EnumRegValue $1 HKLM "SOFTWARE\dotnet\Setup\InstalledVersions\x64\sharedfx\Microsoft.WindowsDesktop.App" $0
    IfErrors missingRuntime
    StrCpy $1 $1 5
    StrCmp $1 "10.0." done
    IntOp $0 $0 + 1
    Goto checkRuntime
  missingRuntime:
    MessageBox MB_YESNO|MB_ICONINFORMATION "$(NeedsRuntime)" /SD IDNO IDNO done
    ExecShell "open" "https://dotnet.microsoft.com/download/dotnet/10.0"
  done:
FunctionEnd

; Remove only files shipped by the old multi-platform installer when upgrading
; in place. Never recursively delete user-selected directories.
!macro RemoveOldLanguage LOCALE
  Delete "$INSTDIR\${LOCALE}\Microsoft.CodeAnalysis.resources.dll"
  Delete "$INSTDIR\${LOCALE}\Microsoft.CodeAnalysis.Scripting.resources.dll"
  Delete "$INSTDIR\${LOCALE}\Microsoft.CodeAnalysis.CSharp.resources.dll"
  Delete "$INSTDIR\${LOCALE}\Microsoft.CodeAnalysis.CSharp.Scripting.resources.dll"
  RMDir "$INSTDIR\${LOCALE}"
!macroend

!macro RemoveOldNative RID FILE
  Delete "$INSTDIR\runtimes\${RID}\native\Magick.Native-Q8-${FILE}"
  RMDir "$INSTDIR\runtimes\${RID}\native"
  RMDir "$INSTDIR\runtimes\${RID}"
!macroend

Function RemoveOldFiles
  !insertmacro RemoveOldLanguage cs
  !insertmacro RemoveOldLanguage de
  !insertmacro RemoveOldLanguage es
  !insertmacro RemoveOldLanguage fr
  !insertmacro RemoveOldLanguage it
  !insertmacro RemoveOldLanguage ja
  !insertmacro RemoveOldLanguage ko
  !insertmacro RemoveOldLanguage pl
  !insertmacro RemoveOldLanguage pt-BR
  !insertmacro RemoveOldLanguage ru
  !insertmacro RemoveOldLanguage tr
  !insertmacro RemoveOldLanguage zh-Hant
  !insertmacro RemoveOldNative linux-arm64 arm64.dll.so
  !insertmacro RemoveOldNative linux-musl-x64 x64.dll.so
  !insertmacro RemoveOldNative linux-x64 x64.dll.so
  !insertmacro RemoveOldNative osx-arm64 arm64.dll.dylib
  !insertmacro RemoveOldNative osx-x64 x64.dll.dylib
  !insertmacro RemoveOldNative win-arm64 arm64.dll
  !insertmacro RemoveOldNative win-x64 x64.dll
  !insertmacro RemoveOldNative win-x86 x86.dll
  Delete "$INSTDIR\runtimes\win\lib\net9.0\System.Text.Encodings.Web.dll"
  Delete "$INSTDIR\runtimes\browser\lib\net8.0\System.Text.Encodings.Web.dll"
  RMDir "$INSTDIR\runtimes\win\lib\net9.0"
  RMDir "$INSTDIR\runtimes\win\lib"
  RMDir "$INSTDIR\runtimes\win"
  RMDir "$INSTDIR\runtimes\browser\lib\net8.0"
  RMDir "$INSTDIR\runtimes\browser\lib"
  RMDir "$INSTDIR\runtimes\browser"
  RMDir "$INSTDIR\runtimes"
  Delete "$INSTDIR\System.Collections.Immutable.dll"
  Delete "$INSTDIR\System.IO.Pipelines.dll"
  Delete "$INSTDIR\System.Reflection.Metadata.dll"
  Delete "$INSTDIR\System.Text.Encodings.Web.dll"
  Delete "$INSTDIR\System.Text.Json.dll"
  Delete "$INSTDIR\GameMaker-Mobiler.pdb"
  Delete "$INSTDIR\Underanalyzer.pdb"
  Delete "$INSTDIR\UndertaleModLib.xml"
  Delete "$INSTDIR\Tools\jre\bin\server\classes_coh.jsa"
  Delete "$INSTDIR\Tools\jre\bin\server\classes_nocoops.jsa"
  Delete "$INSTDIR\Tools\jre\bin\server\classes_nocoops_coh.jsa"
  Delete "$INSTDIR\Tools\移植脚本\安卓脚本v2.0\导入所有音乐.csx"
FunctionEnd

Section "GameMaker Mobiler"
  ReadRegStr $0 HKLM "${PRODUCT_DIR_REGKEY}" ""
  !include /CHARSET=UTF8 "${STAGE}\install.nsh"
  ${If} $0 == "$INSTDIR\GameMaker-Mobiler.exe"
    Call RemoveOldFiles
  ${EndIf}
  SetOutPath "$INSTDIR"
  WriteUninstaller "$INSTDIR\uninst.exe"
  WriteIniStr "$INSTDIR\${PRODUCT_NAME}.url" "InternetShortcut" "URL" "${PRODUCT_WEB_SITE}"
  !insertmacro MUI_STARTMENU_WRITE_BEGIN Application
    CreateDirectory "$SMPROGRAMS\$ICONS_GROUP"
    CreateShortCut "$SMPROGRAMS\$ICONS_GROUP\${PRODUCT_NAME}.lnk" "$INSTDIR\GameMaker-Mobiler.exe"
    CreateShortCut "$SMPROGRAMS\$ICONS_GROUP\Website.lnk" "$INSTDIR\${PRODUCT_NAME}.url"
    CreateShortCut "$SMPROGRAMS\$ICONS_GROUP\Uninstall.lnk" "$INSTDIR\uninst.exe"
    CreateShortCut "$DESKTOP\${PRODUCT_NAME}.lnk" "$INSTDIR\GameMaker-Mobiler.exe"
  !insertmacro MUI_STARTMENU_WRITE_END
  WriteRegStr HKLM "${PRODUCT_DIR_REGKEY}" "" "$INSTDIR\GameMaker-Mobiler.exe"
  WriteRegStr HKLM "${PRODUCT_UNINST_KEY}" "DisplayName" "$(^Name)"
  WriteRegStr HKLM "${PRODUCT_UNINST_KEY}" "UninstallString" '"$INSTDIR\uninst.exe"'
  WriteRegStr HKLM "${PRODUCT_UNINST_KEY}" "DisplayIcon" "$INSTDIR\GameMaker-Mobiler.exe"
  WriteRegStr HKLM "${PRODUCT_UNINST_KEY}" "DisplayVersion" "${PRODUCT_VERSION}"
  WriteRegStr HKLM "${PRODUCT_UNINST_KEY}" "URLInfoAbout" "${PRODUCT_WEB_SITE}"
  WriteRegStr HKLM "${PRODUCT_UNINST_KEY}" "Publisher" "${PRODUCT_PUBLISHER}"
SectionEnd

Function un.onInit
  !insertmacro MUI_UNGETLANGUAGE
FunctionEnd

Section "Uninstall"
  !insertmacro MUI_STARTMENU_GETFOLDER Application $ICONS_GROUP
  Delete "$SMPROGRAMS\$ICONS_GROUP\Uninstall.lnk"
  Delete "$SMPROGRAMS\$ICONS_GROUP\Website.lnk"
  Delete "$SMPROGRAMS\$ICONS_GROUP\${PRODUCT_NAME}.lnk"
  Delete "$DESKTOP\${PRODUCT_NAME}.lnk"
  RMDir "$SMPROGRAMS\$ICONS_GROUP"
  !include /CHARSET=UTF8 "${STAGE}\uninstall.nsh"
  Delete "$INSTDIR\${PRODUCT_NAME}.url"
  Delete "$INSTDIR\uninst.exe"
  RMDir "$INSTDIR"
  DeleteRegKey HKLM "${PRODUCT_UNINST_KEY}"
  DeleteRegKey HKLM "${PRODUCT_DIR_REGKEY}"
SectionEnd
