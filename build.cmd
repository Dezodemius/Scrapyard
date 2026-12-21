@echo off
setlocal EnableExtensions
set "ROOT=%~dp0"
if not defined GODOT if exist "%ROOT%.local\Godot_v4.6.1-stable_win64_console.exe" set "GODOT=%ROOT%.local\Godot_v4.6.1-stable_win64_console.exe"
if not defined GODOT set "GODOT=Godot_v4.6.1-stable_win64_console.exe"
set "SDK=%ANDROID_SDK_ROOT%"
if not defined SDK set "SDK=%ANDROID_HOME%"
if not defined SDK if defined LOCALAPPDATA set "SDK=%LOCALAPPDATA%\Android\Sdk"
if not defined JAVA_HOME if defined PROGRAMFILES if exist "%PROGRAMFILES%\Android\Android Studio\jbr\bin\java.exe" set "JAVA_HOME=%PROGRAMFILES%\Android\Android Studio\jbr"
if defined JAVA_HOME set "PATH=%JAVA_HOME%\bin;%PATH%"
if defined SDK set "PATH=%SDK%\platform-tools;%PATH%"
if not defined PYTHON if defined LOCALAPPDATA if exist "%LOCALAPPDATA%\Python\bin\python.exe" set "PYTHON=%LOCALAPPDATA%\Python\bin\python.exe"
if not defined PYTHON set "PYTHON=python.exe"
set "KEYSTORE=%SCRAPYARD_KEYSTORE%"
if not defined KEYSTORE if exist "%ROOT%.local\editor_data\keystores\debug.keystore" set "KEYSTORE=%ROOT%.local\editor_data\keystores\debug.keystore"
if not defined KEYSTORE if defined APPDATA set "KEYSTORE=%APPDATA%\Godot\keystores\debug.keystore"
set "BUILD_TOOLS=%SDK%\build-tools\35.0.0"
if not exist "%BUILD_TOOLS%\zipalign.exe" (echo Android SDK build-tools 35.0.0 not found. Set ANDROID_SDK_ROOT or ANDROID_HOME.& exit /b 1)
if not exist "%KEYSTORE%" (echo Debug keystore not found. Set SCRAPYARD_KEYSTORE.& exit /b 1)
if not defined JAVA_HOME (echo JAVA_HOME is required.& exit /b 1)
if not exist "%JAVA_HOME%\bin\java.exe" (echo Java not found under JAVA_HOME.& exit /b 1)
if not exist "%ROOT%.local" mkdir "%ROOT%.local"
"%GODOT%" --headless --path "%ROOT%game" --import
if errorlevel 1 exit /b 1
"%GODOT%" --headless --path "%ROOT%game" --check-only --script res://yard.gd
if errorlevel 1 exit /b 1
"%GODOT%" --headless --path "%ROOT%game" --export-debug Android "%ROOT%.local\Scrapyard-base.apk"
if errorlevel 1 exit /b 1
"%PYTHON%" "%ROOT%Rebuild.py" "%ROOT%.local\Scrapyard-base.apk" "%ROOT%Scrapyard.apk" --sdk "%SDK%" --keystore "%KEYSTORE%"
if errorlevel 1 exit /b 1
"%BUILD_TOOLS%\aapt.exe" dump badging "%ROOT%Scrapyard.apk" | findstr /C:"targetSdkVersion:'36'"
if errorlevel 1 exit /b 1
"%BUILD_TOOLS%\aapt.exe" dump badging "%ROOT%Scrapyard.apk" | findstr /C:"name='org.nightworks.scrapyard'"
if errorlevel 1 exit /b 1
call "%BUILD_TOOLS%\apksigner.bat" verify --verbose "%ROOT%Scrapyard.apk"
exit /b %errorlevel%
